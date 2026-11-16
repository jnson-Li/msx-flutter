import 'dart:ffi' show Pointer, Void;

// 隔离表单 MMKV FFI，不增加应用依赖。
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_top_title_bottom_value.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_position_list_cell.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_form_stack.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

const _cases = [
  _Settlement('可用不足分摊支出1U', '0.5', '10.5', '0', '9.5', '9.5'),
  _Settlement('可用充足支付1U保证金不变', '100', '110', '99', '109', '10'),
  _Settlement('收到1U进入可用余额', '100', '110', '101', '111', '10'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final originalMmkv = MMKVPluginPlatform.instance;
  setUpAll(() async {
    MMKVPluginPlatform.instance = _MemoryMmkv();
    await MSXMMKVUtil.initialize(rootDir: 'isolated-funding-fixture');
  });
  tearDownAll(() => MMKVPluginPlatform.instance = originalMmkv);
  setUp(() async {
    await Lokalise.initMock();
    final previous = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
  });

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    for (final transport in ['snapshot', 'websocket']) {
      for (final scenario in _cases) {
        testWidgets('${market.name} $transport ${scenario.name}',
            (tester) async {
          final h = _Harness(market, tester);
          await h.mount();
          // 后端结算前/后快照均显式给定，不在测试中实现或模拟服务端扣费算法。
          h.publish(scenario.beforeAvailable, scenario.beforeWallet, '10',
              transport: transport, revision: 1);
          await tester.pumpAndSettle();
          h.expectValues(scenario.beforeAvailable, '10');

          final formState =
              tester.state(find.byType(MSXJCFuturesTradeFormStackWidget));
          final cellState = tester.state(find.byType(MSXJCPositionListCell));
          h.publish(scenario.afterAvailable, scenario.afterWallet,
              scenario.afterMargin,
              transport: transport, revision: 2);
          await tester.pumpAndSettle();
          h.expectValues(scenario.afterAvailable, scenario.afterMargin);
          // 保留同一表单和持仓 Cell，证明订阅更新即可刷新，不靠销毁重建页面。
          expect(tester.state(find.byType(MSXJCFuturesTradeFormStackWidget)),
              same(formState));
          expect(tester.state(find.byType(MSXJCPositionListCell)),
              same(cellState));
          h.publish(scenario.afterAvailable, scenario.afterWallet,
              scenario.afterMargin,
              transport: transport, revision: 3);
          await tester.pumpAndSettle();
          h.expectValues(scenario.afterAvailable, scenario.afterMargin);
          await tester.pumpWidget(const SizedBox());
          expect(tester.takeException(), isNull);
        });
      }
    }
    testWidgets('${market.name} 未登录、登录后刷新与退出后的结算消息边界', (tester) async {
      final h = _Harness(market, tester);
      await h.mount();
      MSXUserInfoCase().setUserInfoCase = null;
      h.publish('99', '109', '10', transport: 'websocket', revision: 1);
      expect(h.state.allPositionList, isEmpty);
      expect(h.state.balanceModelList, isEmpty);
      MSXUserInfoCase().setUserInfoCase =
          MSXUserInfoModel(token: 'fixture-session');
      h.publish('100', '110', '10', transport: 'websocket', revision: 2);
      await tester.pumpAndSettle();
      h.expectValues('100', '10');
      h.publish('99', '109', '10', transport: 'websocket', revision: 3);
      await tester.pumpAndSettle();
      h.expectValues('99', '10');
      MSXUserInfoCase().setUserInfoCase = null;
      h.publish('0', '9.5', '9.5', transport: 'websocket', revision: 4);
      expect(h.state.balanceM.availableBalanceBase, '99');
      expect(h.state.allPositionList.single.isolatedMargin, '10');
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
    testWidgets('${market.name} 页面销毁后忽略迟到结算消息', (tester) async {
      final h = _Harness(market, tester);
      await h.mount();
      h.publish('100', '110', '10', transport: 'websocket', revision: 1);
      await tester.pumpAndSettle();
      h.expectValues('100', '10');
      await tester.pumpWidget(const SizedBox());
      h.publish('0', '9.5', '9.5', transport: 'websocket', revision: 2);
      expect(h.state.balanceM.availableBalanceBase, '100');
      expect(h.state.allPositionList.single.isolatedMargin, '10');
      expect(tester.takeException(), isNull);
    });
  }
}

class _MemoryMmkv extends MMKVPluginPlatform {
  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;
  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);
  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() => (_, __) => 0;
  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) encodeBoolFunc() =>
      (_, __, ___) => 1;
  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) decodeBoolFunc() =>
      (_, __, fallback) => fallback;
}

