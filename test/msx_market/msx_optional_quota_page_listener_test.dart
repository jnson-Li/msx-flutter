import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_page/msx_optional_quota_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 自选气泡页的行情跳转监听：粘性事件会向新订阅者回放，
/// 页面销毁（如切换语言重建）后旧监听不能再操作已释放的 TabController。
void main() {
  Widget host(Widget child) {
    return MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        home: Scaffold(body: SizedBox(height: 400, width: 390, child: child)),
      ),
    );
  }

  MSXOptionalQuotaPage page({Key? key}) {
    return MSXOptionalQuotaPage(
      key: key,
      tabs: [
        MSXQuotaItemModel(name: '现货', id: 'rwaSpot'),
        MSXQuotaItemModel(name: '合约', id: 'rwaFutures'),
      ],
      pages: const [Text('spot-page'), Text('futures-page')],
    );
  }

  TabController tabController(WidgetTester tester) {
    return tester.widget<TabBar>(find.byType(TabBar)).controller!;
  }

  testWidgets('收到 quota 跳转事件后切到对应气泡', (tester) async {
    await tester.pumpWidget(host(page()));
    expect(tabController(tester).index, 0);

    eventBus.fire(
      MSXMarketTabSelectEvent(firstTab: 'quota', secondTab: 'rwaFutures'),
      sticky: true,
    );
    await tester.pumpAndSettle();

    expect(tabController(tester).index, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('页面销毁后再收到跳转事件，不会操作已释放的 TabController', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previousOnError);

    // 先挂载再卸载，模拟切换语言时用新 key 重建自选页。
    await tester.pumpWidget(host(page(key: const ValueKey('us-optional-0'))));
    await tester.pumpWidget(host(const SizedBox.shrink()));

    eventBus.fire(
      MSXMarketTabSelectEvent(firstTab: 'quota', secondTab: 'rwaSpot'),
      sticky: true,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(errors, isEmpty);
  });

  testWidgets('重建后的新页面不受旧页面监听影响，仍按事件切换', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previousOnError);

    await tester.pumpWidget(host(page(key: const ValueKey('us-optional-0'))));
    // 换 key：旧 State 销毁，新 State 创建。
    await tester.pumpWidget(host(page(key: const ValueKey('us-optional-1'))));

    eventBus.fire(
      MSXMarketTabSelectEvent(firstTab: 'quota', secondTab: 'rwaFutures'),
      sticky: true,
    );
    await tester.pumpAndSettle();

    expect(errors, isEmpty);
    expect(tabController(tester).index, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
