import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';

void main() {
  group('MSXNewsPointTimeHelper Tests', () {
    final fixedNow = DateTime(2026, 11, 2, 12, 0, 0);

    // 工具类不再自带任何语言文案，测试用固定占位文案验证分支选择
    String format(dynamic timestamp) =>
        MSXNewsPointTimeHelper.formatArticleTime(
          timestamp,
          now: fixedNow,
          justNowText: 'just-now',
          hoursAgoBuilder: (h) => '$h-hours-ago',
        );

    test('formatArticleTime returns empty string on null or non-positive value',
        () {
      expect(format(null), '');
      expect(format(0), '');
      expect(format('invalid'), '');
    });

    test('diff < 1 hour returns justNowText', () {
      // 30 minutes ago (in milliseconds)
      final time =
          fixedNow.subtract(const Duration(minutes: 30)).millisecondsSinceEpoch;
      expect(format(time), 'just-now');
    });

    test('1 <= diff < 24 hours returns hours ago', () {
      // 5 hours ago
      final time =
          fixedNow.subtract(const Duration(hours: 5)).millisecondsSinceEpoch;
      expect(format(time), '5-hours-ago');
    });

    test('diff >= 24 hours returns standard date format', () {
      // 2 days ago
      final date = DateTime(2026, 10, 31, 10, 15);
      final time = date.millisecondsSinceEpoch;
      expect(format(time), '2026-10-31 10:15');
    });

    test('supports seconds timestamp automatically', () {
      // Seconds timestamp
      final date = DateTime(2026, 10, 31, 10, 15);
      final seconds = date.millisecondsSinceEpoch ~/ 1000;
      expect(format(seconds), '2026-10-31 10:15');
    });
  });
}