class _Settlement {
  const _Settlement(this.name, this.beforeAvailable, this.beforeWallet,
      this.afterAvailable, this.afterWallet, this.afterMargin);
  final String name, beforeAvailable, beforeWallet;
  final String afterAvailable, afterWallet, afterMargin;
}

class _Harness {
  _Harness(this.market, this.tester) {
    container = ProviderContainer(overrides: [
      stopPLProvider(
              coinType: market,
              stopPLType: MSXFuturesStopPLSettingsTabType.order)
          .overrideWith((ref) => MSXFuturesStopPLState(
                isHighSettings: false,
                priceType: MSXJCCoinSelectedPrice.MARK,
                isEnableP: true,
                isEnableL: true,
                isBuyLong: true,
                isProfitDelegateMarket: true,
                isLossDelegateMarket: true,
                pTriggerNormalPrice: '',
                lTriggerNormalPrice: '',
                pTriggerPrice: '',
                pDelegatePrice: '',
                lTriggerPrice: '',
                lDelegatePrice: '',
                amounts: '',
              )),
    ]);
  }
  final MSXKlineMarketType market;
  final WidgetTester tester;
  late final ProviderContainer container;
  final observer = LifecycleObserver();
  final controller = MSXSymbolChangeController();
  final key = GlobalKey<_PageState>();
  late final _PageState page;
  MSXFuturesSateNotifier get notifier =>
      container.read(futuresStateProvider(type: market).notifier);
  MSXFuturesState get state =>
      container.read(futuresStateProvider(type: market));
  String get symbol =>
      market == MSXKlineMarketType.rwaFutures ? 'aapl_usdt' : 'btc_usdt';

