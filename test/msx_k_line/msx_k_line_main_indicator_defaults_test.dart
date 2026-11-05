import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show appInfoProvider;
import 'package:msx/msx_widgets/msx_app_info_widget.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_params.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_params_state.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_chart_main_widget.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_widgets/msx_multi_selector_tab_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_prefs.dart';

void main() {
  // 注入本地读取结果，验证真实偏好入口，隔离原生 MMKV 和用户实际设置。
  Future<List<MainState>> load(List<String>? saved) {
    return MSXKlineDataPrefs.getMainStates(readStringList: (key) {
      return key == 'mainStatesSelectionV2' ? saved : null;
    });
  }

  test('没有保存主图指标时默认显示 MA', () async {
    expect(await load(null), [MainState.MA]);
  });

  test('旧版未选中的空缓存升级后默认选中 MA', () async {
    final states = await MSXKlineDataPrefs.getMainStates(
        readStringList: (key) => key == 'mainStates' ? [] : null);
    expect(states, [MainState.MA]);
  });

  test('旧版已选择的其他主图指标保持原样', () async {
    final states = await MSXKlineDataPrefs.getMainStates(
        readStringList: (key) => key == 'mainStates' ? ['ema'] : null);
    expect(states, [MainState.EMA]);
  });

  // 用相同内存存储验证真实读写入口，确保取消 MA 后重进页面也不会强制开启。
  test('保存主动关闭后重新加载保持关闭，再选择 MA 能恢复', () async {
    final storage = <String, List<String>>{'mainStates': []};
    Future<List<MainState>> reload() =>
        MSXKlineDataPrefs.getMainStates(readStringList: (key) => storage[key]);
    Future<void> save(List<MainState> states) =>
        MSXKlineDataPrefs.setMainStates(states,
            writeStringList: (key, values) => storage[key] = List.of(values));
    expect(await reload(), [MainState.MA]);
    await save([]);
    expect(await reload(), isEmpty);
    await save([MainState.MA]);
    expect(await reload(), [MainState.MA]);
    expect(storage['mainStates'], ['ma']);
  });

  test('用户手动关闭全部指标后不重新开启 MA', () async {
    expect(await load([]), isEmpty);
  });

  test('恢复已有指标的选择和顺序，不额外加入 MA', () async {
    expect(await load(['ema', 'boll', 'sar']),
        [MainState.EMA, MainState.BOLL, MainState.SAR]);
    expect(await load(['ma', 'ema']), [MainState.MA, MainState.EMA]);
  });

  test('忽略未知历史指标，不覆盖已保存的选择', () async {
    expect(await load(['unknown', 'boll']), [MainState.BOLL]);
    expect(await load(['unknown']), isEmpty);
  });

  test('不同读取不会共享可变的默认指标列表', () async {
    final first = await load(null);
    first.clear();
    expect(await load(null), [MainState.MA]);
  });

  test('Provider 首次状态和加载失败回退状态也默认开启 MA', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(klineDataParamsProvider)?.mainStates, [MainState.MA]);
    final fallback = MSXKlineDataParamsState.defaultState();
    addTearDown(fallback.dispose);
    expect(fallback.state?.mainStates, [MainState.MA]);
  });

  // 挂载实际图表，检查最终传给 KChartWidget 的指标，而不仅检查偏好读取函数。
  for (final saved in <List<MainState>?>[
    null,
    [],
    [MainState.BOLL]
  ]) {
    testWidgets('真实 K 线主图使用默认或已保存的指标 $saved', (tester) async {
      await Lokalise.initMock();
      appInfoProvider = StateNotifierProvider((ref) => MSXAppInfoState(null));
      final container = ProviderContainer(overrides: [
        if (saved != null)
          klineDataParamsProvider.overrideWith((ref) =>
              MSXKlineDataParamsState(MSXKlineDataParams(mainStates: saved))),
      ]);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MSXAppTheme(
          theme: MSXAppThemeData.dark(),
          child: MaterialApp(
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(
                body: MSXKChartMainWidget(
              marketType: MSXKlineMarketType.spot,
              chartHeight: 236,
              secondaryChartCount: 0,
              isShowKChart: true,
              selectedInterval: MSXKlineInterval.minute15,
              isLoading: false,
              klineDatas: [
                KLineEntity.fromCustom(
                  open: 1,
                  close: 2,
                  high: 2,
                  low: 1,
                  vol: 1,
                  time: 1735689600000,
                )
              ],
              bidEntitys: const [],
              askEntitys: const [],
            )),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final chart = tester.widget<KChartWidget>(find.byType(KChartWidget));
      expect(chart.mainCharts, saved ?? [MainState.MA]);
      final selector = tester.widget<MSXMultiSelectorTabWidget>(
          find.byWidgetPredicate((widget) =>
              widget is MSXMultiSelectorTabWidget &&
              widget.options.contains('MA')));
      expect(selector.selectedOptions,
          (saved ?? [MainState.MA]).map(MSXKChartUtils.mainStateName).toList());
      expect(tester.takeException(), isNull);
    });
  }
}
