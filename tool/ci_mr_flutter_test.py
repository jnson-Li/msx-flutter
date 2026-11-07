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


def identity(env):
    if env.get('CI_PIPELINE_SOURCE') != 'merge_request_event':
        raise ConfigurationError('This generator only accepts MR pipelines')
    ident = record_identity(env)
    if ident['project'] != positive_id(env, 'CI_MERGE_REQUEST_PROJECT_ID'):
        raise ConfigurationError('Fork MR pipelines are not supported')
    return ident, positive_id(env, 'CI_PIPELINE_ID')


def validate_record(previous, ident):
    if (not isinstance(previous, dict)
            or any(type(previous.get(key)) is not type(value)
                   or previous[key] != value for key, value in ident.items())
            or type(previous.get('pipeline')) is not int
            or previous['pipeline'] <= 0):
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


def generate(env, source, output):
    ident, pipeline = identity(env)
    path = state_path(env, ident)
    # Validate before claiming the first attempt. Invalid CI syntax must not
    # consume an MR's automatic run or leave an older generated child artifact.
    child_config(source, True)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.with_suffix('.lock').open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            previous = None
            if path.exists():
                if path.stat().st_size > 4096:
                    raise ConfigurationError('MR test state is too large')
                previous = json.loads(path.read_text(encoding='utf-8'))
                validate_record(previous, ident)
            automatic = previous is None or previous['pipeline'] == pipeline
            # Prepare the child before committing a new claim. If output creation
            # fails, another pipeline can still claim the first automatic attempt.
            atomic_json(output, child_config(source, automatic))
            if previous is None:
                atomic_json(path, dict(ident, pipeline=pipeline))
            print('[MR Flutter test] ' + json.dumps(dict(
                project=ident['project'], mr=ident['mr'], pipeline=pipeline,
                recorded_pipeline=pipeline if previous is None else previous['pipeline'],
                mode='automatic' if automatic else 'manual', state_file=str(path)),
                sort_keys=True))
            return automatic
        finally:
            fcntl.flock(lock, fcntl.LOCK_UN)


def child_config(source, automatic):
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
    config['flutter-test'] = {'rules': [{
        'if': '$CI_PIPELINE_SOURCE == "parent_pipeline"',
        'when': 'on_success' if automatic else 'manual',
        'allow_failure': not automatic,
    }, {'when': 'never'}]}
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
    args = parser.parse_args()
    context = {}
    try:
        ident, pipeline = identity(os.environ)
        context = dict(project=ident['project'], mr=ident['mr'], pipeline=pipeline)
        context['state_file'] = str(state_path(os.environ, ident))
        args.output.unlink(missing_ok=True)
        automatic = generate(os.environ, args.config.read_text(encoding='utf-8'), args.output)
        print('MR Flutter test mode: ' + ('automatic (first recorded pipeline)' if automatic
                                          else 'optional manual (recorded earlier attempt)'))
    except (ConfigurationError, OSError, ValueError) as error:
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