  Future<void> mount() async {
    addTearDown(container.dispose);
    addTearDown(observer.dispose);
    addTearDown(controller.dispose);
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final config = MSXFuturesSymbolModel.fromMap({
      'id': 104,
      'symbol': symbol,
      'baseCoin': symbol.split('_').first,
      'quoteCoin': 'usdt',
      'underlyingType': 'U_BASED',
      'contractType': 'PERPETUAL',
      'contractSize': '0.001',
      'minQty': '1',
      'minStepPrice': '0.01',
      'pricePrecision': 2,
      'quoteCoinPrecision': 2,
      'quoteCoinDisplayPrecision': 2,
      'initPositionType': 'ISOLATED',
      'initLeverage': 10,
      'supportPositionType': 'CROSSED,ISOLATED',
    });
    notifier
      ..updateSymbol(config)
      ..updateAllSymbolList([config], complete: true)
      ..updateUnitType(MSXUnitType.cont)
      ..updateOrderType(MSXFuturesOrderType.MARKET)
      ..updateMarkPrice(MSXFuturesPriceModel.fromMap({'s': symbol, 'p': '100'}))
      ..updateAllMarkPriceList([
        MSXFuturesPriceModel.fromMap({'s': symbol, 'p': '100'})
      ])
      ..updateTicker(MSXFuturesTickertModel.fromMap({'s': symbol, 'c': '120'}));
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            navigatorObservers: [observer],
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            builder: (_, child) => Consumer(builder: (_, ref, __) {
              kGlobalRef = ref;
              return child!;
            }),
            home: Scaffold(
                body: _Page(key: key, market: market, controller: controller)),
          )),
    ));
    await tester.pumpAndSettle();
    page = key.currentState!;
    page.select(config);
    await tester.pumpAndSettle();
  }

  void publish(String available, String wallet, String margin,
      {required String transport, required int revision}) {
    final balance = <String, dynamic>{
      'coin': 'usdt',
      'availableBalanceBase': available,
      'availableBalance': '999',
      'walletBalance': wallet,
      'isolatedMargin': margin,
      'crossedMargin': '0',
      'openOrderMarginFrozen': '0',
    };
    final position = <String, dynamic>{
      'symbol': symbol,
      'positionSide': 'LONG',
      'positionType': 'ISOLATED',
      'positionSize': '1000',
      'entryPrice': '100',
      'leverage': 10,
      'isolatedMargin': margin,
      'underlyingType': 'U_BASED',
      'welfareAccount': false,
      'updatedTime': revision,
      'closeOrderSize': '0',
      'availableCloseSize': '1000',
      'openOrderSize': '0',
    };
    if (transport == 'websocket') {
      page.didReceiveFuturesUserBalanceData(
          MSXFuturesBalance.fromJson(balance));
      page.didReceiveFuturesUserPositionData(
          MSXFuturesPosition.fromJson(position));
    } else {
      // HTTP 模型解析与生产状态提交；不替代请求并发/鉴权测试。
      notifier.updateBalanceM(MSXFuturesBalanceModel.fromMap(balance));
      notifier.updateAllPositionList(parseFuturesPositionSnapshot([position]));
    }
  }

  void expectValues(String available, String margin) {
    expect(
        MSXFuturesDataCenter.getRealAvailableBalanceValue(
            coinType: market, symbolM: state.symbolM),
        Decimal.parse(available));
    final displayed =
        '${Decimal.parse(available).formatString(digits: 2)} USDT';
    expect(
        find.descendant(
            of: find.byType(MSXJCFuturesTradeFormStackWidget),
            matching: find.text(displayed)),
        findsOneWidget);
    expect(state.balanceM.isolatedMargin, margin);
    expect(state.balanceModelList.single.isolatedMargin, margin);
    expect(state.allPositionList.single.isolatedMargin, margin);
    // 断言真实持仓展示组件的“保证金”字段，不用测试专属 Text 重算金额。
    final marginView = tester
        .widgetList<MSXJCTopTitleBottomValue>(find.descendant(
          of: find.byType(MSXJCPositionListCell),
          matching: find.byType(MSXJCTopTitleBottomValue),
        ))
        .singleWhere((view) => view.title.startsWith('保证金('));
    expect(marginView.value, Decimal.parse(margin).formatString(digits: 2));
    expect(
        find.descendant(
            of: find.byWidget(marginView),
            matching: find.text(marginView.value)),
        findsOneWidget);
  }
}

class _Page extends MSXJCHomeFuturesPageList {
  _Page(
      {super.key,
      required MSXKlineMarketType market,
      required MSXSymbolChangeController controller})
      : super(
            coinType: market,
            openFuturesDrawer: (_) {},
            symbolChangeController: controller);
  @override
  _PageState createState() => _PageState();
}

// 保留真实页面 WS 回调和实际资金展示；仅隔离网络、原生初始化及无关页面区域。
class _PageState extends MSX_JCHomeFuturesPageListState {
  final guard = MSXFuturesFollowUpSubmissionGuard();
  @override
  bool get isUserLoggedIn => MSXUserInfoManager().isLogin();
  @override
  void initializeTradingPage() {}
  @override
  void onLifecycleEvent(LifecycleEvent event) {}
  void select(MSXFuturesSymbolModel config) => applySymbolConfiguration(config);
  @override
  Widget build(BuildContext context) {
    final data = ref.watch(futuresStateProvider(type: widget.coinType));
    return MSXJCHomeFuturesPageState(
        coinType: widget.coinType,
        child: SingleChildScrollView(
          child: Column(children: [
            SizedBox(
                width: 300,
                child: MSXJCFuturesTradeFormStackWidget(
                  width: 300,
                  coinType: widget.coinType,
                  tpSlCallBack: (_) {},
                  activatePriceBack: (_) {},
                  addOrderCallback: (_) {},
                  isShowValidCoupons: false,
                  orderLayoutType: MSXJCOrderLayoutType.left,
                  onRealHeightChange: (_) {},
                )),
            for (final position in data.allPositionList)
              MSXJCPositionListCell(
                coinType: widget.coinType,
                positionModel: position,
                symbolChangeCallBack: (_) {},
                closeMarketAllBlock: (_) async {},
                backHandOrderBlock: (_) async {},
                submissionGuard: guard,
                closePositionCallback: (_) {},
                dealPosition: () {},
              ),
          ]),
        ));
  }
}
