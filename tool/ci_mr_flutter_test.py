#!/usr/bin/env python3
"""Generate automatic/manual MR tests using one trusted Runner's durable state."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import sys
import tempfile
from urllib.parse import urlsplit


class ConfigurationError(Exception):
    pass


def positive_id(env, name):
    value = env.get(name, '')
    if not re.fullmatch(r'[1-9][0-9]*', value):
        raise ConfigurationError(f'Missing or invalid {name}')
    return int(value)


def record_identity(env):
    """Shared identity validation for CI generation and explicit local recovery."""
    project = positive_id(env, 'CI_PROJECT_ID')
    mr = positive_id(env, 'CI_MERGE_REQUEST_IID')
    server = env.get('CI_SERVER_URL', '').rstrip('/')
    parsed = urlsplit(server)
    if (parsed.scheme not in ('http', 'https') or not parsed.netloc
            or parsed.username or parsed.password or parsed.query or parsed.fragment):
        raise ConfigurationError('Missing or invalid CI_SERVER_URL')
    return dict(version=1, server=hashlib.sha256(server.encode()).hexdigest(),
                project=project, mr=mr)


def identity(env, record_success):
    source = 'parent_pipeline' if record_success else 'merge_request_event'
    if env.get('CI_PIPELINE_SOURCE') != source:
        raise ConfigurationError(f'This operation requires CI_PIPELINE_SOURCE={source}')
    ident = record_identity(env)
    if ident['project'] != positive_id(env, 'CI_MERGE_REQUEST_PROJECT_ID'):
        raise ConfigurationError('Fork MR pipelines are not supported')
    pipeline_key = 'MSX_MR_TEST_PARENT_PIPELINE_ID' if record_success else 'CI_PIPELINE_ID'
    return ident, positive_id(env, pipeline_key)


def validate_record(previous, ident):
    if (not isinstance(previous, dict)
            or any(type(previous.get(key)) is not type(value)
                   or previous[key] != value for key, value in ident.items())
            or type(previous.get('pipeline')) is not int
            or previous['pipeline'] <= 0
            or ('test_passed' in previous and previous['test_passed'] is not True)):
        raise ConfigurationError('MR test state identity is invalid')


def state_path(env, ident):
    root = Path(env.get('MSX_MR_TEST_STATE_ROOT',
                        str(Path.home() / '.cache/msx-mr-flutter-test'))).expanduser()
    if not root.is_absolute():
        raise ConfigurationError('MSX_MR_TEST_STATE_ROOT must be absolute')
    root = root.resolve()
    # State must survive git clean and separate Runner checkout slots.
    for checkout in {Path.cwd().resolve(),
                     Path(env.get('CI_PROJECT_DIR', str(Path.cwd()))).resolve()}:
        if root == checkout or checkout in root.parents:
            raise ConfigurationError('MR test state must be outside the checkout')
    return root / ident['server'] / str(ident['project']) / (str(ident['mr']) + '.json')


def atomic_json(path, data):
    # Keep a separate lock inode; replacing the record cannot invalidate flock.
    # Flush and atomically replace so interruption cannot leave half a JSON record.
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = None
    try:
        with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8',
                                         dir=path.parent, delete=False) as stream:
            temp = Path(stream.name)
            json.dump(data, stream, ensure_ascii=False, indent=2)
            stream.write('\n')
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temp, path)
    finally:
        if temp is not None:
            temp.unlink(missing_ok=True)


def update_state(path, ident, pipeline, *, config_source=None, output=None):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.with_suffix('.lock').open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        previous = {}
        if path.is_symlink():
            raise ConfigurationError('Refusing a symbolic-link state record')
        if path.exists():
            if path.stat().st_size > 4096:
                raise ConfigurationError('MR test state is too large')
            previous = json.loads(path.read_text(encoding='utf-8'))
            validate_record(previous, ident)
        # Older records only describe an attempt and do not certify success.
        successful_pipeline = previous['pipeline'] if previous.get('test_passed') else None
        if output is None:
            if successful_pipeline is None:
                atomic_json(path, dict(ident, pipeline=pipeline, test_passed=True))
                successful_pipeline = pipeline
            mode = 'record-success'
        else:
            automatic = successful_pipeline is None
            atomic_json(output, child_config(config_source, automatic, pipeline))
            mode = 'automatic' if automatic else 'manual'
        print('[MR Flutter test] ' + json.dumps(dict(
            project=ident['project'], mr=ident['mr'], pipeline=pipeline,
            successful_pipeline=successful_pipeline, mode=mode, state_file=str(path)),
            sort_keys=True))


def child_config(source, automatic, pipeline):
    # Reuse this commit's complete CI configuration, but disable every concrete
    # job except flutter-test. Hidden templates and YAML references stay intact.
    # Top-level keys are deliberately limited to the repository's current syntax;
    # reject unsupported syntax rather than accidentally enabling a build job.
    reserved = {'workflow', 'stages', 'variables', 'default', 'include', 'spec'}
    names = []
    for line in source.splitlines():
        if not line or line[0].isspace() or line.startswith('#'):
            continue
        match = re.fullmatch(r'([.a-zA-Z_][a-zA-Z0-9_.-]*):(?:\s.*)?', line)
        if not match:
            raise ConfigurationError('Unsupported top-level CI syntax')
        name = match[1]
        if name not in reserved and not name.startswith('.'):
            names.append(name)
    if 'flutter-test' not in names:
        raise ConfigurationError('flutter-test job is missing')
    config = {'include': [{'local': '/.gitlab-ci.yml'}],
              'workflow': {'rules': [{'if': '$CI_PIPELINE_SOURCE == "parent_pipeline"'},
                                     {'when': 'never'}]}}
    for name in names:
        config[name] = {'rules': [{'when': 'never'}]}
    config['flutter-test'] = {
        'variables': {'MSX_MR_TEST_PARENT_PIPELINE_ID': str(pipeline)},
        'rules': [{
            'if': '$CI_PIPELINE_SOURCE == "parent_pipeline"',
            'when': 'on_success' if automatic else 'manual',
            'allow_failure': not automatic,
        }, {'when': 'never'}],
    }
    if not automatic:
        # A manual-only child is Skipped; this instance leaves its mirror bridge
        # pending. Complete one real job without preparing Flutter or restoring
        # build caches so the optional test can remain unplayed.
        config['flutter-test-ready'] = {
            'stage': 'check',
            'inherit': {'default': False},
            'tags': ['android'],
            'interruptible': True,
            'variables': {'GIT_STRATEGY': 'none'},
            'needs': [],
            'dependencies': [],
            'allow_failure': False,
            'rules': [{'if': '$CI_PIPELINE_SOURCE == "parent_pipeline"',
                       'when': 'on_success'}, {'when': 'never'}],
            'script': ['echo "MR Flutter test is optional manual; ready to run when requested."'],
        }
    return config


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--config', type=Path, default=Path('.gitlab-ci.yml'))
    parser.add_argument('--output', type=Path,
                        default=Path('build/ci/mr-flutter-test.yml'))
    parser.add_argument('--record-success', action='store_true',
                        help='Record a passing full test from an MR child pipeline')
    args = parser.parse_args()
    context = {}
    try:
        ident, pipeline = identity(os.environ, args.record_success)
        context = dict(project=ident['project'], mr=ident['mr'], pipeline=pipeline)
        path = state_path(os.environ, ident)
        context['state_file'] = str(path)
        if args.record_success:
            update_state(path, ident, pipeline)
        else:
            args.output.unlink(missing_ok=True)
            update_state(path, ident, pipeline,
                         config_source=args.config.read_text(encoding='utf-8'), output=args.output)
    except (ConfigurationError, OSError, ValueError) as error:
        if not args.record_success:
            try:
                args.output.unlink(missing_ok=True)
            except OSError as cleanup_error:
                print('[MR Flutter test] Cannot remove child output '
                      f'({type(cleanup_error).__name__})', file=sys.stderr)
        # Never dump record contents, environment values or arbitrary exception text.
        message = (str(error) if isinstance(error, ConfigurationError)
                   else f'State/configuration operation failed ({type(error).__name__})')
        print('[MR Flutter test] ' + message, file=sys.stderr)
        print('[MR Flutter test] ' + json.dumps(context, sort_keys=True), file=sys.stderr)
        print('[MR Flutter test] Inspect/recover this MR with '
              'tool/ci_mr_flutter_state.py status/reset; do not delete lock files.',
              file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
