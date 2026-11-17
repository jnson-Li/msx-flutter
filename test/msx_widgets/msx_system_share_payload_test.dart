import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_untils/msx_share_util.dart';

// 平台参数测试无需挂载页面；宿主有效但没有 iPad 锚点，文案由调用方显式提供。
class _ShareContext extends Fake implements BuildContext {
  @override
  bool get mounted => true;
  @override
  RenderObject? findRenderObject() => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const share = MethodChannel('dev.fluttercommunity.plus/share');
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('msx-share-payload-');
    messenger.setMockMethodCallHandler(paths, (_) async => directory.path);
  });
  tearDown(() async {
    messenger.setMockMethodCallHandler(paths, null);
    messenger.setMockMethodCallHandler(share, null);
    await directory.delete(recursive: true);
  });

  for (final text in ['邀请文案\nhttps://example.com/invite?ref=TEST123', null]) {
    test('图片分享${text == null ? '兼容旧调用方' : '携带文案链接'}并清理临时文件', () async {
      final bytes = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47]);
      var calls = 0;
      messenger.setMockMethodCallHandler(share, (call) async {
        calls++;
        expect(call.method, 'shareFilesWithResult');
        final args = call.arguments as Map;
        expect(args['text'], text);
        expect(args['subject'], '分享');
        expect(args['mimeTypes'], ['image/png']);
        final file = File((args['paths'] as List).single as String);
        expect(await file.readAsBytes(), bytes);
        return '';
      });
      expect(
          await MSXShareHelper.shareImageBytes(
              context: _ShareContext(), bytes: bytes, title: '分享', text: text),
          isTrue);
      expect(calls, 1);
      expect(await directory.list().toList(), isEmpty);
    });
  }

  test('无图片时只提交文案链接，不创建文件附件', () async {
    var calls = 0;
    messenger.setMockMethodCallHandler(share, (call) async {
      calls++;
      expect(call.method, 'share');
      final args = call.arguments as Map;
      expect(args['text'], '文章文案\nhttps://example.com/article');
      expect(args.containsKey('paths'), isFalse);
      return null;
    });
    expect(
        await MSXShareHelper.shareText('文章文案\nhttps://example.com/article',
            title: '分享', context: _ShareContext()),
        isTrue);
    expect(calls, 1);
    expect(await directory.list().toList(), isEmpty);
  });
}
