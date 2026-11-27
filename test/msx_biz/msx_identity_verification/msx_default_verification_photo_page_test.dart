import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_photo_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_video_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_identity_verification_main_v2_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_upload_card.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_answer_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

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

    // 验证：仅渲染正面证件照卡片与视频卡片（共 2 张），隐藏反面证件照上传卡片
    expect(find.byType(MSXKycUploadCard), findsNWidgets(2));
    expect(find.text('护照正面'), findsOneWidget);
    expect(find.text('证件反面照'), findsNothing);
  });

  testWidgets('当证件类型为身份证时，正常展示正面、反面与视频共三个上传卡片', (tester) async {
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

    // 验证：渲染正面、反面与视频三个上传卡片
    expect(find.byType(MSXKycUploadCard), findsNWidgets(3));
    expect(find.text('证件正面照'), findsOneWidget);
    expect(find.text('证件反面照'), findsOneWidget);
  });

  testWidgets('当证件类型为驾驶证时，正常展示正面、反面与视频共三个上传卡片', (tester) async {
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

    // 验证：渲染正面、反面与视频三个上传卡片
    expect(find.byType(MSXKycUploadCard), findsNWidgets(3));
    expect(find.text('证件正面照'), findsOneWidget);
    expect(find.text('证件反面照'), findsOneWidget);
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

  for (final dark in [false, true]) {
    testWidgets(
        '实名认证照片页提交按钮颜色：${dark ? "深色模式白底黑字" : "浅色模式黑底白字"}',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final colors = dark ? MSXColors.dark() : MSXColors.light();

      await tester.pumpWidget(_wrapWidget(
        const MSXDefaultVerificationPhotoPage(
          verifyCode: '1234',
          realName: '测试用户',
          cardType: '1',
          countryId: '1',
          countryCode: 'CN',
          cardId: '110101199001011234',
        ),
        dark: dark,
      ));
      await tester.pumpAndSettle();

      final button = tester.widget<MSXRoundedButton>(
        find.byType(MSXRoundedButton),
      );
      expect(button.backgroundColor, colors.bgInput);
      expect(button.textColor, colors.textDisable);
      expect(button.borderRadius, 24);
      expect(button.onPressed, isNull);
    });

    testWidgets(
        '新版实名认证主页未提交与审核失败重试按钮均为全圆角胶囊按钮：${dark ? "深色模式白底黑字" : "浅色模式黑底白字"}',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final colors = dark ? MSXColors.dark() : MSXColors.light();

      await tester.pumpWidget(_wrapWidget(
        Scaffold(body: MSXNotSubmitWidget(() {})),
        dark: dark,
      ));
      await tester.pumpAndSettle();

      final goAuthButton = tester.widget<MSXCommonButton>(
        find.byType(MSXCommonButton),
      );
      expect(goAuthButton.enableBackgroundColor, colors.bgInversePrimary);
      expect(goAuthButton.enableTextColor, colors.textInverseMain);
      expect(goAuthButton.borderRadius, 999);

      await tester.pumpWidget(_wrapWidget(
        Scaffold(
          body: MSXUnApprovedWidget(
            MSXUserAuthStatus.unapprovedAndRetry,
            '证件模糊',
            () {},
          ),
        ),
        dark: dark,
      ));
      await tester.pumpAndSettle();

      final retryButton = tester.widget<MSXCommonButton>(
        find.byType(MSXCommonButton),
      );
      expect(retryButton.enableBackgroundColor, colors.bgInversePrimary);
      expect(retryButton.enableTextColor, colors.textInverseMain);
      expect(retryButton.borderRadius, 999);
    });

    testWidgets(
        '重置安全项答题页下一步及选中选项颜色：${dark ? "深色模式白底黑字" : "浅色模式黑底白字"}',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final colors = dark ? MSXColors.dark() : MSXColors.light();

      await tester.pumpWidget(_wrapWidget(
        MSXResetFaItemAnswerPage(
          faBizType: MSXFaBizType.resetGa,
          faCheckId: 'check-1',
          faResultId: 'result-1',
          onAddResetPageNum: () {},
        ),
        dark: dark,
      ));
      await tester.pump();

      // 初始未作答时，下一步按钮为禁用态且为全圆角胶囊按钮
      var nextButton = tester.widget<MSXRoundedButton>(
        find.byType(MSXRoundedButton),
      );
      expect(nextButton.backgroundColor, colors.bgInput);
      expect(nextButton.textColor, colors.textDisable);
      expect(nextButton.borderRadius, 22);

      // 依次点击三道题的第一个选项
      final questionWidgets = find.byType(MSX_QuestionWidget);
      expect(questionWidgets, findsNWidgets(3));
      for (var i = 0; i < 3; i++) {
        final firstOption = find
            .descendant(
              of: questionWidgets.at(i),
              matching: find.byType(InkWell),
            )
            .first;
        await tester.ensureVisible(firstOption);
        await tester.tap(firstOption);
        await tester.pump();
      }

      // 作答完成后，下一步按钮变为可用态（light 黑底白字，dark 白底黑字）
      nextButton = tester.widget<MSXRoundedButton>(
        find.byType(MSXRoundedButton),
      );
      expect(nextButton.backgroundColor, colors.bgInversePrimary);
      expect(nextButton.textColor, colors.textInverseMain);
      expect(nextButton.borderRadius, 22);

      // 选中的选项文字颜色也为反色主文字色
      final firstOptionInkWell = find
          .descendant(
            of: questionWidgets.first,
            matching: find.byType(InkWell),
          )
          .first;
      final selectedText = tester.widget<Text>(
        find.descendant(
          of: firstOptionInkWell,
          matching: find.byType(Text),
        ),
      );
      expect(selectedText.style?.color, colors.textInverseMain);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    });

    testWidgets(
        '视频认证页提示弹窗开始录制按钮颜色与胶囊圆角：${dark ? "深色模式白底黑字" : "浅色模式黑底白字"}',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final colors = dark ? MSXColors.dark() : MSXColors.light();

      await tester.pumpWidget(_wrapWidget(
        const MSXDefaultVerificationVideoPage(verifyCode: '6789'),
        dark: dark,
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final startButtonFinder = find.widgetWithText(MSXRoundedButton, '开始录制');
      expect(startButtonFinder, findsOneWidget);
      final startButton = tester.widget<MSXRoundedButton>(startButtonFinder);
      expect(startButton.backgroundColor, colors.bgInversePrimary);
      expect(startButton.textColor, colors.textInverseMain);
      expect(startButton.borderRadius, 24);
    });
  }
}
