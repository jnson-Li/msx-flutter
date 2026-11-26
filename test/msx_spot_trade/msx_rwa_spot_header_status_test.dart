import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_head_market_widget.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';
import 'package:msx/msx_widgets/msx_rwa_trade_header_status.dart';

MSXRwaSpotSession _session(String state,
        {List<MSXRwaSpotSessionWindow> windows = const []}) =>
    MSXRwaSpotSession(
      symbolId: 1,
      state: state,
      serverTime: DateTime.utc(2026, 10, 31),
      receivedAtMillis: DateTime.now().millisecondsSinceEpoch,
      sessions: windows,
    );

// 使用真实现货顶部组件，隔离 ETF 配置网络请求；不连接交易接口或原生登录插件。
Future<void> _pumpHead(WidgetTester tester,
    {MSXRwaSpotSession? session,
    MSXRwaSpotSession? Function()? sessionOf,
    bool loading = false,
    String? changeRate = '-0.0202',
    MSXSpotProduct product = MSXSpotProduct.rwa}) async {
  await tester.pumpWidget(MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(
      body: MSXSpotHeadMarketWidget(
        product: product,
        bizType: MSXBizType.spot,
        index: 0,
        rwaSession: session,
        rwaSessionOf: sessionOf,
        rwaSessionLoading: loading,
        spotTicker24h: MSXTickerModel(changeRate: changeRate),
        jcMiniKlinePosition: MSXJCMiniKlinePosition.none,
        openSpotDrawer: (_) {},
        callback: () {},
        onMiniKlineClick: (_) {},
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  late bool previousNetworkBlocked;
  setUp(() {
    Lokalise.initMock();
    previousNetworkBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
  });
  tearDown(() => MSXEnvironmentSwitchGate.blocked = previousNetworkBlocked);

  // 五种状态均保留右侧原涨跌幅，直接核对 K 线同款 SVG 与左右顺序。
  for (final entry in {
    'PRE_MARKET': const MapEntry(MSXMarketSession.preMarket, '盘前'),
    'REGULAR': const MapEntry(MSXMarketSession.regular, '盘中'),
    'POST_MARKET': const MapEntry(MSXMarketSession.afterHours, '盘后'),
    'CLOSED': const MapEntry(MSXMarketSession.closed, '休市'),
    'HALTED': const MapEntry(MSXMarketSession.halted, '停牌'),
  }.entries) {
    testWidgets('${entry.key} 显示状态标签并保留涨跌幅', (tester) async {
      await _pumpHead(tester, session: _session(entry.key));
      expect(find.text(entry.value.value), findsOneWidget);
      expect(find.text('-2.02%'), findsOneWidget);
      expect(tester.getTopRight(find.byKey(MSXMarketSessionTag.rootKey)).dx,
          lessThan(tester.getTopLeft(find.text('-2.02%')).dx));
      final asset = MSXMarketSessionTag.iconAssetOf(entry.value.key);
      final icon = find.byKey(MSXMarketSessionTag.iconKey);
      if (asset == null) {
        expect(icon, findsNothing);
      } else {
        final svg = tester.widget<SvgPicture>(icon);
        expect((svg.bytesLoader as SvgAssetLoader).assetName, asset);
      }
      expect(find.text('休市中'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('状态请求前等高占位，首次失败只展示涨跌幅，切币对清理旧标签', (tester) async {
    await _pumpHead(tester, loading: true);
    expect(find.byKey(MSXRwaTradeHeaderStatus.skeletonKey), findsOneWidget);
    expect(find.text('-2.02%'), findsNothing);
    await _pumpHead(tester);
    expect(find.byType(MSXMarketSessionTag), findsNothing);
    expect(find.text('-2.02%'), findsOneWidget);
    await _pumpHead(tester, session: _session('CLOSED'));
    await _pumpHead(tester, loading: true);
    expect(find.text('休市'), findsNothing);
    expect(find.byKey(MSXRwaTradeHeaderStatus.skeletonKey), findsOneWidget);
    await _pumpHead(tester, session: _session('PRE_MARKET'));
    expect(find.text('盘前'), findsOneWidget);
  });

  testWidgets('标签可打开 K 线共用的交易时段弹框', (tester) async {
    await _pumpHead(tester, session: _session('REGULAR'));
    await tester.tap(find.byKey(MSXMarketSessionTag.rootKey));
    await tester.pumpAndSettle();
    expect(find.text('美股交易时间段'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('最新时段回调反映停牌，不使用打开标签时的旧快照', (tester) async {
    final windows = [
      MSXRwaSpotSessionWindow(
        session: MSXMarketSession.regular,
        startAt: DateTime.utc(2026, 10, 31),
        endAt: DateTime.utc(2026, 11, 1),
        tradable: true,
      ),
    ];
    var latest = _session('REGULAR', windows: windows);
    await _pumpHead(tester, session: latest, sessionOf: () => latest);
    latest = _session('HALTED', windows: windows);
    final tag =
        tester.widget<MSXMarketSessionTag>(find.byType(MSXMarketSessionTag));
    expect(tag.statusOverrideOf?.call(), MSXMarketSession.halted);
    expect(tag.currentIndexOf?.call(), isNull);
    await tester.tap(find.byKey(MSXMarketSessionTag.rootKey));
    await tester.pumpAndSettle();
    expect(find.text('停牌中'), findsOneWidget);
    expect(find.byKey(MSXMarketSessionPanel.countdownKey), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('非交易时段弹窗运行状态显示非交易时段', (tester) async {
    final now = DateTime.utc(2026, 10, 31);
    await _pumpHead(
      tester,
      session: _session('UNKNOWN', windows: [
        MSXRwaSpotSessionWindow(
          session: MSXMarketSession.regular,
          startAt: now,
          endAt: now.add(const Duration(hours: 6)),
          tradable: true,
        ),
      ]),
    );
    expect(find.text('非交易时段'), findsOneWidget);
    expect(find.text('停牌'), findsNothing);
    await tester.tap(find.byKey(MSXMarketSessionTag.rootKey));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXMarketSessionPanel.statusKey), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(MSXMarketSessionPanel.statusKey)).data,
      '非交易时段',
    );
    expect(find.text('停牌中'), findsNothing);
    expect(find.byKey(MSXMarketSessionPanel.countdownKey), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('本地时钟越过排期时仍以接口 CLOSED 为准，不提前显示开市', (tester) async {
    final now = DateTime.utc(2026, 10, 31);
    final data = MSXRwaSpotSession(
      symbolId: 1,
      state: 'CLOSED',
      serverTime: now,
      receivedAtMillis: DateTime.now().millisecondsSinceEpoch - 3000,
      sessions: [
        MSXRwaSpotSessionWindow(
            session: MSXMarketSession.closed,
            startAt: now,
            endAt: now.add(const Duration(seconds: 1)),
            tradable: false),
        MSXRwaSpotSessionWindow(
            session: MSXMarketSession.regular,
            startAt: now.add(const Duration(seconds: 1)),
            endAt: now.add(const Duration(hours: 1)),
            tradable: true),
      ],
    );
    expect(resolveRwaSpotSession(data, data.now()), MSXMarketSession.regular);
    await _pumpHead(tester, session: data);
    expect(find.text('休市'), findsOneWidget);
    expect(find.text('盘中'), findsNothing);
    expect(find.text('-2.02%'), findsOneWidget);
  });

  testWidgets('行情缺失保留占位，普通现货不展示 RWA 状态', (tester) async {
    await _pumpHead(tester, session: _session('REGULAR'), changeRate: null);
    expect(find.text('盘中'), findsOneWidget);
    expect(find.text('--'), findsNWidgets(2));
    await _pumpHead(tester,
        session: _session('HALTED'), product: MSXSpotProduct.spot);
    expect(find.byType(MSXMarketSessionTag), findsNothing);
    expect(find.text('-2.02%'), findsOneWidget);
  });
}
