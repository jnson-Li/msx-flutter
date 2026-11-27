import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_video_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_bottom_sheets.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_upload_card.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

Widget _wrapWidget(Widget child, {bool dark = false}) {
  return MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: EasyLoading.init(),
      navigatorObservers: [LifecycleObserver()],
      theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: child,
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

  group('证件类型与上传方式弹窗', () {
    testWidgets('证件类型弹窗支持展示选中对勾并返回所选类型', (tester) async {
      MSXAuthCardType? result;
      await tester.pumpWidget(_wrapWidget(
        Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showKycCardTypeSheet(
                  context,
                  selected: MSXAuthCardType.idCard,
                );
              },
              child: const Text('打开证件类型'),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('打开证件类型'));
      await tester.pumpAndSettle();

      expect(find.text('请选择证件类型'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);

      await tester.tap(find.text('护照'));
      await tester.pumpAndSettle();
      expect(result, MSXAuthCardType.passport);
    });

    testWidgets('上传方式弹窗支持相册与相机选择', (tester) async {
      ImageSource? result;
      await tester.pumpWidget(_wrapWidget(
        Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showKycUploadMethodSheet(context);
              },
              child: const Text('打开上传方式'),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('打开上传方式'));
      await tester.pumpAndSettle();

      expect(find.text('请选择上传方式'), findsOneWidget);
      expect(find.text('相册'), findsOneWidget);
      expect(find.text('相机'), findsOneWidget);

      await tester.tap(find.text('相册'));
      await tester.pumpAndSettle();
      expect(result, ImageSource.gallery);
    });
  });

  group('新版上传卡片四态与明暗占位资源', () {
    for (final dark in [false, true]) {
      testWidgets('${dark ? "深色" : "浅色"}模式渲染四种状态与对应占位 SVG', (tester) async {
        final expectedFrontAsset = dark
            ? MsximageAsset.assetSvgMsxKycIdFrontPlaceholderDark
            : MsximageAsset.assetSvgMsxKycIdFrontPlaceholder;

        await tester.pumpWidget(_wrapWidget(
          const Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  MSXKycUploadCard(
                    status: MSXKycUploadStatus.ready,
                    lightPlaceholderAsset:
                        MsximageAsset.assetSvgMsxKycIdFrontPlaceholder,
                    darkPlaceholderAsset:
                        MsximageAsset.assetSvgMsxKycIdFrontPlaceholderDark,
                    actionLabel: '拍照',
                    caption: '证件正面照',
                  ),
                  MSXKycUploadCard(
                    status: MSXKycUploadStatus.uploading,
                    lightPlaceholderAsset:
                        MsximageAsset.assetSvgMsxKycIdFrontPlaceholder,
                    darkPlaceholderAsset:
                        MsximageAsset.assetSvgMsxKycIdFrontPlaceholderDark,
                    actionLabel: '拍照',
                  ),
                  MSXKycUploadCard(
                    status: MSXKycUploadStatus.failure,
                    lightPlaceholderAsset:
                        MsximageAsset.assetSvgMsxKycIdFrontPlaceholder,
                    darkPlaceholderAsset:
                        MsximageAsset.assetSvgMsxKycIdFrontPlaceholderDark,
                    actionLabel: '拍照',
                  ),
                  MSXKycUploadCard(
                    status: MSXKycUploadStatus.success,
                    lightPlaceholderAsset:
                        MsximageAsset.assetSvgMsxKycVideoPlaceholder,
                    darkPlaceholderAsset:
                        MsximageAsset.assetSvgMsxKycVideoPlaceholderDark,
                    actionLabel: '上传',
                    isVideo: true,
                  ),
                ],
              ),
            ),
          ),
          dark: dark,
        ));
        await tester.pump();

        expect(find.text('拍照'), findsOneWidget);
        expect(find.text('证件正面照'), findsOneWidget);
        expect(find.text('上传中'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('重新上传'), findsOneWidget);
        expect(find.text('上传失败'), findsOneWidget);
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(find.byIcon(Icons.close), findsOneWidget);

        final svgs = tester
            .widgetList<SvgPicture>(find.byType(SvgPicture))
            .map((e) => (e.bytesLoader as SvgAssetLoader).assetName)
            .toList();
        expect(svgs.where((name) => name == expectedFrontAsset).length, 3);
      });
    }

    test('视频录制页支持 returnLocalFile 开关', () {
      const page = MSXDefaultVerificationVideoPage(
        verifyCode: '1234',
        returnLocalFile: true,
      );
      expect(page.returnLocalFile, isTrue);
    });
  });
}
