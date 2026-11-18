import 'package:firebase_core/firebase_core.dart';
// SDK 的 Pigeon 通道仅在原生边界隔离，保留真实埋点编码与交易流程。
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:firebase_analytics_platform_interface/src/pigeon/messages.pigeon.dart';
// The pinned Firebase SDK exposes its platform test harness here.
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_clear_input_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_click_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_order_type_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_trade_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_state_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_trade_left_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_select_spot_unit_dialog.dart';

mixin PanelListenerProbe on ChangeNotifier {
  bool get hasSubscriptions => hasListeners;
}

class PanelDepthController extends MSXDepthClickController
    with PanelListenerProbe {}

class PanelClearController extends MSXClearInputController
    with PanelListenerProbe {}

class PanelSymbolController extends MSXSymbolChangeController
    with PanelListenerProbe {}

class PanelAssetController extends MSXAvailableChangeController
    with PanelListenerProbe {}

class PanelSideController extends MSXStateChangeController
    with PanelListenerProbe {}

class PanelOrderTypeController extends MSXOrderTypeChangeController
    with PanelListenerProbe {}

class PanelOrderRepository extends MSXSpotTradeRepository {
  final orders = <Map<String, Object?>>[];
  Future<dynamic> Function()? response;

  @override
  String? coinConvertAmount(String? quoteCurrency, String? price) => null;

  @override
  Future<dynamic> doOrder(
    MSXSpotMarketConfig? spotMarketBean, {
    required int state,
    required MSXSpotDoOrderModel orderType,
    required MSXBizType bizType,
    String? triggerPrice,
    String? price,
    String? quantity,
    String? quoteQty,
    String? activePrice,
    String? turnRate,
    String? priceDiff,
  }) async {
    orders.add({
      'symbol': spotMarketBean?.symbol,
      'side': state,
      'type': orderType,
      'bizType': bizType,
      'price': price,
      'quantity': quantity,
      'quoteQty': quoteQty,
      'triggerPrice': triggerPrice,
      'activePrice': activePrice,
      'turnRate': turnRate,
      'priceDiff': priceDiff,
    });
    return response == null ? null : await response!();
  }
}

/// 挂载真实下单面板：主题、本地化、Riverpod 和 loading 与应用一致，
/// 仅 Repository 请求及原生平台通道被隔离，不替换表单和提交逻辑。
class SpotTradePanelFixture {
  final key = GlobalKey<MSXSpotTradeLeftWidgetState>();
  final repository = PanelOrderRepository();
  final visible = ValueNotifier(true);
  final revision = ValueNotifier(0);
  MSXSpotMarketConfig config = MSXSpotMarketConfig(
    symbol: 'btc_usdt',
    baseCurrency: 'btc',
    quoteCurrency: 'usdt',
    pricePrecision: 2,
    quantityPrecision: 3,
    baseCurrencyPrecision: 8,
    quoteCurrencyPrecision: 2,
  );
  MSXTickerModel ticker = MSXTickerModel(symbol: 'btc_usdt', close: '100');
  double? quantityStep = 0.001;
  Map<String, MSXAvailable> balances = {
    'usdt': MSXAvailable(quoteAvailable: '1000'),
    'btc': MSXAvailable(baseAvailable: '10'),
  };
  final depth = PanelDepthController();
  final clear = PanelClearController();
  final symbol = PanelSymbolController();
  final assets = PanelAssetController();
  final tickers = MSXTickersChangeController();
  PanelSideController side = PanelSideController();
  final orderType = PanelOrderTypeController();
  final trade = MSXSpotTradeController();
  bool allowsOrder = true;
  int rejections = 0;
  int completions = 0;
  int unknownOutcomes = 0;
  int precisionErrors = 0;
  final sideChanges = <int>[];
  final typeChanges = <MSXSpotDoOrderModel>[];

  MSXSpotTradeLeftWidgetState get state => key.currentState!;

