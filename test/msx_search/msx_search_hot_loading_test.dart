import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_default_view.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:skeletonizer/skeletonizer.dart';

void main() {
  setUp(Lokalise.initMock);
  final skeleton = find.byWidgetPredicate((widget) => widget is Skeletonizer);
  final hotRows = find.byType(MSXSearchHotItem);

  testWidgets('搜索首屏立即显示骨架，请求成功后展示热门行情', (tester) async {
    final page = _TestSearchPage();
    await _openSearch(tester, page);
    expect(skeleton, findsOneWidget);
    expect(hotRows, findsNothing);
    expect(find.byType(TextField), findsOneWidget);

    _finishSupersededRequests(page);
    page.requests.last.complete([_hotItem()]);
    await tester.pump();
    expect(skeleton, findsNothing);
    expect(hotRows, findsOneWidget);
  });

  for (final fails in [false, true]) {
    testWidgets(fails ? '热门请求失败后关闭骨架' : '热门返回空列表后关闭骨架', (tester) async {
      final page = _TestSearchPage();
      await _openSearch(tester, page);
      expect(skeleton, findsOneWidget);

      _finishSupersededRequests(page);
      final request = page.requests.last;
      if (fails) {
        request.completeError(StateError('mock hot search failure'));
      } else {
        request.complete([]);
      }
      await tester.pump();
      expect(skeleton, findsNothing);
      expect(hotRows, findsNothing);
    });
  }

  testWidgets('旧请求结束时，继续显示最新请求的骨架', (tester) async {
    final page = _TestSearchPage();
    await _openSearch(tester, page);
    // 首次挂载时，路由 active 回调和首帧初始化都可能发起请求。
    expect(page.requests, hasLength(2));

    page.requests.first.complete([_hotItem()]);
    await tester.pump();
    expect(skeleton, findsOneWidget);
    expect(hotRows, findsNothing);

    page.requests.last.complete([]);
    await tester.pump();
    expect(skeleton, findsNothing);
    expect(hotRows, findsNothing);
  });

  testWidgets('已有热门行情时，刷新失败仍保留原列表', (tester) async {
    final page = _TestSearchPage();
    await _openSearch(tester, page);
    _finishSupersededRequests(page);
    page.requests.last.complete([_hotItem()]);
    await tester.pump();

    final state = tester.state<MSXSearchPageState>(find.byWidget(page));
    state.onLifecycleEvent(LifecycleEvent.active);
    await tester.pump();
    expect(skeleton, findsNothing);
    expect(hotRows, findsOneWidget);

    page.requests.last.completeError(StateError('mock hot search failure'));
    await tester.pump();
    expect(skeleton, findsNothing);
    expect(hotRows, findsOneWidget);
  });
}

void _finishSupersededRequests(_TestSearchPage page) {
  for (final request in page.requests.take(page.requests.length - 1)) {
    request.complete([]);
  }
}

Future<void> _openSearch(WidgetTester tester, _TestSearchPage page) async {
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        navigatorObservers: [LifecycleObserver()],
        home: page,
      ),
    ),
  );
  await tester.pump();
}

MSXSearchItemUiData _hotItem() => MSXSearchItemUiData(
      MSXKlineMarketType.stock,
      'aapl_usdt',
      'AAPL/USDT',
      '200.00',
      null,
      '',
      false,
      true,
      false,
      0,
      'Apple',
      null,
      null,
      null,
    );

class _TestSearchPage extends MSXSearchPage {
  _TestSearchPage();

  final requests = <Completer<List<MSXSearchItemUiData>>>[];

  @override
  MSXSearchPageState createState() => _TestSearchPageState();
}

class _TestSearchPageState extends MSXSearchPageState {
  @override
  Future<List<MSXSearchItemUiData>> loadHotSearchItems() {
    final request = Completer<List<MSXSearchItemUiData>>();
    (widget as _TestSearchPage).requests.add(request);
    return request.future;
  }

  @override
  void loadOtherInitialData() {}

  @override
  void stopWsFollow() {}

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    // 保留真实页面的首帧与 active 刷新时序，隔离行情 WebSocket。
    if (event != LifecycleEvent.visible) {
      super.onLifecycleEvent(event);
    }
  }
}
