import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_bill_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_bill.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_halt_status.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

const _halted = MSXCorporateActionHaltStatus(halted: true);

/// 币种的交易对列表直接返回，不请求余额、账单和行情。
class _FakeBillController extends MSXWalletSpotBillController {
  _FakeBillController(this.markets);

  final List<MSXSpotTicker24h> markets;

  @override
  void init() {}

  @override
  Future<void> getCurrencyMarket(String currency) async {
    tickers.value = markets;
  }

  @override
  Future<void> fetchUserBalance() async {}

  @override
  Future<void> getSpotBill() async {}
}

/// 假的公司行动仓库：不访问网络，记录请求参数。
class _FakeHaltRepository extends MSXCorporateActionRepository {
  _FakeHaltRepository(this.statuses);

  final Map<String, MSXCorporateActionHaltStatus> statuses;
  final calls = <String>[];

  @override
  Future<Map<String, MSXCorporateActionHaltStatus>> getHaltStatus(
    String symbol,
  ) async {
    calls.add(symbol);
    return {if (statuses.containsKey(symbol)) symbol: statuses[symbol]!};
  }
}

MSXSpotMarketConfig _config(String symbol, {String? companyZh}) {
  final config = MSXSpotMarketConfig(symbol: symbol);
  config.companyNameZh = companyZh;
  return config;
}

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;

  setUp(() async {
    await Lokalise.initMock();
  });

  const bannerKey = ValueKey('wallet_spot_bill_halt_banner');

  Future<_FakeHaltRepository> mount(
    WidgetTester tester, {
    required Map<String, MSXCorporateActionHaltStatus> statuses,
    required MSXSpotMarketConfig? Function(String) resolver,
    String currency = 'aapl',
    String symbol = 'aapl_usdt',
  }) async {
    // 页面既有的 PageViewLifecycleWrapper 在没有 PageView 子树时会上报
    // 「Child widget is not a PageView」，与本次公司行动横幅无关，测试里只忽略这一条。
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('not a PageView')) return;
      original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
    final halt = _FakeHaltRepository(statuses);
    final controller =
        _FakeBillController([MSXSpotTicker24h(symbol: symbol, close: '1')]);
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorObservers: [defaultLifecycleObserver],
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXWalletSpotBill(
            currency: currency,
            controller: controller,
            corporateActionRepository: halt,
            marketConfigResolver: resolver,
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    return halt;
  }

  /// 卸载并推进时间，让跑马灯计时器全部结束
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('RWA 标的停牌：请求当前币种第一个交易对，展示公司行动停牌横幅', (tester) async {
    final halt = await mount(
      tester,
      statuses: {'aapl_usdt': _halted},
      resolver: (s) => _config(s, companyZh: '苹果'),
    );
    expect(halt.calls, ['aapl_usdt']);
    expect(find.byKey(bannerKey), findsOneWidget);
    expect(find.text('公司行动停牌中'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('RWA 标的无公司行动：请求一次但不展示横幅', (tester) async {
    final halt = await mount(
      tester,
      statuses: {},
      resolver: (s) => _config(s, companyZh: '苹果'),
    );
    expect(halt.calls, ['aapl_usdt']);
    expect(find.byKey(bannerKey), findsNothing);
    await finish(tester);
  });

  testWidgets('普通币种（交易对没有公司名）：不请求公司行动接口，不展示横幅', (tester) async {
    final halt = await mount(
      tester,
      statuses: {'btc_usdt': _halted},
      resolver: (s) => _config(s),
      currency: 'btc',
      symbol: 'btc_usdt',
    );
    expect(halt.calls, isEmpty);
    expect(find.byKey(bannerKey), findsNothing);
    await finish(tester);
  });
}
