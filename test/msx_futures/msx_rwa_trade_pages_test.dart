import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home_futures/msx_futures_page_list.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_rwa/msx_pages/msx_rwa_futures_page.dart';
import 'package:msx/msx_rwa/msx_pages/msx_rwa_spot_page.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';

void main() {
  setUp(() async => Lokalise.initMock());
  // 检查页面组合而不挂载交易视图，避免原生插件、账户接口及 WebSocket 进入默认单测。
  // RWA 使用独立视图实例，且无法从币对入口误切换为普通合约市场。
  test('RWA futures owns its view and always opens the RWA pair selector', () {
    final controller = MSXSymbolChangeController();
    addTearDown(controller.dispose);
    MSXKlineMarketType? openedMarket;
    final page = MSXRwaFuturesPage(
      symbolChangeController: controller,
      openFuturesDrawer: (market) => openedMarket = market,
    );
    final wrapper = page.build(_UnusedContext()) as PageViewLifecycleWrapper;
    final view = wrapper.child as MSXJCHomeFuturesPageList;
    expect(view.coinType, MSXKlineMarketType.rwaFutures);
    expect(view.key, const ValueKey('rwa_futures_trade_view'));
    expect(view.symbolChangeController, same(controller));
    view.openFuturesDrawer(MSXKlineMarketType.uType);
    expect(openedMarket, MSXKlineMarketType.rwaFutures);
  });

  test('RWA view listens to its own market rather than the U-based market', () {
    final source = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    final start = source.indexOf('    _subMarketSymbolM = ref.listenManual(');
    final end = source.indexOf('    _subGetHttpPositions =', start);
    expect(start, greaterThanOrEqualTo(0));
    expect(end, greaterThan(start));
    final listeners = source.substring(start, end);
    expect('futuresStateProvider(type: widget.coinType)'.allMatches(listeners),
        hasLength(2));
    expect(listeners, isNot(contains('MSXKlineMarketType.uType')));
    expect(source, contains('_subMarketSymbolM?.close()'));
    expect(source, contains('_subMarketAllPositionList?.close()'));
  });

  test('trade market isolation remains wired after list and chart withdrawal',
      () {
    // 币对列表和 K线交给其他同事维护；主交易页仍独立加载配置、收藏和杠杆模式。
    final trade = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    final header =
        File('lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart')
            .readAsStringSync();
    // RWA 配置统一走共享 Repository；普通 U/币本位仍走对应的配置接口。
    expect(trade, contains('widget.coinType == MSXKlineMarketType.rwaFutures\n'
        '        ? await MSXFuturesMarketDataRepository.instance\n'
        '            .load(widget.coinType, refresh: noCache)'));
    expect(trade, contains('getFuturesUMarketConfigList(noCache: noCache)'));
    expect(trade, contains('getFuturesBMarketConfigList(noCache: noCache)'));
    expect(trade, contains('getOptionalList(marketType: widget.coinType)'));
    expect(trade, contains('leverModelProvider(widget.coinType)'));
    expect(header, contains('type: 0, marketType: _coinType'));
    expect(header, contains('type: 1, marketType: _coinType'));
    expect(header, contains('getOptionalList(marketType: _coinType)'));
  });

  testWidgets(
      'RWA spot keeps the localized pending state without trading views',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: MSXRwaSpotPage(),
    ));
    await tester.pumpAndSettle();
    final strings = Lt.of(tester.element(find.byType(MSXRwaSpotPage)));
    expect(find.text(strings.home_rwa_spot_pending), findsOneWidget);
    expect(find.byType(MSXJCHomeFuturesPageList), findsNothing);
  });
}

class _UnusedContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
