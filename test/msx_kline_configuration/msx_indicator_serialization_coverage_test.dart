import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_kline_configuration/msx_kline_params/msx_kline_params.dart';
import 'package:msx/msx_kline_configuration/msx_kline_params/msx_kline_params_state.dart';

void main() {
  // 直接验证真实缓存编码与解析入口，不调用原生 MMKV 或修改用户偏好。
  final fixtures = <String, Map<String, dynamic>>{
    'BOLL': {
      'period': 30,
      'bandwidth': 3.0,
      'upColor': 1,
      'mbColor': 2,
      'dnColor': 3
    },
    'SAR': {'startValue': 0.03, 'maxValue': 0.3, 'sarColor': 4},
    'MACD': {
      'shortPeriod': 10,
      'longPeriod': 20,
      'avgPeriod': 5,
      'difColor': 5,
      'deaColor': 6
    },
    'KDJ': {
      'period': 10,
      'avgPeriod1': 4,
      'avgPeriod2': 5,
      'kColor': 7,
      'dColor': 8,
      'jColor': 9
    },
    'RSI': {
      'rsi1Value': 5,
      'rsi2Value': 10,
      'rsi3Value': 20,
      'rsi1Color': 10,
      'rsi2Color': 11,
      'rsi3Color': 12
    },
    'WR': {'wr1Value': 8, 'wr2Value': 16, 'wr1Color': 13, 'wr2Color': 14},
    'OBV': {'obvColor': 15},
    'StochRSI': {
      'rsiPeriod': 10,
      'stochPeriod': 12,
      'kValue': 4,
      'dValue': 5,
      'kColor': 16,
      'dColor': 17
    },
  };
  final decoders = <String, Map<String, dynamic> Function(String)>{
    'BOLL': (s) => MSXKlineIndicatorPrefs.toBollData(s).toJson(),
    'SAR': (s) => MSXKlineIndicatorPrefs.toSarData(s).toJson(),
    'MACD': (s) => MSXKlineIndicatorPrefs.toMacdData(s).toJson(),
    'KDJ': (s) => MSXKlineIndicatorPrefs.toKdjData(s).toJson(),
    'RSI': (s) => MSXKlineIndicatorPrefs.toRsiData(s).toJson(),
    'WR': (s) => MSXKlineIndicatorPrefs.toWrData(s).toJson(),
    'OBV': (s) => MSXKlineIndicatorPrefs.toObvData(s).toJson(),
    'StochRSI': (s) => MSXKlineIndicatorPrefs.toStochRSIData(s).toJson(),
  };
  for (final entry in fixtures.entries) {
    test('${entry.key} 周期和颜色配置缓存完整往返', () {
      final decoded = decoders[entry.key]!(jsonEncode(entry.value));
      expect(decoded, entry.value);
      expect(decoders[entry.key]!(jsonEncode(decoded)), entry.value);
    });
    test('${entry.key} 非法 JSON 明确报错', () {
      expect(() => decoders[entry.key]!('broken-json'), throwsFormatException);
    });
  }
  test('MA 和 EMA 保存启用标记、可选周期、颜色与顺序', () {
    final json = [
      {'isChecked': true, 'referenceValue': 7, 'color': 1},
      {'isChecked': false, 'referenceValue': null, 'color': 2},
      {'isChecked': true, 'referenceValue': 99, 'color': 3},
    ];
    final decoded = MSXKlineIndicatorPrefs.toProxyDataList(jsonEncode(json));
    expect(decoded.map((e) => e.toJson()), json);
    expect(MSXKlineIndicatorPrefs.toProxyDataList('[]'), isEmpty);
    expect(() => MSXKlineIndicatorPrefs.toProxyDataList('{bad}'),
        throwsFormatException);
  });
  test('默认均线仅开启 7、25、99，独立调用不共享可变列表', () {
    final first = MSXDefaultKlineData.getDefaultMaEmaData();
    expect(first, hasLength(10));
    expect(first.where((e) => e.isChecked).map((e) => e.referenceValue),
        [7, 25, 99]);
    first.first.referenceValue = 1;
    first.clear();
    expect(MSXDefaultKlineData.getDefaultMaEmaData().first.referenceValue, 7);
  });
  test('全部指标参数编码顺序往返，不交换主图与副图配置', () {
    final params = MSXKlineIndicatorParams(
      ma: MSXDefaultKlineData.getDefaultMaEmaData(),
      ema: [],
      boll: MSXDefaultKlineData.getDefaultBollData(),
      sar: MSXDefaultKlineData.getDefaultSarData(),
      macd: MSXDefaultKlineData.getDefaultMacdData(),
      kdj: MSXDefaultKlineData.getDefaultKdjData(),
      rsi: MSXDefaultKlineData.getDefaultRsiData(),
      wr: MSXDefaultKlineData.getDefaultWrData(),
      obv: MSXDefaultKlineData.getDefaultObvData(),
      stochRSI: MSXDefaultKlineData.getDefaultStochRSIData(),
    );
    final decoded = MSXKlineIndicatorParams.decode(params.encode());
    expect(decoded.encode(), params.encode());
    expect(decoded.ma!.where((e) => e.isChecked).map((e) => e.referenceValue),
        [7, 25, 99]);
    expect(decoded.ema, isEmpty);
    expect(decoded.boll!.period, 21);
    expect(decoded.sar!.startValue, 0.02);
    expect(decoded.macd!.shortPeriod, 12);
    expect(decoded.kdj!.period, 9);
    expect(decoded.rsi!.rsi1Value, 6);
    expect(decoded.wr!.wr1Value, 10);
    expect(decoded.stochRSI!.rsiPeriod, 14);
  });
  test('图表参数协议编码保留 false、零样式和高度', () {
    final encoded = <Object?>[
      false,
      true,
      false,
      true,
      false,
      true,
      420.0,
      0,
      1,
      0
    ];
    expect(MSXKlineParams.decode(encoded).encode(), encoded);
  });
  test('默认图表状态更新高度不改变委托和持仓显示开关', () {
    final notifier = MSXKlineParamsState.defaultState();
    addTearDown(notifier.dispose);
    final values = notifier.state!.encode() as List<Object?>;
    expect(values, [true, false, false, false, false, false, 300.0, 0, 1, 1]);
    notifier.updateChartHeight(420);
    final expected = List<Object?>.from(values)..[6] = 420.0;
    expect(notifier.state!.encode(), expected);
    expect(values[6], 300.0);
  });
}
