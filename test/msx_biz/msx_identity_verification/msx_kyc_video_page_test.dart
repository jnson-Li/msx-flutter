import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_video_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';

Widget _wrapWidget(Widget child) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: EasyLoading.init(),
      navigatorObservers: [LifecycleObserver()],
      theme: MSXJCThemeData.light,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('flutter.io/package_info_plus'),
            (_) async => <String, dynamic>{
                  'appName': 'MSX',
                  'packageName': 'com.msx.app',
                  'version': '1.0.0',
                  'buildNumber': '1',
                });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => '/tmp');
  });

  group('拍摄视频页面全屏三态改造', () {
    testWidgets('准备态直接显示全屏相机画面、间隔验证码与翻转图标，无计时器与弹窗', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapWidget(
        const MSXDefaultVerificationVideoPage(
          verifyCode: '48795623',
          autoInitCamera: false,
          previewPlaceholder: ColoredBox(color: Colors.grey),
        ),
      ));
      await tester.pump();

      expect(find.text('开始录制'), findsNothing);
      expect(find.text('4  8  7  9  5  6  2  3'), findsOneWidget);
      expect(find.text('请录制一段视频，并在视频中念出以上数字'), findsOneWidget);
      expect(find.byKey(const Key('kyc_video_close_button')), findsOneWidget);
      expect(
        find.byKey(const Key('kyc_video_flip_camera_button')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('kyc_video_record_button')), findsOneWidget);
      expect(find.byKey(const Key('kyc_video_timer_text')), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('默认 autoInitCamera=true 进入生命周期不会因 _status 未初始化抛出 LateError',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapWidget(
        const MSXDefaultVerificationVideoPage(
          verifyCode: '48795623',
          initialStatus: MSX_VideoStatus.recording,
          initialSeconds: 5,
          previewPlaceholder: ColoredBox(color: Colors.grey),
        ),
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('00:05'), findsOneWidget);
      expect(find.byKey(const Key('kyc_video_stop_button')), findsOneWidget);
    });

    testWidgets('录制中状态展示上方数字、00:12 计时与停止方块按钮', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapWidget(
        const MSXDefaultVerificationVideoPage(
          verifyCode: '48795623',
          autoInitCamera: false,
          initialStatus: MSX_VideoStatus.recording,
          initialSeconds: 12,
          previewPlaceholder: ColoredBox(color: Colors.grey),
        ),
      ));
      await tester.pump();

      expect(find.text('4  8  7  9  5  6  2  3'), findsOneWidget);
      expect(find.text('00:12'), findsOneWidget);
      expect(find.byKey(const Key('kyc_video_stop_button')), findsOneWidget);
      expect(
        find.byKey(const Key('kyc_video_flip_camera_button')),
        findsOneWidget,
      );
    });

    testWidgets('录制完成态隐藏验证码与翻转图标，展示播放按钮与白绿双胶囊按钮并支持重录/回传', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? returnedPath;
      final router = GoRouter(
        observers: [LifecycleObserver()],
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  returnedPath = await context.push<String>('/video');
                },
                child: const Text('open'),
              ),
            ),
          ),
          GoRoute(
            path: '/video',
            builder: (context, state) => const MSXDefaultVerificationVideoPage(
              verifyCode: '48795623',
              returnLocalFile: true,
              autoInitCamera: false,
              initialStatus: MSX_VideoStatus.recorded,
              initialVideoPath: '/tmp/recorded_demo.mp4',
              previewPlaceholder: ColoredBox(color: Colors.grey),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('4  8  7  9  5  6  2  3'), findsNothing);
      expect(
        find.byKey(const Key('kyc_video_flip_camera_button')),
        findsNothing,
      );
      expect(find.byKey(const Key('kyc_video_play_button')), findsOneWidget);

      final reRecordBtn = tester.widget<MSXRoundedButton>(
          find.widgetWithText(MSXRoundedButton, '重新录制'));
      expect(reRecordBtn.backgroundColor, Colors.white);
      expect(reRecordBtn.textColor, const Color(0xFF111214));

      final uploadBtn = tester.widget<MSXRoundedButton>(
          find.widgetWithText(MSXRoundedButton, '上传视频'));
      expect(uploadBtn.backgroundColor, MSXJCBaseColor.green4);
      expect(uploadBtn.textColor, Colors.white);

      // 点击上传视频触发 returnLocalFile 回传路径
      await tester.tap(find.widgetWithText(MSXRoundedButton, '上传视频'));
      await tester.pumpAndSettle();
      expect(returnedPath, '/tmp/recorded_demo.mp4');

      // 再次打开后点击重新录制切回准备态
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MSXRoundedButton, '重新录制'));
      await tester.pumpAndSettle();
      expect(find.text('4  8  7  9  5  6  2  3'), findsOneWidget);
      expect(find.byKey(const Key('kyc_video_record_button')), findsOneWidget);
      expect(
        find.byKey(const Key('kyc_video_flip_camera_button')),
        findsOneWidget,
      );
    });
  });
}
