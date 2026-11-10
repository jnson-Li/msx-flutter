import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params_state.dart';

void main() {
  test('均线只传启用且有周期的配置，保留顺序和颜色', () {
    final settings = [
      MSXProxyData(isChecked: true, referenceValue: 13, color: 0xFF112233),
      MSXProxyData(isChecked: false, referenceValue: 21, color: 0xFF445566),
      MSXProxyData(isChecked: true, color: 0xFF778899),
      MSXProxyData(isChecked: true, referenceValue: 55, color: 0xFFABCDEF),
    ];
    final style = MainChartStyle();
    expect(
        MSXKlineIndicatorSettingsUtils.initMainChartStyle(
            style, settings, settings, null, null),
        same(style));
    expect(style.maSettings.map((e) => e.value), [13, 55]);
    expect(style.emaSettings.map((e) => e.value), [13, 55]);
    expect(style.maSettings.map((e) => e.color),
        [const Color(0xFF112233), const Color(0xFFABCDEF)]);
    expect(style.emaSettings.map((e) => e.color),
        [const Color(0xFF112233), const Color(0xFFABCDEF)]);
  });
  // 缺失配置保持当前图表；明确空列表代表用户关闭全部均线。
  test('null 不覆盖图表配置，空列表清空已启用均线', () {
    final style = MainChartStyle();
    final original = style.maSettings;
    MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        style, null, null, null, null);
    expect(style.maSettings, same(original));
    MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        style, [], [], null, null);
    expect(style.maSettings, isEmpty);
    expect(style.emaSettings, isEmpty);
  });
  test('BOLL 与 SAR 参数缺失走默认值，自定义参数覆盖周期及颜色', () {
    final style = MainChartStyle();
    MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        style,
        null,
        null,
        MSXBollData(upColor: 1, mbColor: 2, dnColor: 3),
        MSXSarData(sarColor: 4));
    expect(style.bollIndicatorSetting.mid, 21);
    expect(style.bollIndicatorSetting.std, 2);
    expect(style.sarIndicatorSetting.minAF, 0.02);
    expect(style.sarIndicatorSetting.maxAF, 0.2);
    MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        style,
        null,
        null,
        MSXBollData(
            period: 30, bandwidth: 3, upColor: 5, mbColor: 6, dnColor: 7),
        MSXSarData(startValue: 0.04, maxValue: 0.4, sarColor: 8));
    expect([style.bollIndicatorSetting.mid, style.bollIndicatorSetting.std],
        [30, 3]);
    expect(style.bollIndicatorSetting.mdColor, const Color(0x00000006));
    expect(style.bollIndicatorSetting.upColor, const Color(0x00000005));
    expect(style.bollIndicatorSetting.dnColor, const Color(0x00000007));
    expect(style.sarIndicatorSetting.minAF, 0.04);
    expect(style.sarIndicatorSetting.maxAF, 0.4);
    expect(style.sarIndicatorSetting.upColor, const Color(0x00000008));
    expect(style.sarIndicatorSetting.downColor, const Color(0x00000008));
  });
  test('副图缺失配置不覆盖已存在的指标对象', () {
    final style = SecondaryChartStyle();
    final original = style.macdSetting;
    expect(
        MSXKlineIndicatorSettingsUtils.initSecondaryChartStyle(
            style, null, null, null, null, null, null),
        same(style));
    expect(style.macdSetting, same(original));
  });
  for (final useDefaults in [true, false]) {
    test('副图参数映射及默认周期 useDefaults=$useDefaults', () {
      final style = SecondaryChartStyle();
      MSXKlineIndicatorSettingsUtils.initSecondaryChartStyle(
          style,
          MSXMacdData(
              shortPeriod: useDefaults ? null : 10,
              longPeriod: useDefaults ? null : 20,
              avgPeriod: useDefaults ? null : 5,
              difColor: 1,
              deaColor: 2),
          MSXKdjData(
              period: useDefaults ? null : 10,
              avgPeriod1: useDefaults ? null : 4,
              avgPeriod2: useDefaults ? null : 5,
              kColor: 3,
              dColor: 4,
              jColor: 5),
          MSXRsiData(
              rsi1Value: useDefaults ? null : 5,
              rsi2Value: useDefaults ? null : 10,
              rsi3Value: useDefaults ? null : 20,
              rsi1Color: 6,
              rsi2Color: 7,
              rsi3Color: 8),
          MSXWrData(
              wr1Value: useDefaults ? null : 8,
              wr2Value: useDefaults ? null : 16,
              wr1Color: 9,
              wr2Color: 10),
          MSXObvData(obvColor: 11),
          MSXStochRSIData(
              rsiPeriod: useDefaults ? null : 10,
              stochPeriod: useDefaults ? null : 12,
              kValue: useDefaults ? null : 4,
              dValue: useDefaults ? null : 5,
              kColor: 12,
              dColor: 13));
      expect([
        style.macdSetting.short,
        style.macdSetting.long,
        style.macdSetting.ma
      ], useDefaults ? [12, 26, 9] : [10, 20, 5]);
      expect([
        style.kdjSetting.period,
        style.kdjSetting.maPeriod1,
        style.kdjSetting.maPeriod2
      ], useDefaults ? [9, 3, 3] : [10, 4, 5]);
      expect(style.rsiSettings.map((e) => e.value),
          useDefaults ? [6, 12, 24] : [5, 10, 20]);
      expect(style.wrSettings.map((e) => e.value),
          useDefaults ? [10, 6] : [8, 16]);
      expect([
        style.stochRSIIndicatorSetting.rsiLength,
        style.stochRSIIndicatorSetting.stochLength,
        style.stochRSIIndicatorSetting.smoothK,
        style.stochRSIIndicatorSetting.smoothD
      ], useDefaults ? [14, 14, 3, 3] : [10, 12, 4, 5]);
      expect(style.macdSetting.difColor, const Color(0x00000001));
      expect(style.macdSetting.deaColor, const Color(0x00000002));
      expect(style.kdjSetting.jColor, const Color(0x00000005));
      expect(style.rsiSettings.last.color, const Color(0x00000008));
      expect(style.wrSettings.last.color, const Color(0x0000000A));
      expect(style.obvSettings.color, const Color(0x0000000B));
      expect(style.stochRSIIndicatorSetting.kColor, const Color(0x0000000C));
      expect(style.stochRSIIndicatorSetting.dColor, const Color(0x0000000D));
    });
  }
}
