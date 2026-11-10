import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_enum/msx_early_warning_enum.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_model/msx_early_warning_model.dart';
import 'package:msx/generated/jc_assets.dart';

void main() {
  // 前三种为价格预警，后两种为涨跌幅预警，不能共用阈值单位。
  for (final type in MSXEarlyWarningType.values) {
    test('预警 ${type.name} 的协议值、分类和箭头映射', () {
      final model = MSXEarlyWarningModel.fromMap({
        'id': 7,
        'bizType': 'SPOT',
        'symbolId': 8,
        'type': type.value,
        'targetValue': 350,
        'repeatEnabled': 1,
      });
      expect(model.type, type);
      expect(model.id, 7);
      expect(model.symbolId, 8);
      expect(model.bizType, 'SPOT');
      expect(model.targetValue, 350);
      expect(model.repeatEnabled, 1);
      expect(type.isPriceType, type.value < 3);
      final expectedAsset = type.value == 0
          ? MsximageAsset.assetSvgMsxKEarlyWarningArrowRight
          : [1, 3].contains(type.value)
              ? MsximageAsset.assetSvgMsxKEarlyWarningArrowUp
              : MsximageAsset.assetSvgMsxKEarlyWarningArrowDown;
      expect(type.assets(), expectedAsset);
    });
  }
  for (final value in <dynamic>[null, -1, 5, '1', 'bad']) {
    test('未知预警类型 $value 不映射为有效价格预警', () {
      expect(MSXEarlyWarningType.fromValue(value), isNull);
      expect(MSXEarlyWarningModel.fromMap({'type': value}).type, isNull);
    });
  }
  test('零阈值和不重复提醒保持零，缺失目标保持未知', () {
    final model = MSXEarlyWarningModel.fromMap({
      'bizType': 'FUTURES',
      'targetValue': 0,
      'repeatEnabled': 0,
    });
    expect(model.targetValue, 0);
    expect(model.repeatEnabled, 0);
    expect(model.bizType, 'FUTURES');
    expect(MSXEarlyWarningModel.fromMap({}).targetValue, isNull);
    final channel =
        MSXEarlyWarningAlertTypeModel.fromMap({'code': 0, 'name': 'Fixture'});
    expect(channel.code, 0);
    expect(channel.name, 'Fixture');
  });
}
