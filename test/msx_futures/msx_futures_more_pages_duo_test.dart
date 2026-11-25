import 'dart:ffi' show Pointer, Uint8, Void;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_funding_rate_list.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_infors_page.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_funding_rate_cell.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

void main() {
  setUpAll(() async {
    final storage = MMKVPluginPlatform.instance;
    MMKVPluginPlatform.instance = _EmptyPreferences();
    addTearDown(() => MMKVPluginPlatform.instance = storage);
    await MSXMMKVUtil.initialize(rootDir: 'futures-more-pages-duo-test');
    await Lokalise.initMock();
  });

  setUp(() {
    final request = MSXRequest();
    final previousHost = request.host;
    request.host = 'fixture.invalid';
    final unexpected = <String>[];
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      final path = options.uri.path;
      Object? result;
      if (path.endsWith('/public/symbol/list')) {
        result = [
          {
            'symbol': 'btc_usdt',
            'baseCoin': 'btc',
            'quoteCoin': 'usdt',
            'contractType': 'PERPETUAL',
            'underlyingType': 'U_BASED',
            'multiplierUp': '0.05',
            'multiplierDown': '0.05',
            'marketTakeBound': '0.05',
            'liquidationFee': '0.01',
          }
        ];
      } else if (path.endsWith('/funding-rate-record')) {
        result = {
          'hasNext': false,
          'items': [
            for (var i = 0; i < 24; i++)
              {
                'id': '$i',
                'symbol': i == 1 ? 'retired_usdt' : 'btc_usdt',
                'fundingRate': i == 2 ? null : (i == 3 ? 'invalid' : '-0.0100'),
                'createdTime': 1795584000000 - i * 28800000,
                'collectionInternal': 28800,
              },
          ],
        };
      } else if (path.contains('/user/setting/')) {
        result = false;
      } else if (path.endsWith('/leverage-mode')) {
        result = {'leverageMode': 2};
      } else if (path.endsWith('/risk-balance')) {
        result = {
          'hasNext': false,
          'items': [
            {'coin': 'usdt', 'amount': '10', 'createdTime': 1795584000000},
          ],
        };
      } else if (path.endsWith('/q/kline')) {
        result = [];
      } else if (path.endsWith('/q/funding-rate')) {
        result = {'symbol': 'btc_usdt', 'fundingRate': '0.01'};
      } else if (path.endsWith('/leverage/bracket/detail')) {
        result = {'symbol': 'btc_usdt', 'leverageBrackets': []};
      } else {
        unexpected.add(path);
      }
      handler.resolve(Response<Object>(
        requestOptions: options,
        statusCode: 200,
        data: {'code': 0, 'data': result},
      ));
    });
    request.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      request.dioForTesting.interceptors.remove(interceptor);
      request.host = previousHost;
      expect(unexpected, isEmpty);
    });
  });

  void setWindow(WidgetTester tester, Size size, FakeViewPadding padding) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
  }

  Future<void> mount(WidgetTester tester, {required bool information}) async {
    final router = GoRouter(
      initialLocation: information
          ? MSXJCFuturesRouters.inforsPage(
              coinType: MSXKlineMarketType.uType, symbol: 'btc_usdt')
          : '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) =>
              const MSXFuturesSettingsPage(coinType: MSXKlineMarketType.uType),
        ),
        ...MSXJCFuturesRouters.routerList,
      ],
    );
    addTearDown(router.dispose);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: Consumer(builder: (context, ref, _) {
          kGlobalRef = ref;
          return MaterialApp.router(
            builder: EasyLoading.init(),
            routerConfig: router,
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
          );
        }),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('合约信息使用实际可用高度，切换窗口后列表与选中页仍可用', (tester) async {
    setWindow(tester, const Size(951, 669),
        const FakeViewPadding(top: 24, right: 64, bottom: 24));
    await mount(tester, information: true);
    final page = find.byType(MSXJCFuturesInforsPage);
    final tabView = find.byType(TabBarView);
    final infoState = tester.state(page);
    final table = tester.getRect(tabView);
    expect(table.width, 720);
    expect(table.center.dx, (951 - 64) / 2);
    expect(table.bottom, 669 - 24);
    final rateScroll = find.descendant(
      of: find.byType(MSXJCFuturesFundingRateList),
      matching: find.byType(SmartRefresher),
    );
    final firstRow = find.byWidgetPredicate((widget) =>
        widget is MSXJCFuturesFundingRateCell && widget.model.id == '0');
    Finder rateRowText(String id, String text) => find.descendant(
          of: find.byWidgetPredicate((widget) =>
              widget is MSXJCFuturesFundingRateCell && widget.model.id == id),
          matching: find.text(text),
        );
    final lastRow = find.byWidgetPredicate((widget) =>
        widget is MSXJCFuturesFundingRateCell && widget.model.id == '23');
    expect(firstRow, findsOneWidget);
    expect(rateRowText('0', '-1.0000%'), findsOneWidget);
    expect(rateRowText('0', '8小时'), findsOneWidget);
    expect(rateRowText('1', 'retired_usdt'), findsOneWidget);
    expect(rateRowText('1', '-1.0000%'), findsOneWidget);
    expect(rateRowText('2', '--'), findsOneWidget);
    expect(rateRowText('3', '--'), findsOneWidget);
    final tabLabel =
        find.descendant(of: find.byType(TabBar), matching: find.text('资金费率'));
    final timeHeading =
        find.descendant(of: rateScroll, matching: find.text('时间'));
    final firstLine =
        find.descendant(of: firstRow, matching: find.byType(Text));
    expect(firstLine, findsNWidgets(4));
    expect(tester.getTopLeft(tabLabel).dx, tester.getTopLeft(timeHeading).dx);
    expect(tester.getTopLeft(find.text('U本位合约')).dx,
        tester.getTopLeft(timeHeading).dx);
    final tableHeaders = find.descendant(
      of: find.byWidgetPredicate((widget) =>
          widget is MSXFuturesFundingRateTableRow && widget.isHeader),
      matching: find.byType(Text),
    );
    final widePositions = [
      for (var index = 0; index < 4; index++)
        tester.getCenter(firstLine.at(index)),
    ];
    for (var index = 0; index < widePositions.length; index++) {
      expect(tester.getRect(tableHeaders.at(index)).left,
          tester.getRect(firstLine.at(index)).left);
    }
    for (var index = 1; index < widePositions.length; index++) {
      expect(widePositions[index].dy, closeTo(widePositions.first.dy, 1));
      expect(widePositions[index].dx, greaterThan(widePositions[index - 1].dx));
    }
    setWindow(tester, const Size(466, 678),
        const FakeViewPadding(top: 24, right: 84, bottom: 34));
    await tester.pumpAndSettle();
    expect(timeHeading, findsNothing);
    expect(rateRowText('1', 'retired_usdt'), findsOneWidget);
    expect(rateRowText('2', '--'), findsOneWidget);
    expect(tester.getTopLeft(firstLine.at(2)).dy,
        greaterThan(tester.getTopLeft(firstLine.first).dy));
    setWindow(tester, const Size(951, 669),
        const FakeViewPadding(top: 24, right: 64, bottom: 24));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(lastRow, 260,
        scrollable:
            find.descendant(of: rateScroll, matching: find.byType(Scrollable)));
    await tester.pumpAndSettle();
    expect(tester.getRect(lastRow).bottom, lessThanOrEqualTo(table.bottom));

    for (final tab in ['风险保障基金', '合约指数', '交易规则', '风险限额']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(tester.getRect(tabView).bottom, table.bottom);
      expect(tester.takeException(), isNull, reason: tab);
    }
    setWindow(tester, const Size(951, 669),
        const FakeViewPadding(top: 24, left: 64, bottom: 24));
    await tester.pumpAndSettle();
    expect(tester.getRect(tabView).center.dx, 64 + (951 - 64) / 2);
    setWindow(tester, const Size(466, 678),
        const FakeViewPadding(top: 24, right: 84, bottom: 34));
    await tester.pumpAndSettle();
    expect(tester.state(page), same(infoState));
    expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 4);
    final folded = tester.getRect(tabView);
    expect(folded.right, 466 - 84);
    expect(folded.bottom, 678 - 34);
    expect(tester.takeException(), isNull);
  });

  testWidgets('偏好设置两个 Tab 内容可滚动，内外屏切换保留布局配置 Tab', (tester) async {
    setWindow(tester, const Size(951, 669),
        const FakeViewPadding(top: 24, right: 64, bottom: 24));
    await mount(tester, information: false);
    final tabView = find.byType(TabBarView);
    final wide = tester.getRect(tabView);
    expect(wide.width, 720);
    expect(wide.right, lessThan(951 - 64));
    for (final toggle in find.byType(MSXJCSwitch).evaluate()) {
      expect(tester.getRect(find.byWidget(toggle.widget)).right,
          lessThan(wide.right));
    }
    await tester.tap(find.text('布局配置'));
    await tester.pumpAndSettle();
    final preview = find.text('不展示');
    expect(preview.hitTestable(), findsOneWidget);
    expect(tester.getRect(preview).right, lessThanOrEqualTo(wide.right));

    setWindow(tester, const Size(466, 500),
        const FakeViewPadding(top: 24, right: 84, bottom: 34));
    await tester.pumpAndSettle();
    final folded = tester.getRect(tabView);
    expect(folded.right, 466 - 84);
    expect(folded.bottom, 500 - 34);
    expect(preview.hitTestable(), findsOneWidget);
    expect(tester.getRect(preview).right, lessThanOrEqualTo(folded.right));
    await tester.tap(find.text('交易配置'));
    await tester.pumpAndSettle();
    final scroll = find.ancestor(
        of: find.text('平仓盈利提醒'), matching: find.byType(SingleChildScrollView));
    await tester.drag(scroll, const Offset(0, -350));
    await tester.pumpAndSettle();
    final lastSwitch = find.byType(MSXJCSwitch).last;
    expect(lastSwitch.hitTestable(), findsOneWidget);
    expect(tester.getRect(lastSwitch).bottom, lessThan(folded.bottom));
    setWindow(tester, const Size(390, 844),
        const FakeViewPadding(top: 47, bottom: 34));
    await tester.pumpAndSettle();
    expect(tester.getRect(tabView).width, 390);
    expect(tester.takeException(), isNull);
  });
}

class _EmptyPreferences extends MMKVPluginPlatform {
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
  int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint8>, int)
      encodeBytesFunc() => (_, __, ___, ____) => 1;
}
