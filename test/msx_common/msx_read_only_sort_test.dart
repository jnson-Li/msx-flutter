import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_read_only_sort.dart';

void main() {
  // 排序例外只提供有限的近似比较键；不要求区分浮点精度之外的差值。
  test('允许近似相等、正负值、零值及极小数', () {
    expect(msxReadOnlySortValue('0.58'), 0.58);
    expect(msxReadOnlySortValue('0.580000000000000001'),
        msxReadOnlySortValue('0.58'));
    expect(msxReadOnlySortValue('-2'), lessThan(msxReadOnlySortValue('0')));
    expect(msxReadOnlySortValue('1e-30'), greaterThan(0));
  });

  for (final raw in [
    null,
    '',
    'bad',
    'NaN',
    'Infinity',
    '-Infinity',
    '1e999'
  ]) {
    test('缺失、非法或非有限排序键回退零值：$raw', () {
      final value = msxReadOnlySortValue(raw);
      expect(value, 0);
      expect(value.isFinite, isTrue);
    });
  }
}
