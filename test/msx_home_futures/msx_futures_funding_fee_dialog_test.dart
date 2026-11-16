import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_funding_fee_dialog.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    for (final locale in [const Locale('zh', 'CN'), const Locale('en')]) {
      testWidgets('$market $locale 了解更多关闭说明并携带当前市场、币对进入资金费率首项', (tester) async {
        final h = _Harness(market, locale);
        await h.mount(tester);
        await tester.tap(find.text('open-fee'));
        await tester.pumpAndSettle();
        final context =
            tester.element(find.byType(MSXCommonTipsBottomSheetDialog));
        final strings = Lt.of(context);
        final sheet = tester.widget<MSXCommonTipsBottomSheetDialog>(
            find.byType(MSXCommonTipsBottomSheetDialog));
        expect(sheet.content,
            strings.flutter_funding_rates_tips_new.format(['8']));
        expect(sheet.linkText, ' ${strings.learn_more}');
        expect(find.text(strings.confirm), findsOneWidget);

        // 点击真实富文本链接，验证弹窗退出、实际 GoRouter 参数和返回栈。
        await tester.tapOnText(find.textRange.ofSubstring(strings.learn_more));
        await tester.pumpAndSettle();
        expect(h.destination, {
          'coinType': market.value,
          'symbol': h.symbol,
          'index': '0',
        });
        expect(find.text('funding-rate-destination'), findsOneWidget);
        expect(find.byType(MSXCommonTipsBottomSheetDialog, skipOffstage: false),
            findsNothing);
        h.router.pop();
        await tester.pumpAndSettle();
        expect(find.text('open-fee'), findsOneWidget);
        expect(h.router.canPop(), isFalse);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('$market 确认只关闭弹窗、不进入详情', (tester) async {
      final h = _Harness(market, const Locale('zh', 'CN'));
      await h.mount(tester);
      await tester.tap(find.text('open-fee'));
      await tester.pumpAndSettle();
      final context =
          tester.element(find.byType(MSXCommonTipsBottomSheetDialog));
      await tester.tap(find.text(Lt.of(context).confirm));
      await tester.pumpAndSettle();
      expect(h.destination, isNull);
      expect(find.byType(MSXCommonTipsBottomSheetDialog), findsNothing);
      expect(h.router.canPop(), isFalse);
      expect(tester.takeException(), isNull);
    });
  }
}

// 复用生产弹窗和导航，只替换详情路由内容，避免详情行情请求污染交互测试。
class _Harness {
  _Harness(this.market, this.locale);
  final MSXKlineMarketType market;
  final Locale locale;
  String get symbol =>
      market == MSXKlineMarketType.rwaFutures ? 'aapl_usdt' : 'btc_usdt';
  Map<String, String>? destination;
  late final GoRouter router;

  Future<void> mount(WidgetTester tester) async {
    router = GoRouter(initialLocation: '/trade', routes: [
      GoRoute(
        path: '/trade',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => showFuturesFundingFeeDialog(context,
                coinType: market, symbol: symbol, collectionInterval: '8'),
            child: const Text('open-fee'),
          ),
        ),
      ),
      GoRoute(
        path: MSXJCFuturesRouters.futuresInforsPage,
        builder: (context, state) {
          destination = state.queryParams;
          return const Scaffold(body: Text('funding-rate-destination'));
        },
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp.router(
        routerConfig: router,
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
      ),
    ));
    await tester.pumpAndSettle();
  }
}
