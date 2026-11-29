"""在同一可信 Runner 主机保存最近成功的基线摘要；MR 不重新采集覆盖率。"""
import argparse
from contextlib import contextmanager
from datetime import datetime, timezone
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import tempfile

from coverage_report import excluded, parse_lcov, patterns_from, totals


COMMIT_SHA = re.compile(r'[0-9a-f]{40}|[0-9a-f]{64}')


class BaselineMetadataError(ValueError):
    """保存失败时只报告字段名和固定原因，避免输出 Runner 环境值。"""


def save_metadata():
    metadata = {}
    for field, key in (
        ('CI_PIPELINE_ID', 'pipeline_id'),
        ('CI_JOB_ID', 'job_id'),
    ):
        raw = os.environ.get(field)
        if not raw:
            raise BaselineMetadataError(f'{field} 缺失')
        try:
            value = int(raw)
        except ValueError:
            raise BaselineMetadataError(f'{field} 必须是正整数') from None
        if not re.fullmatch(r'[0-9]+', raw) or value <= 0:
            raise BaselineMetadataError(f'{field} 必须是正整数')
        metadata[key] = value

    sha = os.environ.get('CI_COMMIT_SHA')
    if not sha:
        raise BaselineMetadataError('CI_COMMIT_SHA 缺失')
    if not COMMIT_SHA.fullmatch(sha):
        raise BaselineMetadataError('CI_COMMIT_SHA 必须是 40 或 64 位小写十六进制')
    return dict(metadata, sha=sha)


def identity():
    project = os.environ.get('CI_PROJECT_ID', '')
    ref = os.environ.get('MSX_COVERAGE_BASELINE_REF', 'main_qa')
    if not re.fullmatch(r'[1-9][0-9]*', project):
        raise ValueError('missing project identity')
    if not re.fullmatch(r'[A-Za-z0-9_./-]+', ref):
        raise ValueError('invalid baseline ref')
    return project, ref


def cache_path(project, ref):
    root = Path(os.environ.get('MSX_COVERAGE_CACHE_ROOT',
                              str(Path.home() / '.cache/msx-coverage-baseline')))
    # 持久目录不得落在检出目录内，避免 git clean 删除；分支只以哈希参与路径。
    root = root.expanduser()
    if not root.is_absolute():
        raise ValueError('cache root must be absolute')
    root = root.resolve()
    if root == Path.cwd() or root.is_relative_to(Path.cwd()):
        raise ValueError('cache root must be outside checkout')
    return root / project / (hashlib.sha256(ref.encode()).hexdigest() + '.json')


def policy_hash():
    return hashlib.sha256(Path('tool/coverage_exclusions.txt').read_bytes()).hexdigest()


def validate(data, project, ref, check_policy=True):
    # 校验来源、统计口径和计数，避免损坏摘要被当作真实零值或跨项目结果。
    if not isinstance(data, dict):
        raise ValueError('invalid summary')
    if (type(data.get('version')) is not int or data['version'] != 1
            or data.get('project') != project or data.get('ref') != ref
            or not isinstance(data.get('policy'), str)
            or not re.fullmatch(r'[0-9a-f]{64}', data['policy'])
            or (check_policy and data['policy'] != policy_hash())):
        raise ValueError('summary identity or exclusions mismatch')
    for key in ('files', 'lines', 'covered', 'pipeline_id', 'job_id'):
        if type(data.get(key)) is not int or data[key] < 0:
            raise ValueError('invalid counts')
    if (min(data['files'], data['lines'], data['pipeline_id'], data['job_id']) <= 0
            or data['covered'] > data['lines']):
        raise ValueError('invalid counts')
    if not COMMIT_SHA.fullmatch(data.get('sha', '')):
        raise ValueError('invalid commit')
    stamp = datetime.fromisoformat(data['collected_at_utc'])
    if stamp.utcoffset() != timezone.utc.utcoffset(stamp):
        raise ValueError('invalid collection time')
    return data


