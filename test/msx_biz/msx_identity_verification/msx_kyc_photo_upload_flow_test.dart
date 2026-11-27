import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_photo_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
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
      home: child,
    ),
  );
}

/// 生成合法 1x1 PNG 文件用于通过前端魔数校验与 Image.file 解码
File _createValidPngFile(Directory dir, String name) {
  final file = File('${dir.path}/$name');
  file.writeAsBytesSync(base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  ));
  return file;
}

/// 生成本地测试 MP4 文件
File _createVideoFile(Directory dir, String name) {
  final file = File('${dir.path}/$name');
  file.writeAsBytesSync([0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70]);
  return file;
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.justsoft.xyz/video_thumbnail'),
            (_) async => null);
  });

  group('证件照片与认证视频上传交互流', () {
    testWidgets('图片选图上传中/失败重传/成功删除与视频回传上传全流程', (tester) async {
      tester.view.physicalSize = const Size(390, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final tempDir = Directory.systemTemp.createTempSync('kyc_photo_flow_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final frontFile = _createValidPngFile(tempDir, 'front.png');
      final backFile = _createValidPngFile(tempDir, 'back.png');
      final videoFile = _createVideoFile(tempDir, 'auth.mp4');

      var pickCount = 0;
      var uploadAttempt = 0;
      var recordCalls = 0;
      Completer<String?>? pendingVideoUpload;

      await tester.pumpWidget(_wrapWidget(
        MSXDefaultVerificationPhotoPage(
          verifyCode: '48795623',
          realName: '阿里郎',
          cardType: '${MSXAuthCardType.idCard.value}',
          countryId: '1',
          countryCode: '86',
          cardId: '110209200309871129',
          pickImageOverride: (_) async {
            pickCount++;
            return pickCount == 1 ? frontFile : backFile;
          },
          recordVideoOverride: () async {
            recordCalls++;
            return videoFile.path;
          },
          uploadFileOverride: (filePath) async {
            uploadAttempt++;
            if (uploadAttempt == 1) {
              throw Exception('mock network error');
            }
            if (filePath == videoFile.path) {
              pendingVideoUpload = Completer<String?>();
              return pendingVideoUpload!.future;
            }
            return 'https://cdn.example.com/${filePath.split('/').last}';
          },
        ),
      ));
      await tester.pumpAndSettle();

      for (final ch in '48795623'.split('')) {
        expect(find.text(ch), findsWidgets);
      }

      var submitButton =
          tester.widget<MSXRoundedButton>(find.byType(MSXRoundedButton));
      expect(submitButton.onPressed, isNull);

      // 1. 正面照首次上传失败 -> 展示「重新上传」与「上传失败」
      await tester
          .tap(find.byKey(MSX_DefaultVerificationPhotoPageState.frontCardKey));
      await tester.pumpAndSettle();
      expect(find.text('请选择上传方式'), findsOneWidget);
      await tester.tap(find.text('相册'));
      await tester.pumpAndSettle();
      expect(pickCount, 1);
      expect(uploadAttempt, 1);
      expect(find.text('重新上传'), findsOneWidget);
      expect(find.text('上传失败'), findsOneWidget);

      // 2. 重传成功与删除复位
      await tester
          .tap(find.byKey(MSX_DefaultVerificationPhotoPageState.frontCardKey));
      await tester.pumpAndSettle();
      expect(find.text('重新上传'), findsNothing);
      await tester.tap(
        find.byKey(MSX_DefaultVerificationPhotoPageState.frontDeleteKey),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(MSX_DefaultVerificationPhotoPageState.frontDeleteKey),
        findsNothing,
      );

      // 3. 重新上传正反面并录制视频回传 -> 上传中 -> 完成 -> 删除复位
      pickCount = 0;
      await tester
          .tap(find.byKey(MSX_DefaultVerificationPhotoPageState.frontCardKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('相册'));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(MSX_DefaultVerificationPhotoPageState.backCardKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('相机'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(MSX_DefaultVerificationPhotoPageState.videoCardKey),
      );
      await tester
          .tap(find.byKey(MSX_DefaultVerificationPhotoPageState.videoCardKey));
      await tester.pump();
      await tester.pump();
      expect(recordCalls, 1);
      expect(find.text('上传中'), findsOneWidget);

      pendingVideoUpload!.complete('https://cdn.example.com/auth.mp4');
      await tester.pumpAndSettle();
      submitButton =
          tester.widget<MSXRoundedButton>(find.byType(MSXRoundedButton));
      expect(submitButton.onPressed, isNotNull);

      await tester.tap(
        find.byKey(MSX_DefaultVerificationPhotoPageState.videoDeleteKey),
      );
      await tester.pumpAndSettle();
      submitButton =
          tester.widget<MSXRoundedButton>(find.byType(MSXRoundedButton));
      expect(submitButton.onPressed, isNull);
    });
  });
}
