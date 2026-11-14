import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_buy_sell_button.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previous = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
  });

  // 挂载真实买卖按钮，隔离网络；买卖及开平仓共用交易许可文案，登录入口保持原有含义。
  for (final side in [MSXPositionDirection.OPEN, MSXPositionDirection.CLOSE]) {
    testWidgets('$side 禁止下单显示不可交易、不能提交，许可恢复后还原买卖文案', (tester) async {
      final observer = LifecycleObserver();
      addTearDown(observer.dispose);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container
          .read(futuresStateProvider(type: MSXKlineMarketType.uType).notifier);
      notifier.updateOrderSide(side);
      notifier.updateOrderType(MSXFuturesOrderType.MARKET);
      notifier.updateIsCanPlaceOrder(false);
      var submissions = 0;
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MSXAppTheme(
            theme: MSXAppThemeData.light(),
            child: MaterialApp(
              navigatorObservers: [observer],
              theme: MSXJCThemeData.light,
              locale: const Locale('zh', 'CN'),
              builder: (_, child) => Consumer(builder: (_, ref, __) {
                kGlobalRef = ref;
                return child!;
              }),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
              home: Scaffold(
                  body: MSXJCFuturesBuySellButtonWidget(
                      addOrderCallback: (_) => submissions++)),
            )),
      ));
      await tester.pumpAndSettle();
      expect(find.text('不可交易'), findsNWidgets(2));
      expect(find.text('休市中'), findsNothing);
      for (final label in find.text('不可交易').evaluate().toList()) {
        await tester.tap(find.byWidget(label.widget));
      }
      await tester.pump(const Duration(seconds: 1));
      expect(submissions, 0);
      notifier.updateIsCanPlaceOrder(true);
      await tester.pump();
      expect(find.text('不可交易'), findsNothing);
      final l10n =
          Lt.of(tester.element(find.byType(MSXJCFuturesBuySellButtonWidget)));
      expect(
          find.text(side == MSXPositionDirection.OPEN
              ? l10n.futures_buy_open_long
              : l10n.futures_buy_close_short),
          findsOneWidget);
      expect(
          find.text(side == MSXPositionDirection.OPEN
              ? l10n.futures_sell_open_short
              : l10n.futures_sell_close_long),
          findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('未登录且禁止下单时继续显示登录', (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    final observer = LifecycleObserver();
    addTearDown(observer.dispose);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container
        .read(futuresStateProvider(type: MSXKlineMarketType.uType).notifier)
        .updateIsCanPlaceOrder(false);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            navigatorObservers: [observer],
            locale: const Locale('zh', 'CN'),
            builder: (_, child) => Consumer(builder: (_, ref, __) {
              kGlobalRef = ref;
              return child!;
            }),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(
                body: MSXJCFuturesBuySellButtonWidget(
                    addOrderCallback: (_) => fail('must not submit'))),
          )),
    ));
    await tester.pumpAndSettle();
    expect(find.text('登录'), findsNWidgets(2));
    expect(find.text('不可交易'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