def read(path, project, ref, check_policy=True):
    if path.stat().st_size > 16384:
        raise ValueError('summary too large')
    return validate(json.loads(path.read_text(encoding='utf-8')), project, ref, check_policy)


@contextmanager
def write_lock(path):
    # 独立锁文件在原子替换后仍有效；并发定时任务按流水线/重试任务顺序更新。
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.with_suffix('.lock').open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            yield
        finally:
            fcntl.flock(lock, fcntl.LOCK_UN)


def save(project, ref, path):
    # 只接受基线保护分支定时采集，复用现有 LCOV 解析和排除规则重算摘要。
    if (os.environ.get('CI_PIPELINE_SOURCE') != 'schedule'
            or os.environ.get('CI_COMMIT_REF_NAME') != ref
            or os.environ.get('CI_COMMIT_REF_PROTECTED') != 'true'):
        print('[CoverageBaseline] 跳过写入：仅保护的基线分支定时任务可更新')
        return
    metadata = save_metadata()
    root = Path.cwd()
    records = parse_lcov(root / 'coverage/lcov.raw.info', root)
    patterns = patterns_from(root / 'tool/coverage_exclusions.txt')
    data = dict(totals({p: v for p, v in records.items() if not excluded(p, patterns)}),
                version=1, project=project, ref=ref, policy=policy_hash(),
                collected_at_utc=datetime.now(timezone.utc).isoformat(),
                **metadata)
    validate(data, project, ref)
    with write_lock(path):
        try:
            # 更新顺序独立于排除规则；旧分支使用旧规则也不能回写掉较新结果。
            previous = read(path, project, ref, check_policy=False)
        except (OSError, ValueError, TypeError, KeyError):
            previous = None
        if previous and (previous['pipeline_id'], previous['job_id']) >= (data['pipeline_id'], data['job_id']):
            print('[CoverageBaseline] 保留更新的基线，不覆盖为旧任务结果')
            return
        temporary = None
        try:
            with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', dir=path.parent,
                                             delete=False) as output:
                temporary = Path(output.name)
                json.dump(data, output, ensure_ascii=False)
                output.flush()
                os.fsync(output.fileno())
            os.replace(temporary, path)
        finally:
            if temporary is not None:
                temporary.unlink(missing_ok=True)
    print('[CoverageBaseline] 已保存最近成功的基线覆盖率摘要')


def emit(project, ref, path):
    data = read(path, project, ref)
    print('[CoverageBaseline] 历史基线覆盖率，本次 MR 未采集覆盖率')
    print(f'[CoverageBaseline] 来源：{ref}，提交：{data["sha"][:12]}，'
          f'流水线：{data["pipeline_id"]}，采集时间（UTC）：{data["collected_at_utc"]}')
    print(f'[CoverageBaseline] 已覆盖 {data["covered"]} / {data["lines"]} 行，'
          f'文件数 {data["files"]}')
    print(f'BASELINE_LINE_COVERAGE={data["covered"] / data["lines"] * 100:.2f}%')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['save', 'emit'])
    args = parser.parse_args()
    try:
        project, ref = identity()
        path = cache_path(project, ref)
        (save if args.action == 'save' else emit)(project, ref, path)
    except (OSError, ValueError, TypeError, KeyError, OverflowError) as error:
        # 异常文本可能包含 Runner 路径或缓存内容，只打印类别和固定提示。
        if args.action == 'save':
            if isinstance(error, BaselineMetadataError):
                hint = str(error)
            elif isinstance(error, FileNotFoundError):
                hint = '检查 LCOV、排除规则文件或缓存目录是否存在'
            elif isinstance(error, OSError):
                hint = f'检查覆盖率输入和缓存目录的读写权限（errno={error.errno}）'
            else:
                hint = '检查 LCOV 数据、缓存目录配置和 CI 基线元数据'
            print(f'[CoverageBaseline] WARNING save 失败（{type(error).__name__}）：{hint}；'
                  '跳过保存，不影响测试结果')
        else:
            print('[CoverageBaseline] 无可用历史覆盖率或缓存不可用，跳过；不影响测试结果')


if __name__ == '__main__':
    main()
