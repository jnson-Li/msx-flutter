import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final formatter =
      File('scripts/testflight_changelog_formatter.rb').absolute.path;

  Future<String> format(String changelog) async {
    final result = await Process.run(
      'ruby',
      [
        '-r',
        formatter,
        '-e',
        'print TestflightChangelogFormatter.format(ENV.fetch("CHANGELOG"))',
      ],
      environment: {'CHANGELOG': changelog},
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return result.stdout as String;
  }

  test('keeps up to sixteen Chinese characters and appends ellipsis if longer',
      () async {
    expect(await format('中' * 16), '中' * 16);
    expect(await format('中' * 17), '${'中' * 16}…');
  });

  test('allows ASCII notes within the same UTF-8 byte budget', () async {
    expect(await format('a' * 48), 'a' * 48);
    expect(await format('a' * 49), '${'a' * 48}…');
  });

  test('budgets mixed Chinese and ASCII by their UTF-8 size', () async {
    expect(await format('${'中' * 10}${'a' * 18}'), '${'中' * 10}${'a' * 18}');
    expect(
      await format('${'中' * 10}${'a' * 19}'),
      '${'中' * 10}${'a' * 18}…',
    );
  });

  test('preserves environment prefix outside the content limit', () async {
    expect(
      await format('[Test] ${'中' * 17}'),
      '[Test] ${'中' * 16}…',
    );
    expect(
      await format('[Pre-release] ${'a' * 49}'),
      '[Pre-release] ${'a' * 48}…',
    );
  });

  test('does not split a grapheme cluster', () async {
    const family = '👨‍👩‍👧‍👦';
    final note = '${'a' * 42}$family';
    expect(await format(note), '${'a' * 42}…');
  });
}
