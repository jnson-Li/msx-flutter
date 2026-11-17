import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_x_share.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const nativeChannel = MethodChannel('msx_social_share');
  const urlChannel = MethodChannel('plugins.flutter.io/url_launcher');
  const text = '立即加入MSX 🚀\n邀请码： TEST123\n'
      'https://example.com/zh/accounts/register?ref=TEST123&platform=android';
  final nativeCalls = <MethodCall>[];
  final launchedUrls = <Uri>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() async {
    await Lokalise.initMock();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    nativeCalls.clear();
    launchedUrls.clear();
    messenger.setMockMethodCallHandler(nativeChannel, (call) async {
      nativeCalls.add(call);
      return true;
    });
    messenger.setMockMethodCallHandler(urlChannel, (call) async {
      if (call.method == 'canLaunch') return true;
      if (call.method == 'launch') {
        launchedUrls.add(Uri.parse((call.arguments as Map)['url'] as String));
        return true;
      }
      return null;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(nativeChannel, null);
    messenger.setMockMethodCallHandler(urlChannel, null);
  });

  test('Android 使用 text 深链参数完整传递中文、换行、emoji 和邀请链接', () async {
    await MSXInvitationXShare.share(text: text);

    expect(nativeCalls, isEmpty);
    expect(launchedUrls.single.scheme, 'twitter');
    expect(launchedUrls.single.host, 'post');
    expect(launchedUrls.single.queryParameters, {'text': text});
  });

  // 深链未安装、启动返回 false 或抛异常时均继续打开 Web，并保留完整邀请文案。
  for (final failure in [
    'notInstalled',
    'launchFalse',
    'canLaunchError',
    'launchError',
  ]) {
    test('Android $failure 时回退 Web 且完整保留文案', () async {
      messenger.setMockMethodCallHandler(urlChannel, (call) async {
        if (call.method == 'canLaunch') {
          if (failure == 'canLaunchError') {
            throw PlatformException(code: 'can_launch_failed');
          }
          return failure != 'notInstalled';
        }
        if (call.method == 'launch') {
          final uri = Uri.parse((call.arguments as Map)['url'] as String);
          launchedUrls.add(uri);
          if (uri.scheme == 'twitter') {
            if (failure == 'launchError') {
              throw PlatformException(code: 'launch_failed');
            }
            return false;
          }
          return true;
        }
        return null;
      });

      await MSXInvitationXShare.share(text: text);

      expect(nativeCalls, isEmpty);
      final attemptedApp = failure == 'launchFalse' || failure == 'launchError';
      expect(launchedUrls, hasLength(attemptedApp ? 2 : 1));
      if (attemptedApp) {
        expect(launchedUrls.first.scheme, 'twitter');
        expect(launchedUrls.first.queryParameters, {'text': text});
      }
      expect(launchedUrls.last.scheme, 'https');
      expect(launchedUrls.last.host, 'x.com');
      expect(launchedUrls.last.path, '/intent/post');
      expect(launchedUrls.last.queryParameters['text'], text);
    });
  }

  test('iOS 沿用原有 X 深链并保留完整文案', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await MSXInvitationXShare.share(text: text);

    expect(nativeCalls, isEmpty);
    expect(launchedUrls.single.scheme, 'twitter');
    expect(launchedUrls.single.queryParameters['message'], text);
  });

  test('空白文案不打开第三方 App', () async {
    await MSXInvitationXShare.share(text: ' \n ');
    expect(nativeCalls, isEmpty);
    expect(launchedUrls, isEmpty);
  });

  testWidgets('邀请弹层点击 X 通过 text 深链传递宣传语、邀请码和注册链接', (tester) async {
    // Widget 测试默认即为 Android，不向框架的结束检查遗留 debug 平台覆盖。
    debugDefaultTargetPlatformOverride = null;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showJcAppShareWidget(context, code: 'TEST123'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // 通过真实底栏按钮触发，保留分享弹层的创建、文案组装及点击链路。
    await tester.tap(find.text('X'));
    await tester.pumpAndSettle();

    expect(nativeCalls, isEmpty);
    expect(launchedUrls.single.scheme, 'twitter');
    expect(launchedUrls.single.host, 'post');
    expect(launchedUrls.single.queryParameters, {
      'text': '立即加入MSX\n和我一起开启财富之旅\n邀请码： TEST123\n'
          '${MSXInvitationUtils.getInvitationUrl('TEST123')}',
    });
    expect(tester.takeException(), isNull);
  });
}
