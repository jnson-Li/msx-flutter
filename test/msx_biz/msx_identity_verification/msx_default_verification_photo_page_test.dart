import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_photo_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_upload_image_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

Widget _wrapWidget(Widget child) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: EasyLoading.init(),
      theme: MSXJCThemeData.light,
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

  testWidgets('当证件类型为护照时，隐藏第二个反面上传组件并仅展示护照正面上传框', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 护照类型为 '2'
    await tester.pumpWidget(_wrapWidget(
      const MSXDefaultVerificationPhotoPage(
        verifyCode: '1234',
        realName: '测试用户',
        cardType: '2',
        countryId: '1',
        countryCode: 'CN',
        cardId: 'E12345678',
      ),
    ));
    await tester.pumpAndSettle();

    // 验证：仅渲染一个上传图片组件（正面），隐藏反面上传组件
    expect(find.byType(MSXUploadImageWidget), findsOneWidget);
    expect(find.text('护照正面'), findsOneWidget);
    expect(find.text('上传证件照反面'), findsNothing);
  });

  testWidgets('当证件类型为身份证时，正常展示正面与反面两个上传组件', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 身份证类型为 '1'
    await tester.pumpWidget(_wrapWidget(
      const MSXDefaultVerificationPhotoPage(
        verifyCode: '1234',
        realName: '测试用户',
        cardType: '1',
        countryId: '1',
        countryCode: 'CN',
        cardId: '110101199001011234',
      ),
    ));
    await tester.pumpAndSettle();

    // 验证：渲染正面和反面两个上传组件
    expect(find.byType(MSXUploadImageWidget), findsNWidgets(2));
    expect(find.text('上传证件照正面'), findsOneWidget);
    expect(find.text('上传证件照反面'), findsOneWidget);
  });

  testWidgets('当证件类型为驾驶证时，正常展示正面与反面两个上传组件', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 驾驶证类型为 '3'
    await tester.pumpWidget(_wrapWidget(
      const MSXDefaultVerificationPhotoPage(
        verifyCode: '1234',
        realName: '测试用户',
        cardType: '3',
        countryId: '1',
        countryCode: 'CN',
        cardId: 'D12345678',
      ),
    ));
    await tester.pumpAndSettle();

    // 验证：渲染正面和反面两个上传组件
    expect(find.byType(MSXUploadImageWidget), findsNWidgets(2));
    expect(find.text('上传证件照正面'), findsOneWidget);
    expect(find.text('上传证件照反面'), findsOneWidget);
  });

  testWidgets('实名认证照片页支持接收前置 2FA 凭据 faResultId 并正常渲染', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const testFaResultId = 'mock_2fa_result_token_12345';

    await tester.pumpWidget(_wrapWidget(
      const MSXDefaultVerificationPhotoPage(
        verifyCode: '1234',
        realName: '测试用户',
        cardType: '1',
        countryId: '1',
        countryCode: 'CN',
        cardId: '110101199001011234',
        faResultId: testFaResultId,
      ),
    ));
    await tester.pumpAndSettle();

    // 验证页面渲染正常且提交按钮存在
    expect(find.byType(MSXDefaultVerificationPhotoPage), findsOneWidget);
    final photoPage = tester.widget<MSXDefaultVerificationPhotoPage>(
      find.byType(MSXDefaultVerificationPhotoPage),
    );
    expect(photoPage.faResultId, testFaResultId);
    expect(find.text('提交审核'), findsOneWidget);
  });
}
