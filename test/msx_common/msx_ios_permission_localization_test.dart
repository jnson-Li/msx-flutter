import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 日历权限弹窗同时服务财报日历和派息日历，文案必须是通用的“发布日程”。
const _calendarKeys = [
  'NSCalendarsUsageDescription',
  'NSCalendarsWriteOnlyAccessUsageDescription',
  'NSCalendarsFullAccessUsageDescription',
];
const _trackingKey = 'NSUserTrackingUsageDescription';

/// 解析 InfoPlist.strings 中形如 `"key" = "value";` 的条目。
Map<String, String> _parseStrings(String content) {
  final reg = RegExp(r'"([^"]+)"\s*=\s*"([^"]*)"\s*;');
  return {for (final m in reg.allMatches(content)) m.group(1)!: m.group(2)!};
}

/// 解析 Info.plist 中 key 紧随其后的 string 值。
String? _plistString(String plist, String key) {
  final m =
      RegExp('<key>$key</key>\\s*<string>([^<]*)</string>').firstMatch(plist);
  return m?.group(1);
}

void main() {
  final root = Directory('ios/MSX');
  final lprojDirs = root
      .listSync()
      .whereType<Directory>()
      .where((d) => d.path.endsWith('.lproj'))
      // Base.lproj 只放故事板，没有 InfoPlist.strings，不参与权限文案检查。
      .where((d) => File('${d.path}/InfoPlist.strings').existsSync())
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final plist = File('ios/MSX/Info.plist').readAsStringSync();

  group('iOS 日历权限文案本地化', () {
    test('覆盖全部 13 个语言目录', () {
      final names = lprojDirs
          .map((d) => d.path.split('/').last.replaceAll('.lproj', ''))
          .toSet();
      expect(
        names,
        containsAll([
          'ar', 'en', 'es', 'hi', 'id', 'ja', 'ko', //
          'ru', 'th', 'tr', 'vi', 'zh-Hans', 'zh-Hant',
        ]),
      );
    });

    test('每个语言都提供日历权限文案且未声明跟踪权限', () {
      for (final dir in lprojDirs) {
        final file = File('${dir.path}/InfoPlist.strings');
        final entries = _parseStrings(file.readAsStringSync());
        expect(entries, isNot(contains(_trackingKey)), reason: file.path);
        for (final key in _calendarKeys) {
          expect(entries[key], isNotNull, reason: '${file.path} 缺少 $key');
          expect(entries[key]!.trim(), isNotEmpty,
              reason: '${file.path} 的 $key 为空');
        }
      }
    });

    test('同一语言的三个日历权限键使用同一文案', () {
      for (final dir in lprojDirs) {
        final entries = _parseStrings(
          File('${dir.path}/InfoPlist.strings').readAsStringSync(),
        );
        final values = _calendarKeys.map((k) => entries[k]).toSet();
        expect(values.length, 1, reason: '${dir.path} 的日历文案不一致');
      }
    });

    test('Info.plist 兜底文案与英文一致，且不再只提财报', () {
      final en = _parseStrings(
        File('ios/MSX/en.lproj/InfoPlist.strings').readAsStringSync(),
      );
      for (final key in _calendarKeys) {
        expect(
            _plistString(plist, key), 'Add release schedules to your calendar');
        expect(en[key], _plistString(plist, key));
      }
      expect(plist, isNot(contains('earnings releases')));
      expect(plist, isNot(contains(_trackingKey)));
      expect(File('ios/MSX/Info-Store.plist').readAsStringSync(),
          isNot(contains(_trackingKey)));
    });

    test('中文文案使用通用“发布日程”表述', () {
      final zhHans = _parseStrings(
        File('ios/MSX/zh-Hans.lproj/InfoPlist.strings').readAsStringSync(),
      );
      final zhHant = _parseStrings(
        File('ios/MSX/zh-Hant.lproj/InfoPlist.strings').readAsStringSync(),
      );
      for (final key in _calendarKeys) {
        expect(zhHans[key], '将发布日程添加到您的日历');
        expect(zhHant[key], '將發布日程新增至您的日曆');
      }
    });
  });
}
