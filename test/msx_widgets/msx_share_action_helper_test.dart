import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // l10n 走 mock 数据，避免测试请求 Lokalise 远端配置
    await Lokalise.initMock();
  });

  group('MSXHostAppRepository 分享链接构造', () {
    const text = '立即加入MSX 和我一起开启财富之旅 🚀';
    const url = 'https://h5.msx.com/en/accounts/register?ref=ABC123';

    test('telegramShareUri 携带编码后的文案与链接', () {
      final uri = MSXHostAppRepository.telegramShareUri(text, url);

      expect(uri.scheme, 'https');
      expect(uri.host, 't.me');
      expect(uri.path, '/share/url');
      // 查询参数需可无损还原，保证 CJK、空格、emoji 在跳转后不乱码
      expect(uri.queryParameters['text'], text);
      expect(uri.queryParameters['url'], url);
    });

    test('xAppUri 使用 twitter 深链并编码文案', () {
      final uri = MSXHostAppRepository.xAppUri(text);

      expect(uri.scheme, 'twitter');
      expect(uri.host, 'post');
      expect(uri.queryParameters['message'], text);
    });

    test('xWebUri 使用 x.com Web 分享页并编码文案', () {
      final uri = MSXHostAppRepository.xWebUri(text);

      expect(uri.scheme, 'https');
      expect(uri.host, 'x.com');
      expect(uri.path, '/intent/post');
      expect(uri.queryParameters['text'], text);
    });

    // 即使系统允许唤起 X，App 深链实际启动失败也要继续打开 Web 分享页。
    test('X App 启动返回 false 时回退到 Web 分享页', () async {
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final launchedUrls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'canLaunch') return true;
        if (call.method == 'launch') {
          final url = (call.arguments as Map)['url'] as String;
          launchedUrls.add(url);
          return url == MSXHostAppRepository.xWebUri(text).toString();
        }
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));

      await MSXHostAppRepository().shareToX(text: text);

      expect(launchedUrls, [
        MSXHostAppRepository.xAppUri(text).toString(),
        MSXHostAppRepository.xWebUri(text).toString(),
      ]);
    });

    test('appStoreUrl 返回与 RN 一致的商店下载地址', () {
      final url = MSXHostAppRepository.appStoreUrl();

      expect(
        url,
        anyOf(
          'https://play.google.com/store/apps/details?id=com.msx.exapp',
          'https://apps.apple.com/us/app/msx-buy-bitcoin-crypto/id6759999989',
        ),
      );
    });
  });

  group('MSXHostAppRepository.copyShareText', () {
    String? clipboardText;

    setUp(() {
      // 模拟系统剪贴板平台通道（Clipboard 走 SystemChannels.platform 的 JSONMethodCodec），
      // 捕获 setData 写入的文案
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboardText = call.arguments['text'] as String?;
          }
          return null;
        },
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      clipboardText = null;
    });

    testWidgets('复制分享文案到剪贴板', (tester) async {
      BuildContext? capturedContext;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Builder(
            builder: (ctx) {
              capturedContext = ctx;
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pump();

      const shareText =
          'Join MSX Now\n邀请码: ABC123\nhttps://h5.msx.com/register?ref=ABC123';
      await MSXHostAppRepository().copyShareText(capturedContext!, shareText);

      expect(clipboardText, shareText);
    });
  });
}
