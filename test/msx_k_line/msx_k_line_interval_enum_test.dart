import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';

void main() {
  group('MSXKlineInterval.month1', () {
    test('uses calendar months instead of a fixed 30-day duration', () {
      final date = DateTime(2024, 3, 31, 12, 34, 56, 789);

      final result = MSXKlineInterval.month1.dateOffset(date, -1);

      expect(result, DateTime(2024, 2, 29, 12, 34, 56, 789));
    });

    test('preserves the day when the target month contains it', () {
      final date = DateTime(2024, 5, 15, 8, 9, 10);

      final result = MSXKlineInterval.month1.dateOffset(date, -2);

      expect(result, DateTime(2024, 3, 15, 8, 9, 10));
    });

    test('clamps month-end dates to the target month end', () {
      final date = DateTime(2024, 1, 31);

      final result = MSXKlineInterval.month1.dateOffset(date, 1);

      expect(result, DateTime(2024, 2, 29));
    });

    test('uses the backend month interval key', () {
      expect(MSXKlineInterval.month1.key(), '1M');
    });
  });

  group('fixed day and week intervals', () {
    test('uses the expected API keys', () {
      expect(MSXKlineInterval.day1.key(), '1d');
      expect(MSXKlineInterval.day3.key(), '3d');
      expect(MSXKlineInterval.week1.key(), '1w');
    });

    test('uses fixed calendar-day durations for history offsets', () {
      final date = DateTime(2024, 5, 31, 12, 34, 56);

      expect(
        MSXKlineInterval.day1.dateOffset(date, -1),
        DateTime(2024, 5, 30, 12, 34, 56),
      );
      expect(
        MSXKlineInterval.day3.dateOffset(date, -1),
        DateTime(2024, 5, 28, 12, 34, 56),
      );
      expect(
        MSXKlineInterval.week1.dateOffset(date, -1),
        DateTime(2024, 5, 24, 12, 34, 56),
      );
    });

    test('uses the expected refresh durations', () {
      expect(MSXKlineInterval.day1.secondRefreshTime(), 86400);
      expect(MSXKlineInterval.day3.secondRefreshTime(), 259200);
      expect(MSXKlineInterval.week1.secondRefreshTime(), 604800);
    });
  });
}
