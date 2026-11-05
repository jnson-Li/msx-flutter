import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_rwa_futures_header_status.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

MSXRwaSpotSession session(String state) => MSXRwaSpotSession(
      symbolId: 103,
      state: state,
      serverTime: DateTime.utc(2026, 10, 30),
      receivedAtMillis: DateTime.now().millisecondsSinceEpoch,
      sessions: const [],
    );

void main() {
  setUp(() async => Lokalise.initMock());

  Future<void> pump(WidgetTester tester, MSXRwaSpotSession? data,
      {String changeRate = '+0.90%', bool loading = false}) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: MSXRwaFuturesHeaderStatus(
            loading: loading,
            session: data,
            changeRate: changeRate,
            changeColor: Colors.green,
          ),
        ),
      ),
    ));
    if (loading) {
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
  }

  // 先占位再一次性展示完整行，等待期间即使行情持续更新也不提前显示涨跌幅。
  testWidgets('状态返回前仅显示等高骨架，返回后同时显示状态和涨跌幅', (tester) async {
    await pump(tester, null, loading: true);
    final skeleton = find.byKey(MSXRwaFuturesHeaderStatus.skeletonKey);
    expect(skeleton, findsOneWidget);
    expect(find.text('+0.90%'), findsNothing);
    expect(find.byType(MSXMarketSessionTag), findsNothing);
    final height = tester.getSize(skeleton).height;
    await pump(tester, null, loading: true, changeRate: '+1.20%');
    expect(find.text('+1.20%'), findsNothing);
    await pump(tester, session('CLOSED'), changeRate: '+1.20%');
    expect(skeleton, findsNothing);
    expect(find.text('休市'), findsOneWidget);
    expect(find.text('+1.20%'), findsOneWidget);
    expect(
        tester.getSize(find.byKey(MSXMarketSessionTag.rootKey)).height, height);
  });

  testWidgets('请求结束但状态为空时撤掉骨架显示涨跌幅', (tester) async {
    await pump(tester, null, loading: true);
    await pump(tester, null);
    expect(find.byKey(MSXRwaFuturesHeaderStatus.skeletonKey), findsNothing);
    expect(find.byType(MSXMarketSessionTag), findsNothing);
    expect(find.text('+0.90%'), findsOneWidget);
  });

  // 通过真实解析模拟空接口响应，验证 K 线同样的“首次隐藏、刷新保留”规则。
  testWidgets('已有休市状态后接口返回空，保留状态、图标和休市限制', (tester) async {
    final previous = session('CLOSED');
    await pump(tester, previous);
    final incoming = MSXRwaSpotSession.parse({
      'symbolId': 103,
      'state': '',
    }, receivedAtMillis: DateTime.now().millisecondsSinceEpoch);
    final retained = rwaFuturesHeaderSessionAfterRefresh(
      previous: previous,
      incoming: incoming,
    );
    await pump(tester, retained);
    expect(find.text('休市'), findsOneWidget);
    expect(find.byKey(MSXMarketSessionTag.iconKey), findsOneWidget);
    expect(find.text('+0.90%'), findsOneWidget);
    expect(isRwaFuturesSessionClosed(retained, previous.now()), isTrue);
  });

  testWidgets('首次空响应隐藏标签，后续有效状态可替换旧状态', (tester) async {
    await pump(
        tester,
        rwaFuturesHeaderSessionAfterRefresh(
          previous: null,
          incoming: null,
        ));
    expect(find.byType(MSXMarketSessionTag), findsNothing);
    expect(find.text('+0.90%'), findsOneWidget);
    final updated = rwaFuturesHeaderSessionAfterRefresh(
      previous: session('CLOSED'),
      incoming: session('REGULAR'),
    );
    await pump(tester, updated);
    expect(find.text('休市'), findsNothing);
    expect(find.text('盘中'), findsOneWidget);
    expect(isRwaFuturesSessionClosed(updated, updated!.now()), isFalse);
  });

  // 顶部行情时段与下单权限独立：禁止市价不应把盘中标签改成休市。
  testWidgets(
    'REGULAR label remains visible while market permission is denied',
    (tester) async {
      final denied = session('REGULAR');
      await pump(tester, denied);
      expect(find.text('盘中'), findsOneWidget);
      expect(find.text('休市'), findsNothing);
      expect(isRwaFuturesSessionClosed(denied, denied.now()), isFalse);
      expect(isRwaFuturesMarketOrderBlocked(denied, denied.now()), isTrue);
    },
  );

  testWidgets('切换币对时隐藏旧内容，加载完成后展示新时段', (tester) async {
    await pump(tester, session('CLOSED'));
    await pump(tester, null, loading: true);
    expect(find.text('休市'), findsNothing);
    expect(find.text('+0.90%'), findsNothing);
    expect(find.byKey(MSXRwaFuturesHeaderStatus.skeletonKey), findsOneWidget);
    await pump(tester, session('PRE_MARKET'));
    expect(find.text('盘前'), findsOneWidget);
    expect(find.text('+0.90%'), findsOneWidget);
  });

  // 覆盖每种接口状态的可见文案和真实 SVG，停牌遵循 K 线的无图标规则。
  const cases = {
    'PRE_MARKET': MapEntry(MSXMarketSession.preMarket, '盘前'),
    'REGULAR': MapEntry(MSXMarketSession.regular, '盘中'),
    'POST_MARKET': MapEntry(MSXMarketSession.afterHours, '盘后'),
    'CLOSED': MapEntry(MSXMarketSession.closed, '休市'),
    'HALTED': MapEntry(MSXMarketSession.nonTrading, '非交易时段'),
    'UNKNOWN': MapEntry(MSXMarketSession.nonTrading, '非交易时段'),
    'UNRECOGNIZED': MapEntry(MSXMarketSession.closed, '休市'),
  };
  for (final entry in cases.entries) {
    testWidgets('${entry.key} 显示 K 线同款状态和图标', (tester) async {
      await pump(tester, session(entry.key));
      expect(find.text(entry.value.value), findsOneWidget);
      expect(find.text('+0.90%'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('+0.90%')).dx,
        greaterThan(tester
            .getTopRight(
              find.byKey(MSXMarketSessionTag.rootKey),
            )
            .dx),
      );
      expect(
          tester.widget<Text>(find.text('+0.90%')).style?.color, Colors.green);
      final icon = find.byKey(MSXMarketSessionTag.iconKey);
      final asset = MSXMarketSessionTag.iconAssetOf(entry.value.key);
      if (asset == null) {
        expect(icon, findsNothing);
      } else {
        final svg = tester.widget<SvgPicture>(icon);
        expect((svg.bytesLoader as SvgAssetLoader).assetName, asset);
        expect(
            svg.colorFilter,
            ColorFilter.mode(
              MSXMarketSessionTag.iconColorOf(
                entry.value.key,
                MSXAppThemeData.light().colors,
              )!,
              BlendMode.srcIn,
            ));
      }
    });
  }

  for (final state in [null, '', '   ']) {
    testWidgets('状态 $state 为空时仅显示涨跌幅', (tester) async {
      await pump(tester, state == null ? null : session(state));
      expect(find.byType(MSXMarketSessionTag), findsNothing);
      expect(find.text('+0.90%'), findsOneWidget);
      expect(
          tester.widget<Text>(find.text('+0.90%')).style?.color, Colors.green);
    });
  }

  testWidgets('开市状态互切及变空时更新标签', (tester) async {
    await pump(tester, session('PRE_MARKET'));
    expect(find.text('盘前'), findsOneWidget);
    await pump(tester, session('REGULAR'));
    expect(find.text('盘前'), findsNothing);
    expect(find.text('盘中'), findsOneWidget);
    await pump(tester, null);
    expect(find.byType(MSXMarketSessionTag), findsNothing);
    expect(find.text('+0.90%'), findsOneWidget);
  });

  testWidgets('休市状态存在但涨跌幅为空时仅显示状态', (tester) async {
    await pump(tester, session('CLOSED'), changeRate: '');
    expect(find.text('休市'), findsOneWidget);
    final row = tester.widget<Row>(find
        .descendant(
          of: find.byType(MSXRwaFuturesHeaderStatus),
          matching: find.byType(Row),
        )
        .first);
    expect(row.children, hasLength(1));
  });

  testWidgets('点击时段标签仍可打开交易时间弹窗', (tester) async {
    await pump(tester, session('PRE_MARKET'));
    await tester.tap(find.byKey(MSXMarketSessionTag.rootKey));
    await tester.pumpAndSettle();
    expect(find.text('美股交易时间段'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
