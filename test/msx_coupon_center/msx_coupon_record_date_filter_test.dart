import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_record_page.dart';

void main() {
  group('couponRecordRecentDateRange', () {
    final now = DateTime(2026, 6, 1, 18, 30);

    test('7 天范围包含今天且起止日期均对齐到当天', () {
      final range = couponRecordRecentDateRange(now, 7);

      expect(range.start, DateTime(2026, 5, 26));
      expect(range.end, DateTime(2026, 6, 1));
    });

    test('30 天和 90 天快捷范围按包含今天计算', () {
      final thirtyDays = couponRecordRecentDateRange(now, 30);
      final ninetyDays = couponRecordRecentDateRange(now, 90);

      expect(thirtyDays.start, DateTime(2026, 5, 3));
      expect(thirtyDays.end, DateTime(2026, 6, 1));
      expect(ninetyDays.start, DateTime(2026, 3, 4));
      expect(ninetyDays.end, DateTime(2026, 6, 1));
    });
  });

  group('couponRecordClampDateToRange', () {
    final today = DateTime(2026, 10, 19);

    test('开始日期不能早于截止日期前的 90 天范围', () {
      final endDate = DateTime(2026, 10, 19);
      final selected = couponRecordClampDateToRange(
        candidate: DateTime(2025, 1, 1),
        editingStart: true,
        startDate: DateTime(2026, 7, 22),
        endDate: endDate,
        today: today,
      );

      expect(selected, DateTime(2026, 7, 22));
      expect(endDate.difference(selected).inDays + 1, 90);
    });

    test('截止日期不能超过开始日期后的 90 天', () {
      final selected = couponRecordClampDateToRange(
        candidate: DateTime(2026, 10, 19),
        editingStart: false,
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 10, 19),
        today: today,
      );

      expect(selected, DateTime(2026, 3, 31));
      expect(selected.difference(DateTime(2026, 1, 1)).inDays + 1, 90);
    });
  });
}
