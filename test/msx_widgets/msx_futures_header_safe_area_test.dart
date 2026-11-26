import 'package:flutter/services.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_body_layout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_main/msx_pages/msx_main_trade_page.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_header_market.dart';
import 'package:msx/msx_widgets/msx_maxwidth_container.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
  });

  // 使用真实顶部行情组件及本地 Provider 币对，普通合约不会启动 RWA 时段请求。
  // 长名称与顶部迷你 K 线入口同时出现时，左右操作也必须留在正文安全区内。
  testWidgets('长合约标题按正文宽度限制，Duo和普通iPhone均不溢出', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    const market = MSXKlineMarketType.uType;
    container
        .read(futuresStateProvider(type: market).notifier)
        .updateSymbol(MSXFuturesSymbolModel.fromMap({
          'id': 100,
          'symbol': 'verylongtokenname_usdt',
          'baseCoin': 'verylongtokenname',
          'quoteCoin': 'usdt',
          'underlyingType': 'U_BASED',
          'contractSize': '1',
          'minQty': '1',
        }));
    for (final width in [320.0, 375.0, 430.0, 466.0]) {
      tester.view.physicalSize = Size(width, 900);
      MSXJCScreenUtil.get();
      for (final right in [0.0, if (width == 466) 84.0]) {
        await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(
                  size: Size(width, 900),
                  padding: EdgeInsets.only(right: right)),
              child: Scaffold(
                  body: MSXMainTradeLayout(
                      child: MSXJCFuturesHeadMarketWidget(
                coinType: market,
                jcMiniKlinePosition: MSXJCMiniKlinePosition.top,
                onMiniKlineClick: (_) {},
              ))),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final symbol = tester.getRect(find.byType(MSXMaxWidthContainer));
        final action = tester
            .getRect(find.byKey(const ValueKey('trade-mini-kline-toggle')));
        expect(symbol.right, lessThan(action.left));
        expect(
            tester
                .getRect(find.byKey(const ValueKey('trade-full-kline-link')))
                .right,
            lessThanOrEqualTo(width - right));
        expect(tester.takeException(), isNull);
      }
    }
  });
  testWidgets('首页长币对排行收窄后保留价格且不溢出', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    MSXJCScreenUtil.get();
    for (final kind in ['spot', 'futures', 'onchain', 'stock']) {
      for (final width in [320.0, 375.0, 430.0, 466.0]) {
        tester.view.physicalSize = Size(width, 900);
        MSXJCScreenUtil.get();
        for (final right in [0.0, if (width == 466) 84.0]) {
          await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                  size: Size(width, 900),
                  padding: EdgeInsets.only(right: right)),
              child: Scaffold(
                  body: MSXHomeBodyLayout(
                      child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: MSXRankingListSymbolView(
                  symbolName: 'VERYLONGTOKENNAME',
                  quoteName: 'USDT',
                  isSpot: kind == 'spot',
                  isOnChain: kind == 'onchain',
                  isStocks: kind == 'stock',
                  typeName: '永续',
                  logoWidget: const SizedBox(width: 24),
                  closePrice: '123,456.78',
                  convertPrice: '\$123,456.78',
                ),
              ))),
            ),
          ));
          await tester.pumpAndSettle();
          final price = find.widgetWithText(AutoSizeText, '123,456.78');
          final converted = find.text('\$123,456.78');
          expect(tester.getSize(price).width, greaterThan(50));
          expect(tester.getRect(price).right,
              lessThanOrEqualTo(width - right - 16));
          expect(tester.getRect(price).right,
              closeTo(tester.getRect(converted).right, 0.01),
              reason: '$kind $width $right');
          expect(tester.takeException(), isNull, reason: '$kind $width $right');
        }
      }
    }
  });

  testWidgets('首页 RWA 现货最新价与第二行价格和表头对齐', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final size in const [Size(466, 678), Size(951, 669)]) {
      tester.view.physicalSize = size;
      MSXJCScreenUtil.get();
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: const EdgeInsets.only(right: 84),
          ),
          child: Scaffold(
            body: MSXHomeBodyLayout(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    MSXRankingListTitleView(),
                    MSXRankingListSymbolView(
                      symbolName: 'AAPL.M',
                      baseCode: 'AAPL',
                      quoteName: 'USDT',
                      logoWidget: const SizedBox(width: 24),
                      closePrice: '350.64',
                      convertPrice: '\$350.07',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final latest = find.widgetWithText(AutoSizeText, '350.64');
      final convert = find.text('\$350.07');
      final heading = find.text('最新价');
      expect(tester.getTopRight(latest).dx,
          closeTo(tester.getTopRight(heading).dx, 0.01));
      expect(tester.getTopRight(convert).dx,
          closeTo(tester.getTopRight(heading).dx, 0.01));
      expect(tester.getTopLeft(find.text('AAPL.M')).dx, 48);
      expect(tester.takeException(), isNull);
    }
  });
}
