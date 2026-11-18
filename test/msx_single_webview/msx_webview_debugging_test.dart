import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

// 只替换原生实例，不创建平台视图；Android 静态设置仍走真实插件消息通道。
class _AndroidController implements AndroidWebViewController {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _IOSController implements WebKitWebViewController {
  final inspectionSettings = <bool>[];

  @override
  Future<void> setInspectable(bool inspectable) async {
    inspectionSettings.add(inspectable);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const androidChannel = BasicMessageChannel<Object?>(
    'dev.flutter.pigeon.webview_flutter_android.WebView.setWebContentsDebuggingEnabled',
    StandardMessageCodec(),
  );
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final androidSettings = <bool>[];

  setUp(() {
    androidSettings.clear();
    messenger.setMockDecodedMessageHandler<Object?>(androidChannel,
        (message) async {
      androidSettings.add((message! as List<Object?>).single! as bool);
      return <Object?>[null];
    });
  });

  tearDown(() {
    messenger.setMockDecodedMessageHandler<Object?>(androidChannel, null);
  });

  for (final debugMode in [true, false]) {
    test('Android 在 debugMode=$debugMode 时向原生传入对应开关', () async {
      final controller = WebViewController.fromPlatform(_AndroidController());

      await MSXWebViewController.configureDebugging(controller,
          debugMode: debugMode);

      expect(androidSettings, [debugMode]);
    });

    test('iOS 在 debugMode=$debugMode 时设置对应 inspectable 状态', () async {
      final platform = _IOSController();
      final controller = WebViewController.fromPlatform(platform);

      await MSXWebViewController.configureDebugging(controller,
          debugMode: debugMode);

      expect(platform.inspectionSettings, [debugMode]);
      expect(androidSettings, isEmpty);
    });
  }

  test('Android 默认使用实际构建模式', () async {
    final controller = WebViewController.fromPlatform(_AndroidController());

    await MSXWebViewController.configureDebugging(controller);

    expect(androidSettings, [kDebugMode]);
  });

  test('iOS 默认使用实际构建模式', () async {
    final platform = _IOSController();
    final controller = WebViewController.fromPlatform(platform);

    await MSXWebViewController.configureDebugging(controller);

    expect(platform.inspectionSettings, [kDebugMode]);
  });
}
