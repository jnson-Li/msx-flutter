import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';

void main() {
  group('MSXNewsPointTimeHelper Tests', () {
    final fixedNow = DateTime(2026, 11, 2, 12, 0, 0);

    test('formatArticleTime returns empty string on null or non-positive value',
        () {
      expect(MSXNewsPointTimeHelper.formatArticleTime(null), '');
      expect(MSXNewsPointTimeHelper.formatArticleTime(0), '');
      expect(MSXNewsPointTimeHelper.formatArticleTime('invalid'), '');
    });

    test('diff < 1 hour returns justNowText', () {
      // 30 minutes ago (in milliseconds)
      final time =
          fixedNow.subtract(const Duration(minutes: 30)).millisecondsSinceEpoch;
      final formatted =
          MSXNewsPointTimeHelper.formatArticleTime(time, now: fixedNow);
      expect(formatted, '刚刚发布');
    });

    test('1 <= diff < 24 hours returns hours ago', () {
      // 5 hours ago
      final time =
          fixedNow.subtract(const Duration(hours: 5)).millisecondsSinceEpoch;
      final formatted =
          MSXNewsPointTimeHelper.formatArticleTime(time, now: fixedNow);
      expect(formatted, '5小时前发布');

      // With custom builder
      final formattedCustom = MSXNewsPointTimeHelper.formatArticleTime(
        time,
        now: fixedNow,
        hoursAgoBuilder: (h) => '$h hours ago',
      );
      expect(formattedCustom, '5 hours ago');
    });

    test('diff >= 24 hours returns standard date format', () {
      // 2 days ago
      final date = DateTime(2026, 10, 31, 10, 15);
      final time = date.millisecondsSinceEpoch;
      final formatted =
          MSXNewsPointTimeHelper.formatArticleTime(time, now: fixedNow);
      expect(formatted, '2026-10-31 10:15');
    });

    test('supports seconds timestamp automatically', () {
      // Seconds timestamp
      final date = DateTime(2026, 10, 31, 10, 15);
      final seconds = date.millisecondsSinceEpoch ~/ 1000;
      final formatted =
          MSXNewsPointTimeHelper.formatArticleTime(seconds, now: fixedNow);
      expect(formatted, '2026-10-31 10:15');
    });
  });
}
