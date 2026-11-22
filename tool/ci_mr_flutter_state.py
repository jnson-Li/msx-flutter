#!/usr/bin/env python3
"""Inspect or explicitly rearm one MR, preserving its record before removal."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import sys
import tempfile

from ci_mr_flutter_test import ConfigurationError, record_identity, state_path, validate_record


def snapshot(path, ident):
    result = dict(project=ident['project'], mr=ident['mr'], state_file=str(path),
                  status='missing', recorded_pipeline=None, successful_pipeline=None,
                  record_sha256=None)
    if path.is_symlink():
        raise ConfigurationError('Refusing a symbolic-link state record')
    try:
        with path.open('rb') as stream:
            # Hash all bytes without loading a damaged, potentially large record into memory.
            digest = hashlib.sha256()
            preview = stream.read(4097)
            digest.update(preview)
            size = len(preview)
            for chunk in iter(lambda: stream.read(65536), b''):
                size += len(chunk)
                digest.update(chunk)
    except FileNotFoundError:
        return result
    result.update(record_sha256=digest.hexdigest(), record_bytes=size, status='invalid')
    if size > 4096:
        result['reason'] = 'MR test state is too large'
        return result
    try:
        data = json.loads(preview)
        validate_record(data, ident)
    except (ValueError, UnicodeError, ConfigurationError):
        # Neither parsing exceptions nor record contents may appear in diagnostics.
        result['reason'] = 'Invalid JSON or record identity'
        return result
    result.update(status='recorded', recorded_pipeline=data['pipeline'],
                  successful_pipeline=data['pipeline'] if data.get('test_passed') else None)
    return result


def reset(path, ident, expected):
    # Use the generator's existing lock inode; never remove/replace a lock file.
    # Compare the preview digest inside the lock, back up and fsync before removing the record.
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.with_suffix('.lock').open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        backup = None
        backup_complete = False
        try:
            current = snapshot(path, ident)
            if current['status'] == 'missing':
                return dict(current, reset_applied=False)
            if current['record_sha256'] != expected:
                raise ConfigurationError('State changed since preview; inspect again before reset')
            backup_dir = path.parent / 'backups'
            if backup_dir.is_symlink():
                raise ConfigurationError('Refusing a symbolic-link backup directory')
            backup_dir.mkdir(mode=0o700, exist_ok=True)
            with tempfile.NamedTemporaryFile(mode='wb', prefix=f'{ident["mr"]}-',
                                             suffix='.bak', dir=backup_dir, delete=False) as stream:
                backup = Path(stream.name)
                digest = hashlib.sha256()
                with path.open('rb') as source:
                    for chunk in iter(lambda: source.read(65536), b''):
                        digest.update(chunk)
                        stream.write(chunk)
                stream.flush()
                os.fsync(stream.fileno())
            if digest.hexdigest() != expected:
                raise ConfigurationError('State changed during backup; original record kept')
            backup_complete = True
            path.unlink()
            return dict(current, status='missing', reset_applied=True,
                        backup_file=str(backup), next_generation='automatic')
        except (OSError, ConfigurationError):
            if backup is not None and not backup_complete:
                backup.unlink(missing_ok=True)
            raise
        finally:
            fcntl.flock(lock, fcntl.LOCK_UN)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['status', 'reset'])
    parser.add_argument('--server-url', required=True)
    parser.add_argument('--project-id', required=True)
    parser.add_argument('--mr-iid', required=True)
    parser.add_argument('--state-root')
    parser.add_argument('--expected-sha256')
    parser.add_argument('--apply', action='store_true')
    args = parser.parse_args()
    context = {}
    try:
        ident = record_identity(dict(CI_SERVER_URL=args.server_url,
                                     CI_PROJECT_ID=args.project_id,
                                     CI_MERGE_REQUEST_IID=args.mr_iid))
        env = dict(os.environ)
        if args.state_root is not None:
            env['MSX_MR_TEST_STATE_ROOT'] = args.state_root
        path = state_path(env, ident)
        context = dict(project=ident['project'], mr=ident['mr'], state_file=str(path))
        if args.apply and args.action != 'reset':
            raise ConfigurationError('--apply is only valid for reset')
        if args.apply:
            if not args.expected_sha256 or not re.fullmatch(r'[a-fA-F0-9]{64}', args.expected_sha256):
                raise ConfigurationError('Reset requires --expected-sha256 from a fresh preview')
            result = reset(path, ident, args.expected_sha256.lower())
        else:
            result = snapshot(path, ident)
            if args.action == 'reset':
                result.update(reset_applied=False, preview_only=True)
        print(json.dumps(result, ensure_ascii=False, sort_keys=True))
        return 1 if result['status'] == 'invalid' else 0
    except (ConfigurationError, OSError, ValueError) as error:
        # Report only validated identifiers and fixed error text, never damaged record bytes.
        message = str(error) if isinstance(error, ConfigurationError) else type(error).__name__
        print(json.dumps(dict(context, error=message), sort_keys=True), file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
