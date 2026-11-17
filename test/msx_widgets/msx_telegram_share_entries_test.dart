import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_share_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_chart_share_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_share_bottom_sheet.dart';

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
    messenger.setMockMethodCallHandler(connectivity, (call) async => null);
    messenger.setMockMethodCallHandler(launcher, (call) async {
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

  // 挂载实际分享组件并点击底部按钮，隔离网络和原生插件，核对发往 Telegram 的参数。
  Future<void> pumpShare(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tapTelegram(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Telegram'));
    await tester.pump();
    await tester.tap(find.text('Telegram'));
    await tester.pumpAndSettle();
  }

  void expectSingleLink({String? expectedUrl, String? expectedCode}) {
    final uri = launched.single;
    expect(uri.host, 't.me');
    expect(uri.path, '/share/url');
    final url = uri.queryParameters['url']!;
    final text = uri.queryParameters['text']!;
    expect(url, isNotEmpty);
    if (expectedUrl != null) expect(url, expectedUrl);
    if (expectedCode != null) expect(text, contains(expectedCode));
    final finalMessage = '$url\n$text';
    expect(RegExp(RegExp.escape(url)).allMatches(finalMessage), hasLength(1));
  }

  testWidgets('邀请返佣底部 Telegram 仅携带一个邀请链接', (tester) async {
    await pumpShare(tester, const MSXAppShareWidget(otherCode: 'TEST123'));
    await tapTelegram(tester);
    expectSingleLink(expectedCode: 'TEST123');
    expect(tester.takeException(), isNull);
  });

  testWidgets('合伙人配置文案含同一邀请链接时仍只分享一次', (tester) async {
    final url = MSXInvitationUtils.getInvitationUrl('TEST123');
    await pumpShare(
        tester,
        MSXAppShareWidget(
          otherCode: 'TEST123',
          isPartner: true,
          shareConfig: MSXShareConfigItem(
              lang: 'zh', content: '加入 MSX\n$url', posterUrl: ''),
        ));
    await tapTelegram(tester);
    expectSingleLink(expectedUrl: url, expectedCode: 'TEST123');
    expect(launched.single.queryParameters['text'], contains('加入 MSX'));
  });

  testWidgets('K 线底部 Telegram 等待邀请码，返回后仅分享一个链接', (tester) async {
    final code = Completer<String?>();
    await pumpShare(
        tester,
        MSXKlineChartShareWidget(
          chartImage: png,
          inviteCodeLoader: () => code.future,
        ));
    await tapTelegram(tester);
    expect(launched, isEmpty);
    code.complete('TEST123');
    await tester.pumpAndSettle();
    expectSingleLink(expectedCode: 'TEST123');
  });

  testWidgets('K 线邀请码缺失时只分享一个不带 ref 的注册链接', (tester) async {
    await pumpShare(
        tester,
        MSXKlineChartShareWidget(
          chartImage: png,
          inviteCodeLoader: () async => null,
        ));
    await tapTelegram(tester);
    expectSingleLink();
    expect(Uri.parse(launched.single.queryParameters['url']!).queryParameters,
        isNot(contains('ref')));
  });

  testWidgets('Launchpad 底部 Telegram 仅分享一个项目链接', (tester) async {
    await pumpShare(
        tester, const MSXLaunchpadShareWidget(id: 12345, otherCode: 'TEST123'));
    await tapTelegram(tester);
    expectSingleLink(expectedCode: 'TEST123');
    expect(launched.single.queryParameters['url'], contains('12345'));
  });

  testWidgets('麦点文章宣传语已经带文章链接时不重复分享', (tester) async {
    const url = 'https://example.com/zh-CN/research/123?ref=TEST123';
    await pumpShare(
        tester,
        const MSXNewsPointShareBottomSheet(
          articleId: 123,
          inviteCode: 'TEST123',
          customUrl: url,
          customSlogan: '前往 MSX 阅读文章\n$url',
        ));
    await tapTelegram(tester);
    expectSingleLink(expectedUrl: url);
    expect(launched.single.queryParameters['text'], '前往 MSX 阅读文章');
  });
}
