"""只复用输入完全相同的 Flutter 测试内核；缓存异常退回冷编译，不跳过测试。"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import tempfile
from urllib.parse import unquote, urlparse


SCHEMA = 1
SOURCE_ROOTS = ('lib', 'test', 'tool', 'generator', 'library', 'third_party')
IGNORED = {'.dart_tool', 'build', '.git', '.fvm', 'node_modules', '.ci-test-cache'}
CONFIGS = ('.fvmrc', 'pubspec.yaml', 'pubspec.lock', 'build.yaml',
           'dart_test.yaml', 'analysis_options.yaml', 'l10n.yaml', '.gitlab-ci.yml')


def digest_file(path):
    digest = hashlib.sha256()
    with path.open('rb') as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b''):
            digest.update(chunk)
    return digest.hexdigest()


def dart_files(directory):
    for parent, directories, names in os.walk(directory, followlinks=False):
        directories[:] = [name for name in directories if name not in IGNORED]
        for name in names:
            if name.endswith('.dart'):
                yield Path(parent) / name


def fingerprint(root):
    # 内核包含绝对 URI，不跨工作目录、SDK 路径或架构复用；Pub 生成时间不影响语义。
    sdk = (root / '.fvm/flutter_sdk').resolve(strict=True)
    version = json.loads((sdk / 'bin/cache/flutter.version.json').read_text())
    config_path = root / '.dart_tool/package_config.json'
    config = json.loads(config_path.read_text())
    packages = sorted(config['packages'], key=lambda item: item['name'])
    identity = {'schema': SCHEMA, 'root': str(root), 'sdk': str(sdk),
                'sdk_version': version, 'os': platform.system(), 'arch': platform.machine(),
                'packages': packages, 'config_version': config['configVersion'],
                'compile_mode': 'flutter-test-debug-track-widget-creation-no-defines',
                'policy': digest_file(Path(__file__))}
    digest = hashlib.sha256(json.dumps(identity, sort_keys=True).encode())
    paths = {root / name for name in CONFIGS if (root / name).is_file()}
    for directory in SOURCE_ROOTS:
        paths.update(dart_files(root / directory))
    # 工作区外的本地 path package 也可能改变编译结果；已锁定的 Pub/SDK 包由锁文件和 SDK 隔离。
    pub_cache = Path(os.environ.get('PUB_CACHE', str(Path.home() / '.pub-cache'))).resolve()
    for package in packages:
        uri = urlparse(package['rootUri'])
        if uri.scheme not in ('', 'file'):
            raise ValueError('unsupported package URI')
        directory = (Path(unquote(uri.path)) if uri.scheme else config_path.parent / unquote(uri.path)).resolve()
        if directory.is_relative_to(root) or directory.is_relative_to(sdk) or directory.is_relative_to(pub_cache):
            continue
        paths.update(dart_files(directory / package.get('packageUri', 'lib/')))
        if (directory / 'pubspec.yaml').is_file():
            paths.add(directory / 'pubspec.yaml')
    for path in sorted(paths):
        digest.update(str(path).encode())
        digest.update(b'\0')
        digest.update(digest_file(path).encode())
    return digest.hexdigest()


def kernel_files(directory):
    # 不恢复 asset bundle、原生插件、签名或应用构建产物，只允许测试编译器的固定文件类型。
    return sorted(path for path in (directory / 'build').glob('*.dill')
                  if path.is_file() and not path.is_symlink())


def restore(root, cache):
    target = root / 'build/test_cache'
    if target.is_symlink():
        raise ValueError('test cache target must not be a symlink')
    # 每轮只从已验证的归档恢复，避免复用未受管理的残留；不删除其他 build 或 .dart_tool 内容。
    if target.exists():
        shutil.rmtree(target)
    state = root / '.dart_tool/ci-test-cache-input.json'
    state.unlink(missing_ok=True)
    current = fingerprint(root)
    state.parent.mkdir(parents=True, exist_ok=True)
    state.write_text(json.dumps({'fingerprint': current}))
    manifest_path = cache / 'manifest.json'
    if not manifest_path.is_file():
        print('[TestCache] 冷编译：没有可复用的测试内核')
        return
    if manifest_path.is_symlink():
        raise ValueError('symlink manifest')
    manifest = json.loads(manifest_path.read_text())
    if not isinstance(manifest, dict):
        raise ValueError('invalid manifest')
    if manifest.get('fingerprint') != current:
        print('[TestCache] 冷编译：SDK、依赖、源码或工作目录已变化')
        return
    entries = manifest.get('kernels', {})
    if not isinstance(entries, dict) or not entries or len(entries) > 32:
        raise ValueError('invalid kernel manifest')
    if (cache / 'kernels').is_symlink() or (cache / 'kernels/build').is_symlink():
        raise ValueError('symlink in cached kernel directory')
    for name, digest in entries.items():
        if not isinstance(name, str) or not isinstance(digest, str):
            raise ValueError('invalid kernel entry')
        path = cache / 'kernels/build' / name
        if Path(name).name != name or not name.endswith('.dill') or path.is_symlink():
            raise ValueError('invalid kernel path')
        if not path.is_file() or digest_file(path) != digest:
            raise ValueError('kernel integrity mismatch')
    (target / 'build').mkdir(parents=True)
    for name in entries:
        shutil.copy2(cache / 'kernels/build' / name, target / 'build' / name)
    print(f'[TestCache] 命中：恢复 {len(entries)} 个测试内核，仍执行全部测试')


def save(root, cache):
    state = root / '.dart_tool/ci-test-cache-input.json'
    if not state.is_file() or json.loads(state.read_text()).get('fingerprint') != fingerprint(root):
        print('[TestCache] 未保存：缺少准备记录或测试期间编译输入变化')
        return
    files = kernel_files(root / 'build/test_cache')
    if not files:
        print('[TestCache] 未生成测试内核，不保存缓存')
        return
    cache.parent.mkdir(parents=True, exist_ok=True)
    # 在测试成功后保存编译产物，临时目录写完再替换，防止中断留下半份归档。
    with tempfile.TemporaryDirectory(prefix='test-kernel-', dir=cache.parent) as temporary:
        stage = Path(temporary) / 'archive'
        (stage / 'kernels/build').mkdir(parents=True)
        kernels = {}
        for path in files:
            shutil.copy2(path, stage / 'kernels/build' / path.name)
            kernels[path.name] = digest_file(path)
        (stage / 'manifest.json').write_text(json.dumps(
            {'fingerprint': json.loads(state.read_text())['fingerprint'], 'kernels': kernels}, sort_keys=True) + '\n')
        if cache.exists():
            shutil.rmtree(cache)
        stage.rename(cache)
    print(f'[TestCache] 已保存 {len(files)} 个测试内核；不缓存报告或测试结果')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('action', choices=['restore', 'save'])
    parser.add_argument('--root', type=Path, default=Path.cwd())
    parser.add_argument('--cache-dir', default='.ci-test-cache')
    args = parser.parse_args()
    root = args.root.resolve()
    cache_path = root / args.cache_dir
    cache = cache_path.resolve()
    relative = cache.relative_to(root) if cache.is_relative_to(root) else Path('.')
    if (cache_path.is_symlink() or not relative.parts
            or relative.parts[0] not in ('.ci-test-cache', '.dart_tool')
            or cache == root / '.dart_tool' or (root / 'build').is_symlink()):
        parser.error('cache must be a separate directory inside the project')
    try:
        if args.action == 'restore':
            restore(root, cache)
        else:
            save(root, cache)
    except (OSError, ValueError, KeyError, TypeError):
        # 缓存只是加速选项；损坏或不可用时继续完整测试，不能因此跳过或弱化断言。
        target = root / 'build/test_cache'
        if args.action == 'restore' and target.is_dir() and not target.is_symlink():
            shutil.rmtree(target, ignore_errors=True)
        print('[TestCache] 缓存不可用，继续冷编译/完整测试')


if __name__ == '__main__':
    main()