  static Future<void> initializePlatform() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
        'dev.flutter.pigeon.firebase_analytics_platform_interface.FirebaseAnalyticsHostApi.logEvent',
        FirebaseAnalyticsHostApi.pigeonChannelCodec,
      ),
      (_) async => <Object?>[null],
    );
    for (final name in ['com.adjust.sdk/api']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
  }

  Future<void> mount(
    WidgetTester tester, {
    MSXSpotProduct product = MSXSpotProduct.spot,
    MSXSpotDoOrderModel type = MSXSpotDoOrderModel.limit,
    int sell = 0,
    bool continuous = false,
    bool loggedIn = true,
  }) async {
    await Lokalise.initMock();
    final blocked = MSXEnvironmentSwitchGate.blocked;
    final user = MSXUserInfoCase().getUserInfoCase;
    final navigator = Global.navigatorKey;
    final indicator = EasyLoading.instance.indicatorWidget;
    final animation = EasyLoading.instance.animationDuration;
    // 与 loading 专项测试一致，静态指示器隔离无限动画，仍验证真实遮罩状态。
    EasyLoading.instance
      ..indicatorWidget = const SizedBox(width: 24, height: 24)
      ..animationDuration = Duration.zero;
    MSXEnvironmentSwitchGate.blocked = true;
    MSXUserInfoCase().setUserInfoCase = loggedIn
        ? MSXUserInfoModel(token: 'fixture-session', loginPwd: '1')
        : null;
    Global.navigatorKey = GlobalKey<NavigatorState>();
    final router = GoRouter(navigatorKey: Global.navigatorKey, routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
                  body: SingleChildScrollView(
                      child: SizedBox(
                width: 360,
                child: AnimatedBuilder(
                    animation: Listenable.merge([visible, revision]),
                    builder: (_, __) => !visible.value
                        ? const SizedBox.shrink()
                        : MSXSpotTradeLeftWidget(
                            MSXBizType.spot,
                            key: key,
                            product: product,
                            state: sell,
                            orderType: type,
                            keyOrderType: GlobalKey(),
                            tradeController: trade,
                            tradeRepository: repository,
                            canPlaceSessionOrder: (_) => allowsOrder,
                            showSessionOrderRejection: () {
                              rejections++;
                              return true;
                            },
                            onChanged: sideChanges.add,
                            orderTypeOnChanged: typeChanges.add,
                            depthClickController: depth,
                            clearInputController: clear,
                            symbolChangeController: symbol,
                            assetChangeController: assets,
                            tickersChangeController: tickers,
                            stateChangeController: side,
                            orderTypeChangeController: orderType,
                            precisionErrorBack: () => precisionErrors++,
                            onRealHeightChange: (_) {},
                            doOrderComplete: () => completions++,
                            onOrderOutcomeUnknown: () => unknownOutcomes++,
                            continuouslyPlacingOrders: continuous,
                            currentTickerSize: quantityStep,
                            spotTicker24h: ticker,
                            assets: balances,
                            currentSymbolConfig: config,
                          )),
              )))),
    ]);
    addTearDown(() async {
      await unmount(tester);
      MSXEnvironmentSwitchGate.blocked = blocked;
      MSXUserInfoCase().setUserInfoCase = user;
      Global.navigatorKey = navigator;
      EasyLoading.instance
        ..indicatorWidget = indicator
        ..animationDuration = animation;
      router.dispose();
      visible.dispose();
      revision.dispose();
      for (final controller in [
        depth,
        clear,
        symbol,
        assets,
        tickers,
        side,
        orderType
      ]) {
        controller.dispose();
      }
      trade.onClose();
    });
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          builder: EasyLoading.init(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, TextEditingController controller,
      String text) async {
    final input = find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller == controller);
    await tester.ensureVisible(input);
    await tester.enterText(input, text);
    await tester.pump();
  }

  Future<void> selectAmountUnit(WidgetTester tester, int index) async {
    if (state.amountIndex == index) return;
    // 面板输入非空时隐藏单位入口；按真实交互先清空并收起键盘。
    if (state.controllerAmount.text.isNotEmpty) {
      await enter(tester, state.controllerAmount, '');
    }
    state.focusNodeAmount.unfocus();
    await tester.pumpAndSettle();
    final field = find.byWidgetPredicate((widget) =>
        widget is MSXCommonTradeTextfieldWidget &&
        widget.controller == state.controllerAmount);
    final label = index == 0 ? 'USDT' : 'BTC';
    final unit = find.descendant(of: field, matching: find.text(label));
    await tester.ensureVisible(unit);
    await tester.pumpAndSettle();
    await tester.tap(unit);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(MSXUnitSelectDialog),
      matching: find.text(index == 0 ? 'BTC' : 'USDT'),
    ));
    await tester.pumpAndSettle();
    expect(state.amountIndex, index);
  }

  Future<void> rebuild(WidgetTester tester, {bool settle = true}) async {
    revision.value++;
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Future<void> switchSymbol(WidgetTester tester, {bool settle = true}) async {
    config = MSXSpotMarketConfig(
      symbol: 'eth_usdt',
      baseCurrency: 'eth',
      quoteCurrency: 'usdt',
      pricePrecision: 3,
      quantityPrecision: 4,
      baseCurrencyPrecision: 8,
      quoteCurrencyPrecision: 3,
    );
    ticker = MSXTickerModel(symbol: 'eth_usdt', close: '200');
    quantityStep = 0.0001;
    balances = {
      'usdt': MSXAvailable(quoteAvailable: '2000'),
      'eth': MSXAvailable(baseAvailable: '20'),
    };
    await rebuild(tester, settle: settle);
    symbol.changeSymbol(MSXBizType.spot, config.symbol, false);
    clear.clearInput();
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Future<void> removePanel(WidgetTester tester) async {
    visible.value = false;
    await tester.pumpAndSettle();
  }

  Future<void> unmount(WidgetTester tester) async {
    await removePanel(tester);
    MSXLoading.dismiss();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }
}
