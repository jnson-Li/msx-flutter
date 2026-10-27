import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_head_market_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());
  testWidgets('实际行情栏切换布局隐藏迷你按钮，完整 K 线入口始终保留', (tester) async {
    final requests = <bool>[];
    Future<void> pump(MSXJCMiniKlinePosition position, bool expanded) async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
            body: MSXSpotHeadMarketWidget(
          bizType: MSXBizType.spot,
          index: 0,
          openSpotDrawer: (_) {},
          callback: () {},
          jcMiniKlinePosition: position,
          miniKlineExpand: expanded,
          onMiniKlineClick: requests.add,
        )),
      ));
      await tester.pumpAndSettle();
    }

    final mini = find.byKey(const ValueKey('trade-mini-kline-toggle'));
    final full = find.byKey(const ValueKey('trade-full-kline-link'));
    // 重用同一个头部 State，检查配置刷新后不残留按钮内部旧状态。
    await pump(MSXJCMiniKlinePosition.top, false);
    await tester.tap(mini);
    expect(requests, [true]);
    await pump(MSXJCMiniKlinePosition.top, true);
    await tester.tap(mini);
    expect(requests, [true, false]);
    // 底部布局的展开入口在底部标题栏，顶部行情栏只在 top 布局显示迷你按钮
    for (final position in [
      MSXJCMiniKlinePosition.bottom,
      MSXJCMiniKlinePosition.none
    ]) {
      await pump(position, false);
      expect(mini, findsNothing);
      expect(full, findsOneWidget);
    }
    await pump(MSXJCMiniKlinePosition.top, false);
    expect(mini, findsOneWidget);
    expect(full, findsOneWidget);
    await tester.tap(mini);
    expect(requests.last, isTrue);
    expect(tester.takeException(), isNull);
  });
}
