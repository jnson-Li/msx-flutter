import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_position_model.dart';

void main() {
  group('MSXFuturesPositionModel.closeOrderSize', () {
    test('从标准 closeOrderSize 字段读取平仓挂单量', () {
      final position = MSXFuturesPositionModel.fromMap({
        'closeOrderSize': '2.5',
      });

      expect(position.closeOrderSize, '2.5');
    });

    test('零平仓挂单量保留为 0', () {
      final position = MSXFuturesPositionModel.fromMap({
        'closeOrderSize': 0,
      });

      expect(position.closeOrderSize, '0');
    });

    test('缺失平仓挂单量时使用空值而不是字符串 null', () {
      final position = MSXFuturesPositionModel.fromMap({});

      expect(position.closeOrderSize, '');
    });
  });
}
