import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_page/msx_optional_quota_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 自选气泡页的渲染与切换：气泡文案、点击切换、多语言名称、样式参数，
/// 以及切到「链上」气泡时发出加载事件。事件监听的生命周期见 listener 测试。
void main() {
  Widget host(Widget child) {
    return MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        home: Scaffold(body: SizedBox(height: 400, width: 390, child: child)),
      ),
    );
  }

  Widget page({
    List<MSXQuotaItemModel>? tabs,
    List<Widget>? pages,
    double bubbleTop = 8,
    double bubbleBottom = 0,
    bool mediumCompact = false,
  }) {
    return MSXOptionalQuotaPage(
      tabs: tabs ??
          [
            MSXQuotaItemModel(name: '现货', id: 'rwaSpot'),
            MSXQuotaItemModel(name: '合约', id: 'rwaFutures'),
          ],
      pages: pages ?? const [Text('spot-page'), Text('futures-page')],
      bubbleTop: bubbleTop,
      bubbleBottom: bubbleBottom,
      mediumCompact: mediumCompact,
    );
  }

  TabBar tabBar(WidgetTester tester) =>
      tester.widget<TabBar>(find.byType(TabBar));

  TabController controllerOf(WidgetTester tester) => tabBar(tester).controller!;

  group('气泡渲染', () {
    testWidgets('每个气泡显示名称，默认选中第一个并展示对应页面', (tester) async {
      await tester.pumpWidget(host(page()));

      expect(find.text('现货'), findsOneWidget);
      expect(find.text('合约'), findsOneWidget);
      expect(controllerOf(tester).index, 0);
      expect(find.text('spot-page'), findsOneWidget);
    });

    testWidgets('名称为空的气泡不崩溃，显示空文案', (tester) async {
      await tester.pumpWidget(host(page(
        tabs: [
          MSXQuotaItemModel(id: 'a'),
          MSXQuotaItemModel(name: '合约', id: 'b')
        ],
      )));

      expect(tester.takeException(), isNull);
      expect(find.text('合约'), findsOneWidget);
      expect(controllerOf(tester).length, 2);
    });

    testWidgets('多语言名称构造器优先于固定名称', (tester) async {
      await tester.pumpWidget(host(page(
        tabs: [
          MSXQuotaItemModel(
            name: '固定名称',
            id: 'a',
            i18nNameBuilder: (_) => '多语言名称',
          ),
          MSXQuotaItemModel(name: '合约', id: 'b'),
        ],
      )));

      expect(find.text('多语言名称'), findsOneWidget);
      expect(find.text('固定名称'), findsNothing);
    });

    testWidgets('多语言名称构造器返回空时回退到固定名称', (tester) async {
      await tester.pumpWidget(host(page(
        tabs: [
          MSXQuotaItemModel(
              name: '固定名称', id: 'a', i18nNameBuilder: (_) => null),
          MSXQuotaItemModel(name: '合约', id: 'b'),
        ],
      )));

      expect(find.text('固定名称'), findsOneWidget);
    });
  });

  group('点击切换', () {
    testWidgets('点第二个气泡后切到对应页面', (tester) async {
      await tester.pumpWidget(host(page()));

      await tester.tap(find.text('合约'));
      await tester.pumpAndSettle();

      expect(controllerOf(tester).index, 1);
      expect(find.text('futures-page'), findsOneWidget);
    });

    testWidgets('切回第一个气泡，页面随之切回', (tester) async {
      await tester.pumpWidget(host(page()));
      await tester.tap(find.text('合约'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('现货'));
      await tester.pumpAndSettle();

      expect(controllerOf(tester).index, 0);
      expect(find.text('spot-page'), findsOneWidget);
    });
  });

  group('样式参数', () {
    testWidgets('美股自选：字重 500、气泡间距 8', (tester) async {
      await tester.pumpWidget(host(page(mediumCompact: true)));

      final bar = tabBar(tester);
      expect(bar.labelStyle?.fontWeight, FontWeight.w500);
      expect(bar.unselectedLabelStyle?.fontWeight, FontWeight.w500);
      expect(bar.labelPadding, const EdgeInsets.only(right: 8));
    });

    testWidgets('加密货币自选：字重 400、气泡间距 12', (tester) async {
      await tester.pumpWidget(host(page()));

      final bar = tabBar(tester);
      expect(bar.labelStyle?.fontWeight, FontWeight.w400);
      expect(bar.unselectedLabelStyle?.fontWeight, FontWeight.w400);
      expect(bar.labelPadding, const EdgeInsets.only(right: 12));
    });

    testWidgets('气泡离分割线的距离和离表头的距离按参数生效', (tester) async {
      await tester.pumpWidget(host(page(bubbleTop: 8, bubbleBottom: 8)));
      final withGap = tester.getTopLeft(find.byType(TabBar)).dy;

      await tester.pumpWidget(host(page(bubbleTop: 0, bubbleBottom: 0)));
      final noGap = tester.getTopLeft(find.byType(TabBar)).dy;

      // 上边距相差 8，TabBar 的纵向位置随之相差 8。
      expect(withGap - noGap, 8);
    });
  });

  group('链上气泡的加载事件', () {
    List<MSXOnChainFavLoadEvent> collect() {
      final events = <MSXOnChainFavLoadEvent>[];
      final sub = eventBus.on<MSXOnChainFavLoadEvent>().listen(events.add);
      addTearDown(sub.cancel);
      return events;
    }

    Widget onChainPage() => page(
          tabs: [
            MSXQuotaItemModel(name: '现货', id: 'spot'),
            MSXQuotaItemModel(name: '链上', id: 'onChain'),
          ],
        );

    testWidgets('切到链上气泡时发出加载事件', (tester) async {
      final events = collect();
      await tester.pumpWidget(host(onChainPage()));

      await tester.tap(find.text('链上'));
      await tester.pumpAndSettle();
      await tester.pump();

      expect(events, hasLength(1));
    });

    testWidgets('切到非链上气泡不发事件', (tester) async {
      final events = collect();
      await tester.pumpWidget(host(page()));

      await tester.tap(find.text('合约'));
      await tester.pumpAndSettle();
      await tester.pump();

      expect(events, isEmpty);
    });

    testWidgets('从链上切回现货不再发事件', (tester) async {
      final events = collect();
      await tester.pumpWidget(host(onChainPage()));
      await tester.tap(find.text('链上'));
      await tester.pumpAndSettle();
      await tester.pump();
      events.clear();

      await tester.tap(find.text('现货'));
      await tester.pumpAndSettle();
      await tester.pump();

      expect(events, isEmpty);
    });
  });

  group('行情跳转事件的取值', () {
    testWidgets('不是 quota 的跳转事件被忽略', (tester) async {
      await tester.pumpWidget(host(page()));

      eventBus.fire(
        MSXMarketTabSelectEvent(firstTab: 'spot', secondTab: 'rwaFutures'),
        sticky: true,
      );
      await tester.pumpAndSettle();

      expect(controllerOf(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('quota 事件指向不存在的气泡时保持当前气泡', (tester) async {
      await tester.pumpWidget(host(page()));
      await tester.tap(find.text('合约'));
      await tester.pumpAndSettle();

      eventBus.fire(
        MSXMarketTabSelectEvent(firstTab: 'quota', secondTab: 'nonexistent'),
        sticky: true,
      );
      await tester.pumpAndSettle();

      expect(controllerOf(tester).index, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('quota 事件没有二级参数时保持当前气泡', (tester) async {
      await tester.pumpWidget(host(page()));

      eventBus.fire(MSXMarketTabSelectEvent(firstTab: 'quota'), sticky: true);
      await tester.pumpAndSettle();

      expect(controllerOf(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
