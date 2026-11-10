import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/src/date_picker.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/src/date_time_formatter.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/src/i18n/date_picker_i18n.dart';

void main() {
  const en = DateTimePickerLocale.en_us;
  test('日期、时间与组合选择器的默认格式', () {
    expect(DateTimeFormatter.generateDateFormat(DateTimePickerMode.date),
        'yyyy-MM-dd');
    expect(DateTimeFormatter.generateDateFormat(DateTimePickerMode.time),
        'HH:mm:ss');
    expect(DateTimeFormatter.generateDateFormat(DateTimePickerMode.datetime),
        'yyyyMMdd HH:mm:ss');
  });
  test('格式拆分保留日期分隔符，纯时间组合模式补充默认日期', () {
    expect(
        DateTimeFormatter.splitDateFormat('yyyy/MM/dd HH:mm:ss',
            mode: DateTimePickerMode.datetime),
        ['yyyy/MM/dd', 'HH', 'mm', 'ss']);
    expect(
        DateTimeFormatter.splitDateFormat('HH:mm',
            mode: DateTimePickerMode.datetime),
        ['yyyy-MM-dd', 'HH', 'mm']);
    expect(
        DateTimeFormatter.splitDateFormat('yyyy|MM|dd'), ['yyyy', 'MM', 'dd']);
    expect(
        DateTimeFormatter.splitDateFormat('yyyy;MM', dateFormatSeparator: ';'),
        ['yyyy', 'MM']);
    expect(DateTimeFormatter.splitDateFormat(null), isEmpty);
    expect(DateTimeFormatter.splitDateFormat(''), isEmpty);
  });
  // 月份、星期本地化与数值补零走不同分支，不能只验证 yyyy-MM-dd。
  const formats = {
    'yyyy': '2024',
    'yy': '24',
    'MM': '02',
    'M': '2',
    'MMM': 'Feb.',
    'MMMM': 'February',
    'dd': '09',
    'd': '9',
    'HH': '03',
    'H': '3',
    'mm': '04',
    'm': '4',
    'ss': '05',
    's': '5',
    'EEE': 'Fri',
    'EEEE': 'Friday',
  };
  for (final entry in formats.entries) {
    test('格式 ${entry.key} 输出 ${entry.value}', () {
      final value = entry.key.contains('y')
          ? 2024
          : entry.key.contains('M')
              ? 2
              : entry.key.contains('d')
                  ? 9
                  : entry.key.contains('H')
                      ? 3
                      : entry.key.contains('m')
                          ? 4
                          : 5;
      expect(
          DateTimeFormatter.formatDateTime(value, entry.key, en), entry.value);
    });
  }
  test('闰日与日期星期组合格式正确，空和未知格式保持回退', () {
    final date = DateTime(2024, 2, 29);
    expect(DateTimeFormatter.formatDate(date, 'yyyy-MM-dd EEEE', en),
        '2024-02-29 Thursday');
    expect(DateTimeFormatter.formatDateTime(7, null, en), '7');
    expect(DateTimeFormatter.formatDateTime(7, '', en), '7');
    expect(DateTimeFormatter.formatDateTime(7, 'unknown', en), '7');
    expect(DateTimeFormatter.formatDate(date, '', en), date.toString());
    expect(DateTimeFormatter.formatDate(date, 'xxx', en), date.toString());
    expect(DateTimeFormatter.isDayFormat('yyyy'), isTrue);
    expect(DateTimeFormatter.isDayFormat('HH:mm'), isFalse);
    expect(DateTimeFormatter.isTimeFormat('HH:mm'), isTrue);
    expect(DateTimeFormatter.isTimeFormat('yyyy-MM-dd'), isFalse);
  });
}
