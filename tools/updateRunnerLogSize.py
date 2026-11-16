#!/usr/bin/env python3
"""调整指定配置文件内所有 GitLab Runner 的日志容量（MB），修改前备份。"""

import argparse
from datetime import datetime
import os
from pathlib import Path
import re
import shutil
import stat
import tempfile


def update_limits(content, limit_kb):
    """仅替换各 Runner 根配置的容量，不把设置写入 cache/docker 等子表。"""
    lines = []
    runner_root = False
    count = 0
    for line in content.splitlines(keepends=True):
        if re.fullmatch(r'\s*\[\[runners\]\]\s*(?:#.*)?',
                        line.rstrip('\r\n')):
            lines.extend([line.rstrip('\r\n') + '\n',
                          f'  output_limit = {limit_kb}\n'])
            runner_root = True
            count += 1
            continue
        if re.match(r'^\s*\[', line):
            runner_root = False
        if runner_root and re.match(r'^\s*output_limit\s*=', line):
            continue
        lines.append(line)
    if not count:
        raise ValueError('未找到 [[runners]]，未修改配置')
    return ''.join(lines), count


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--config', type=Path,
                        default=Path.home() / '.gitlab-runner/config.toml',
                        help='Runner 实际使用的 config.toml 路径')
    parser.add_argument('--mb', type=int, default=64, help='日志上限 MB，默认 64')
    args = parser.parse_args()
    if not 1 <= args.mb <= 100:
        parser.error('--mb 必须在 1 到 100 之间')
    path = args.config.expanduser().resolve()
    temp_path = None
    try:
        if not path.is_file():
            raise ValueError(f'配置不存在：{path}，请通过 --config 指定实际路径')
        original = path.read_text(encoding='utf-8')
        updated, count = update_limits(original, args.mb * 1024)
        if updated == original:
            print(f'无需修改：{count} 个 Runner 已设为 {args.mb}MB')
            return
        # 备份及临时文件保留原权限，避免输出或暴露配置中的认证信息。
        backup = path.with_name(
            f'{path.name}.bak-{datetime.now():%Y%m%d-%H%M%S-%f}')
        shutil.copy2(path, backup)
        info = path.stat()
        with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8',
                                         dir=path.parent, delete=False) as stream:
            temp_path = Path(stream.name)
            if os.geteuid() == 0:
                os.fchown(stream.fileno(), info.st_uid, info.st_gid)
            os.fchmod(stream.fileno(), stat.S_IMODE(info.st_mode))
            stream.write(updated)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temp_path, path)
        temp_path = None
        print(f'已将 {count} 个 Runner 的日志上限设为 {args.mb}MB')
        print(f'配置：{path}')
        print(f'备份：{backup}')
        print('配置自动加载后，对新任务生效；已截断的历史日志不会恢复。')
    except (OSError, ValueError) as error:
        parser.exit(1, f'设置失败：{error}\n')
    finally:
        if temp_path is not None:
            temp_path.unlink(missing_ok=True)


if __name__ == '__main__':
    main()
