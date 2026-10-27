import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/merge_pending_l10n.dart';

void main() {
  late Directory root;

  void write(String path, String value) {
    final file = File('${root.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(value);
  }

  setUp(() {
    root = Directory.systemTemp.createTempSync('pending-l10n-test-');
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('按字母序插入缺失 key，已存在且文案相同则不改写', () {
    write(
      'lib/l10n/intl_en.arb',
      '{\n'
          '    "@@locale": "en",\n'
          '    "about_us": "About",\n'
          '    "share_save_fail": "Save Failed"\n'
          '}',
    );
    write(
      'lib/l10n/intl_zh_CN.arb',
      '{\n'
          '    "@@locale": "zh_CN",\n'
          '    "about_us": "关于我们",\n'
          '    "share_save_fail": "保存失败"\n'
          '}',
    );
    write(
      'lib/l10n/pending_lokalise.json',
      '''
{
  "schemaVersion": 1,
  "keys": {
    "share_app_not_installed": {
      "en": "App not installed.",
      "zh_CN": "未安装该应用"
    }
  }
}
''',
    );

    final merger = PendingL10nMerger(root);
    expect(merger.merge(log: (_) {}), 2);
    expect(merger.merge(log: (_) {}), 0);

    final english =
        File('${root.path}/lib/l10n/intl_en.arb').readAsStringSync();
    expect(
      english.contains(
        '    "share_app_not_installed": "App not installed.",\n'
        '    "share_save_fail": "Save Failed"',
      ),
      isTrue,
    );
    expect(merger.check(log: (_) {}), isTrue);
  });

  test('已存在 key 但文案不同时更新该行', () {
    write(
      'lib/l10n/intl_en.arb',
      '{\n    "hello": "Old"\n}',
    );
    write(
      'lib/l10n/pending_lokalise.json',
      '{"keys":{"hello":{"en":"New","zh_CN":"新"}}}',
    );
    write('lib/l10n/intl_zh_CN.arb', '{\n    "hello": "旧"\n}');

    PendingL10nMerger(root).merge(log: (_) {});
    expect(
      File('${root.path}/lib/l10n/intl_en.arb').readAsStringSync(),
      '{\n    "hello": "New"\n}',
    );
  });

  test('缺语言时回落到 en，check 能发现未合并', () {
    write('lib/l10n/intl_en.arb', '{\n    "about_us": "About"\n}');
    write('lib/l10n/intl_ja.arb', '{\n    "about_us": "About"\n}');
    write(
      'lib/l10n/pending_lokalise.json',
      '{"keys":{"only_en_key":{"en":"Hello"}}}',
    );

    final merger = PendingL10nMerger(root);
    expect(merger.check(log: (_) {}), isFalse);
    merger.merge(log: (_) {});
    expect(
      File('${root.path}/lib/l10n/intl_ja.arb').readAsStringSync(),
      contains('"only_en_key": "Hello"'),
    );
    expect(merger.check(log: (_) {}), isTrue);
  });
}
