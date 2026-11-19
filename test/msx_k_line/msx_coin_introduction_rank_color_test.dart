import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_coin_introduction_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

const _supportedPath = '/ex/price/public/currency/supported';
const _overviewPath = '/ex/price/public/currency/price/aster';

void main() {
  // 标题等文案走本地化，先初始化 Lokalise 的离线 mock，不访问网络。
  setUp(() async {
    await Lokalise.initMock();
  });

  for (final dark in [false, true]) {
    final mode = dark ? '深色' : '浅色';

    testWidgets('$mode：市值排名使用 text primary，不再是主题绿色', (tester) async {
      await _mount(tester, dark: dark, overview: {'marketRank': 56});
      final colors = tester.element(find.text('No.56')).cvColors();

      expect(_textColor(tester, find.text('No.56')), colors.textFirst);
      expect(_textColor(tester, find.text('No.56')), isNot(colors.main));
    });

    testWidgets('$mode：没有排名时显示 -- 且同样使用 text primary', (tester) async {
      await _mount(tester, dark: dark, overview: {'highAllTime': '2.41'});
      final context = tester.element(find.text('\$2.41'));

      // 排名为空时是 "--"，同页空值较多，用标题所在的行定位排名。
      final rankRow = find.ancestor(
        of: find.text(context.l10n().k_line_introduction_market_rank),
        matching: find.byType(Row),
      );
      final dash =
          find.descendant(of: rankRow.first, matching: find.text('--'));
      expect(dash, findsOneWidget);
      expect(_textColor(tester, dash), context.cvColors().textFirst);
      expect(find.text('No.null'), findsNothing);
    });
  }

  testWidgets('排名与同页其他数值颜色一致', (tester) async {
    await _mount(tester,
        dark: false, overview: {'marketRank': 56, 'highAllTime': '2.41'});

    expect(_textColor(tester, find.text('No.56')),
        _textColor(tester, find.text('\$2.41')));
  });
}

Color? _textColor(WidgetTester tester, Finder finder) =>
    tester.widget<Text>(finder).style?.color;

/// 挂载页面并让 HTTP 层返回指定的币种概览，走页面真实的加载流程：
/// 币种被收录 -> 请求概览 -> 展示概览。拦截器只放行这两个只读接口，
/// 其他请求一律拒绝，不访问外网。
Future<void> _mount(
  WidgetTester tester, {
  required bool dark,
  required Map<String, dynamic> overview,
}) async {
  final dio = MSXRequest().dioForTesting;
  final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
    final path = options.uri.path;
    if (options.method == 'GET' && path == _supportedPath) {
      handler.resolve(Response<Object>(
        requestOptions: options,
        statusCode: 200,
        data: {'code': 200, 'data': true},
      ));
    } else if (options.method == 'GET' && path == _overviewPath) {
      handler.resolve(Response<Object>(
        requestOptions: options,
        statusCode: 200,
        data: {'code': 200, 'data': overview},
      ));
    } else {
      handler.reject(DioException(
        requestOptions: options,
        error: StateError('Unexpected request'),
      ));
    }
  });
  dio.interceptors.insert(0, interceptor);
  addTearDown(() => dio.interceptors.remove(interceptor));

  await tester.pumpWidget(MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp(
      theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: const Scaffold(body: MSXCoinIntroductionPage(coin: 'aster')),
    ),
  ));
  // 请求是异步的；加载态的骨架动画不会停止，不能用 pumpAndSettle。
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
