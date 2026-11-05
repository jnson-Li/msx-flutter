"""新增逻辑文件合并覆盖率门禁；分类失败告警跳过，测试数据不复用。"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

# 导入共享解析器不生成项目内 pyc，避免门禁自身制造未跟踪的测试输入。
sys.dont_write_bytecode = True
from coverage_report import excluded, parse_lcov, patterns_from


THRESHOLD = 15


def git(root, *args):
    return subprocess.check_output(['git', '-C', str(root), *args])


def relevant(name):
    return name.startswith(('lib/', 'test/', 'tool/', 'tools/', 'library/',
                            'third_party/', 'generator/', 'scripts/', 'assets/')) or name in {
        'pubspec.yaml', 'pubspec.lock', '.fvmrc', 'dart_test.yaml', 'analysis_options.yaml',
        '.gitlab-ci.yml'}


def inputs(root):
    names = git(root, 'ls-files', '--cached', '--others', '--exclude-standard', '-z').decode().split('\0')
    paths = {root / name for name in names if name and relevant(name)}
    # 生成代码和 package_config 可能被 Git 忽略，但仍影响测试实际执行的程序。
    paths.update((root / 'lib').rglob('*.dart'))
    paths.add(root / '.dart_tool/package_config.json')
    return sorted(paths)


def fingerprint(root):
    digest = hashlib.sha256(git(root, 'ls-files', '--stage', '-z'))
    for path in inputs(root):
        digest.update(path.relative_to(root).as_posix().encode())
        digest.update(b'\0')
        digest.update(path.read_bytes() if path.is_file() else b'<missing>')
    return digest.digest()


def require_staged_inputs(root):
    # 不自动 stash、不自动暂存；要求参与测试的手写输入与待提交内容一致。
    changed = git(root, 'diff', '--name-only', '-z').decode().split('\0')
    untracked = git(root, 'ls-files', '--others', '--exclude-standard', '-z').decode().split('\0')
    if any(name and relevant(name) for name in changed + untracked):
        raise ValueError('相关源码、测试或配置存在未暂存内容，请先整理暂存区后重试；不会自动 stash 或暂存')


def local_tests(root, targets):
    # 同路径测试是默认约定；跨模块/共享测试通过显式映射选择，避免猜测 import 导致漏测。
    mapping_path = root / 'tool/coverage_test_mapping.json'
    mapping = json.loads(mapping_path.read_text()) if mapping_path.exists() else {}
    if not isinstance(mapping, dict):
        raise ValueError('coverage_test_mapping.json 必须是源码路径到测试路径列表的对象')
    selected = set()
    for source in sorted(targets):
        tests = mapping.get(source, ['test/' + source[len('lib/'):-len('.dart')] + '_test.dart'])
        if not isinstance(tests, list) or not tests:
            raise ValueError(f'{source}: 测试映射必须是非空路径列表')
        for name in tests:
            if (not isinstance(name, str) or not name.startswith('test/')
                    or not name.endswith('_test.dart') or '..' in Path(name).parts
                    or not (root / name).resolve().is_relative_to((root / 'test').resolve())
                    or not (root / name).is_file()):
                raise ValueError(f'{source}: 找不到有效对应测试 {name!r}；'
                                 '请新增同路径 test/**/*_test.dart，或配置 tool/coverage_test_mapping.json')
            selected.add(name)
    return sorted(selected)


def logic_targets(root, candidates):
    if not candidates:
        return []
    # 前期宽松策略：分类失败仅告警并跳过对应文件，不拖累已成功识别的逻辑文件。
    # 工具整体不可用时无法确定任何候选文件，全部告警跳过；CI 仍执行全量测试。
    try:
        result = subprocess.run(['fvm', 'dart', 'run', 'tool/classify_coverage_sources.dart'],
                                input=json.dumps(candidates) + '\n', text=True,
                                capture_output=True, cwd=root)
        if result.returncode:
            raise ValueError('classifier failed')
        classifications = json.loads(result.stdout)
        if not isinstance(classifications, dict):
            raise ValueError('invalid classifications')
    except (ValueError, OSError):
        classifications = {}
    for name in sorted(candidates):
        if classifications.get(name) == 'declaration':
            print(f'[Coverage] 豁免纯声明文件：{name}', flush=True)
        elif classifications.get(name) != 'logic':
            print(f'[Coverage] 警告：无法解析或分类 {name}，按前期规则跳过覆盖率门禁', flush=True)
    return [name for name in candidates if classifications.get(name) == 'logic']


def run(root, ci):
    if ci:
        base = os.environ.get('CI_MERGE_REQUEST_DIFF_BASE_SHA', '')
        if not base or set(base) == {'0'}:
            raise ValueError('缺少有效的 CI_MERGE_REQUEST_DIFF_BASE_SHA，不能复核整个 MR')
        added = git(root, 'diff', '--no-renames', '--name-only', '--diff-filter=A', '-z', base, 'HEAD').decode().split('\0')
    else:
        added = git(root, 'diff', '--cached', '--no-renames', '--name-only', '--diff-filter=A', '-z').decode().split('\0')
    patterns = patterns_from(root / 'tool/coverage_exclusions.txt')
    # 本地化生成代码纳入总报告，但新增手写逻辑门禁仍不要求为生成文件配置定向测试。
    candidates = [p for p in added if p.startswith('lib/') and p.endswith('.dart')
               and not p.startswith('lib/l10n/generated/') and not excluded(p, patterns)]
    if not candidates and not ci:
        print('[Coverage] 无新增非生成 lib Dart 文件，不触发覆盖率门禁')
        return 0
    require_staged_inputs(root)
    before = fingerprint(root)
    targets = logic_targets(root, candidates)
    if fingerprint(root) != before:
        raise ValueError('源码分类期间输入或暂存区发生变化，请重跑门禁')
    if not targets and not ci:
        print('[Coverage] 无新增可执行逻辑文件，不触发定向覆盖率测试')
        return 0
    tests = [] if ci else local_tests(root, targets)
    if not ci:
        print('[Coverage] 本地定向测试：' + ', '.join(tests), flush=True)
    directory = root / '.dart_tool'
    directory.mkdir(exist_ok=True)
    # 使用独立临时产物，仅在本次测试通过且输入未变时采用，失败结果和旧文件都不能放行。
    with tempfile.TemporaryDirectory(prefix='coverage-gate-', dir=directory) as temporary:
        report = Path(temporary) / 'lcov.info'
        if ci:
            report = root / 'coverage/lcov.raw.info'
            report.parent.mkdir(exist_ok=True)
            report.unlink(missing_ok=True)
        command = ['fvm', 'flutter', 'test', '--coverage', f'--coverage-path={report}', '--concurrency=2']
        command.extend(tests)
        result = subprocess.run(command, cwd=root)
        if result.returncode:
            raise ValueError('本次覆盖率测试失败，阻止提交/合并检查，不使用旧报告')
        if fingerprint(root) != before:
            raise ValueError('测试期间源码、配置或暂存区发生变化，请重跑门禁')
        require_staged_inputs(root)
        records = parse_lcov(report, root)
        failed = False
        total_lines = covered_lines = 0
        for name in sorted(targets):
            lines = records.get(name, {})
            total, covered = len(lines), sum(hits > 0 for hits in lines.values())
            if total == 0:
                print(f'[Coverage] 拦截 {name}: 缺少有效可执行行覆盖记录', flush=True)
                failed = True
            else:
                print(f'[Coverage] 文件 {name}: {covered}/{total} = {covered / total:.2%}', flush=True)
            total_lines += total
            covered_lines += covered
        if failed:
            raise ValueError('新增逻辑文件缺少有效覆盖记录，请补充测试后重试')
        # 按可执行行加权合并，不对文件百分比做简单平均，避免小文件掩盖大文件。
        if targets:
            print(f'[Coverage] 合并覆盖率：{covered_lines}/{total_lines} = '
                  f'{covered_lines / total_lines:.2%}，要求至少 {THRESHOLD}%', flush=True)
            if covered_lines * 100 < total_lines * THRESHOLD:
                raise ValueError('新增逻辑文件合并覆盖率低于 15%，请补充有效测试后重试')
        print(f'[Coverage] 门禁通过，合并检查新增逻辑文件 {len(targets)} 个')
    return 0


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--ci', action='store_true')
    args = parser.parse_args()
    try:
        root = Path(subprocess.check_output(['git', 'rev-parse', '--show-toplevel']).decode().strip()).resolve()
        return run(root, args.ci)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        print(f'[Coverage] 检查失败：{error}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
