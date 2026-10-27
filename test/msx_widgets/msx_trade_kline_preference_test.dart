import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_controller/msx_trade_kline_layout_state.dart';
import 'package:msx/msx_k_line/msx_controller/msx_trade_kline_preference.dart';

// 用无网络页面模拟 IndexedStack 保活的现货/合约，避免路由事件掩盖同步缺陷。
class CachedTradeTab extends StatefulWidget {
  const CachedTradeTab({super.key, required this.preference});
  final MSXTradeKlinePreference preference;
  @override
  State<CachedTradeTab> createState() => _CachedTradeTabState();
}

class _CachedTradeTabState extends State<CachedTradeTab> {
  final layout = MSXTradeKlineLayoutState();
  @override
  void initState() {
    super.initState();
    layout.applySavedPosition(widget.preference.value);
    widget.preference.addListener(changed);
  }

  void changed() =>
      setState(() => layout.applySavedPosition(widget.preference.value));
  @override
  void dispose() {
    widget.preference.removeListener(changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        if (layout.position != MSXJCMiniKlinePosition.none)
          const Text('mini-button'),
        const Text('full-chart-link'),
      ]);
}

void main() {
  testWidgets('现货设置不展示后，已保活合约 Tab 立即同步，反向切换也生效', (tester) async {
    int? saved = 0;
    final preference = MSXTradeKlinePreference(
        read: () => saved, write: (value) => saved = value);
    Widget host(int tab) => MaterialApp(
            home: IndexedStack(index: tab, children: [
          CachedTradeTab(preference: preference),
          CachedTradeTab(preference: preference),
        ]));
    await tester.pumpWidget(host(0));
    expect(find.text('mini-button'), findsOneWidget);
    preference.save(2);
    await tester.pump();
    expect(saved, 2);
    await tester.pumpWidget(host(1));
    expect(find.text('mini-button', skipOffstage: false), findsNothing);
    expect(find.text('full-chart-link'), findsOneWidget);
    preference.save(1);
    await tester.pump();
    await tester.pumpWidget(host(0));
    expect(find.text('mini-button'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(preference.hasListeners, isFalse);
    preference.save(2);
    await tester.pumpWidget(host(1));
    expect(find.text('mini-button'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    preference.dispose();
  });

  test('重新初始化时恢复持久化的不展示配置', () {
    int? saved = 2;
    final preference = MSXTradeKlinePreference(
        read: () => saved, write: (value) => saved = value);
    expect(preference.value, 2);
    preference.save(0);
    final reopened = MSXTradeKlinePreference(
        read: () => saved, write: (value) => saved = value);
    expect(reopened.value, 0);
    preference.dispose();
    reopened.dispose();
  });
}
