import 'dart:convert';
import 'dart:io';
import 'dart:ui' show AppLifecycleState;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_model/msx_web_share_model.dart';
import 'package:msx/msx_single_webview/msx_service/msx_web_share_platform.dart';
import 'package:share_plus/share_plus.dart';

import 'msx_web_share_image_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const adapter = MSXWebShareDefaultPlatformAdapter();
  const gallery = MethodChannel('saver_gallery');
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  const share = MethodChannel('dev.fluttercommunity.plus/share');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(gallery, null);
    messenger.setMockMethodCallHandler(paths, null);
    messenger.setMockMethodCallHandler(share, null);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final format in MSXImageFormat.values) {
      test('$platform 保存 $format 使用正确文件地址并保留原始字节', () async {
        debugDefaultTargetPlatformOverride = platform;
        final directory =
            await Directory.systemTemp.createTemp('web-share-test-');
        addTearDown(() => directory.delete(recursive: true));
        messenger.setMockMethodCallHandler(paths, (_) async => directory.path);
        final bytes = base64Decode(format == MSXImageFormat.png
            ? kValid1x1PngBase64
            : kValid1x1JpegBase64);
        String? submittedPath;
        messenger.setMockMethodCallHandler(gallery, (call) async {
          expect(call.method, 'saveFileToGallery');
          final path = call.arguments['path'] as String;
          submittedPath = path;
          final file = platform == TargetPlatform.iOS
              ? File.fromUri(Uri.parse(path))
              : File(path);
          expect(Uri.parse(path).scheme,
              platform == TargetPlatform.iOS ? 'file' : '');
          expect(await file.readAsBytes(), bytes);
          expect(file.path,
              endsWith(format == MSXImageFormat.png ? '.png' : '.jpg'));
          return {'isSuccess': true, 'errorMessage': null};
        });
        expect(await adapter.saveImageFile(bytes, format), isTrue);
        expect(submittedPath, isNotNull);
        expect(await directory.list().toList(), isEmpty);
      });
    }
  }

  test('相册拒绝与平台异常返回失败且清理临时文件，不回退重编码', () async {
    final directory =
        await Directory.systemTemp.createTemp('web-share-failure-');
    addTearDown(() => directory.delete(recursive: true));
    messenger.setMockMethodCallHandler(paths, (_) async => directory.path);
    final calls = <String>[];
    messenger.setMockMethodCallHandler(gallery, (call) async {
      calls.add(call.method);
      if (calls.length == 1) {
        return {'isSuccess': false, 'errorMessage': 'denied'};
      }
      throw PlatformException(code: 'save_failed');
    });
    final bytes = base64Decode(kValid1x1PngBase64);
    expect(await adapter.saveImageFile(bytes, MSXImageFormat.png), isFalse);
    expect(await adapter.saveImageFile(bytes, MSXImageFormat.png), isFalse);
    expect(calls, ['saveFileToGallery', 'saveFileToGallery']);
    expect(await directory.list().toList(), isEmpty);
  });

  test('系统分享保留原始文件、MIME，并等待平台 Future 后清理', () async {
    final directory =
        await Directory.systemTemp.createTemp('web-share-original-');
    addTearDown(() => directory.delete(recursive: true));
    messenger.setMockMethodCallHandler(paths, (_) async => directory.path);
    final bytes = base64Decode(kValid1x1PngBase64);
    messenger.setMockMethodCallHandler(share, (call) async {
      expect(call.method, 'shareFilesWithResult');
      final arguments = call.arguments as Map;
      expect(arguments['mimeTypes'], ['image/png']);
      expect(arguments['text'], '海报文案\nhttps://example.com/poster');
      final file = File((arguments['paths'] as List).single as String);
      expect(await file.readAsBytes(), bytes);
      return ''; // 系统取消，属于正常结束。
    });
    expect(
        await adapter.shareImageFile(bytes, MSXImageFormat.png,
            text: '海报文案\nhttps://example.com/poster'),
        ShareResultStatus.dismissed);
    expect(await directory.list().toList(), isEmpty);
  });

  testWidgets('系统 unavailable 不立即结束，等待宿主离开前台再恢复', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    messenger.setMockMethodCallHandler(
        share, (_) async => 'dev.fluttercommunity.plus/share/unavailable');
    ShareResultStatus? result;
    final future = adapter.shareText('text').then((value) => result = value);
    await tester.pumpAndSettle();
    expect(result, isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(result, isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await future;
    expect(result, ShareResultStatus.unavailable);
  });

  testWidgets('取消、已选择目标和启动异常均独立收尾，不等待恢复通知', (tester) async {
    for (final response in ['', 'com.example.target']) {
      messenger.setMockMethodCallHandler(share, (_) async => response);
      final future = adapter.shareText('text');
      await tester.pumpAndSettle();
      expect(
          await future,
          response.isEmpty
              ? ShareResultStatus.dismissed
              : ShareResultStatus.success);
    }
    messenger.setMockMethodCallHandler(
        share, (_) async => throw PlatformException(code: 'failed'));
    await expectLater(
        adapter.shareText('text'), throwsA(isA<PlatformException>()));
  });
  for (final throwsOnApp in [false, true]) {
    test('X App 启动${throwsOnApp ? '抛错' : '返回false'}仍回退 Web', () async {
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final launched = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'canLaunch') return true;
        if (call.method == 'launch') {
          final url = (call.arguments as Map)['url'] as String;
          launched.add(url);
          if (url.startsWith('twitter:')) {
            if (throwsOnApp) throw PlatformException(code: 'blocked');
            return false;
          }
          return true;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      expect(await adapter.shareToX('original text'), isTrue);
      expect(launched.length, 2);
      expect(Uri.parse(launched.last).host, 'x.com');
      expect(Uri.parse(launched.last).queryParameters['text'], 'original text');
    });
  }
}
