import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_share_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_chart_share_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_share_bottom_sheet.dart';
import 'package:msx/msx_single_webview/msx_service/msx_web_share_platform.dart';

const _articleUrl = 'https://example.com/research/123?ref=TEST123&lang=zh-CN';

MSXJCFuturesShareModel _bean() => MSXJCFuturesShareModel(
      positionSide: 'LONG',
      positionSideLabel: '做多',
      floatRealised: Decimal.parse('129.12'),
      rawRoi: Decimal.parse('18.52'),
      title: 'AAPLUSDT',
      futureType: '永续',
      leverage: 20,
      futuresRoiValue: '18.52%',
      value: '+129.12',
      buySymble: 'USDT',
      openPrice: '350.00',
      titleLabelName: '最新价格',
      newPriceText: '351.00',
      inviteCode: 'TEST123',
      inviteCodeImage: _articleUrl,
      symbol: 'AAPLUSDT',
      qrAddress: _articleUrl,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');
  const connectivity =
      MethodChannel('dev.fluttercommunity.plus/connectivity_status');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final launched = <Uri>[];
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  );

  setUp(() async {
    await Lokalise.initMock();
    launched.clear();
    messenger.setMockMethodCallHandler(connectivity, (_) async => null);
    messenger.setMockMethodCallHandler(launcher, (call) async {
      if (call.method == 'canLaunch') return true;
      if (call.method == 'launch') {
        launched.add(Uri.parse((call.arguments as Map)['url'] as String));
        return true;
      }
      return null;
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(launcher, null);
    messenger.setMockMethodCallHandler(connectivity, null);
  });

  Future<void> withPlatform(
      TargetPlatform platform, Future<void> Function() action) async {
    debugDefaultTargetPlatformOverride = platform;
    try {
      await action();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  // 挂载实际分享组件和弹层，保留创建、重绘和按钮点击时序；仅隔离网络及原生跳转。
  Future<void> openShare(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(390, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => child,
                    ),
                    child: const Text('open'),
                  ))),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('X'));
    await tester.pump();
    await tester.tap(find.text('X'));
    await tester.pumpAndSettle();
  }

  Widget entry(String name) {
    switch (name) {
      case 'K线':
        return MSXKlineChartShareWidget(
            chartImage: png, inviteCodeLoader: () async => 'TEST123');
      case '持仓':
      case '仓位历史':
        return MSXFuturesSharePage(
          name == '持仓'
              ? MSXFuturesShareType.position
              : MSXFuturesShareType.history,
          _bean(),
          '2026-11-17 12:00',
          '349.00',
          null,
          isCopyTrade: false,
        );
      case 'Launchpad':
        return const MSXLaunchpadShareWidget(id: 12345, otherCode: 'TEST123');
      case '麦点文章':
        return const MSXNewsPointShareBottomSheet(
          articleId: 123,
          inviteCode: 'TEST123',
          customUrl: _articleUrl,
          customSlogan: '市场观察\n一起研究 AAPL 🚀',
        );
      default:
        return const MSXAppShareWidget(otherCode: 'TEST123');
    }
  }

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final name in ['K线', '持仓', '仓位历史', 'Launchpad', '麦点文章', '邀请返佣']) {
      testWidgets('${platform.name} $name 点击X携带完整文案与链接', (tester) async {
        await withPlatform(platform, () async {
          await openShare(tester, entry(name));
          final uri = launched.single;
          expect(uri.scheme, 'twitter');
          expect(uri.host, 'post');
          final key = platform == TargetPlatform.android ? 'text' : 'message';
          expect(uri.queryParameters.keys, [key]);
          final body = uri.queryParameters[key]!;
          expect(body, contains('\n'));
          expect(body, contains('TEST123'));
          expect(RegExp(r'https?://').allMatches(body), hasLength(1));
          if (name == '麦点文章') {
            expect(body, '市场观察\n一起研究 AAPL 🚀\n$_articleUrl');
          } else {
            expect(body, contains('邀请码'));
          }
          expect(tester.takeException(), isNull);
        });
      });
    }

    test('WebView shareV2 ${platform.name} X分享也使用相同平台参数并保留原文', () async {
      await withPlatform(platform, () async {
        const body = '中文 🚀\n邀请码: TEST123\n$_articleUrl';
        expect(await const MSXWebShareDefaultPlatformAdapter().shareToX(body),
            isTrue);
        expect(launched.single.queryParameters,
            {platform == TargetPlatform.android ? 'text' : 'message': body});
      });
    });
  }

  test('Android 未安装X时回退网页并完整保留中文、换行与链接', () async {
    await withPlatform(TargetPlatform.android, () async {
      messenger.setMockMethodCallHandler(launcher, (call) async {
        if (call.method == 'canLaunch') return false;
        if (call.method == 'launch') {
          launched.add(Uri.parse((call.arguments as Map)['url'] as String));
          return true;
        }
        return null;
      });
      const body = '中文 🚀\n$_articleUrl';
      await MSXHostAppRepository().shareToX(text: body);
      expect(launched.single.host, 'x.com');
      expect(launched.single.path, '/intent/post');
      expect(launched.single.queryParameters, {'text': body});
    });
  });
}
