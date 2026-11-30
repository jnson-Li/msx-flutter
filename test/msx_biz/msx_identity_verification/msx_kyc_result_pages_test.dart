import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_identity_verification_main_v2_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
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
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
    final oldUser = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = oldUser);
    MSXUserInfoCase().setUserInfoCase = null;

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

  group('工具函数：证件号脱敏与出生日期格式化', () {
    test('maskKycCardId 按前3后4脱敏，短串与空串兜底正确', () {
      expect(maskKycCardId('130123199103192345'), '130***********2345');
      expect(maskKycCardId('12345678'), '123*5678');
      expect(maskKycCardId('123456'), '1****6');
      expect(maskKycCardId('123'), '***');
      expect(maskKycCardId(''), '-');
      expect(maskKycCardId(null), '-');
    });

    test('formatKycBirthday 兼容秒/毫秒时间戳，空或无效返回 -', () {
      expect(formatKycBirthday(null), '-');
      expect(formatKycBirthday(0), '-');
      expect(formatKycBirthday(-1), '-');
      final targetMs = DateTime(1991, 3, 19).millisecondsSinceEpoch;
      expect(formatKycBirthday(targetMs), '1991-03-19');
      expect(formatKycBirthday(targetMs ~/ 1000), '1991-03-19');
    });
  });

  group('身份认证结果页面（审核中 / 认证失败 / 已认证，浅色与深色模式）', () {
    for (final dark in [false, true]) {
      final modeLabel = dark ? '深色模式' : '浅色模式';

      testWidgets('审核中状态展示新版标题与预计天数（$modeLabel）', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _wrapWidget(const MSXInReviewWidget(), dark: dark),
        );
        await tester.pumpAndSettle();

        expect(find.text('审核中'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is RichText && w.text.toPlainText() == '请耐心等待预计 1-2 天完成审核',
          ),
          findsOneWidget,
        );
      });

      testWidgets('认证失败状态支持重试按钮、原因前缀与 2 天内文案（$modeLabel）', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final colors = dark ? MSXColors.dark() : MSXColors.light();
        var retried = 0;

        await tester.pumpWidget(
          _wrapWidget(
            MSXUnApprovedWidget(
              MSXUserAuthStatus.unapprovedAndRetry,
              '123',
              () => retried++,
            ),
            dark: dark,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('认证失败'), findsOneWidget);
        expect(find.text('未通过审核的原因：123'), findsOneWidget);
        expect(find.text('审核时间：2天内'), findsOneWidget);
        final btn =
            tester.widget<MSXCommonButton>(find.byType(MSXCommonButton));
        expect(btn.enableBackgroundColor, colors.bgInversePrimary);
        expect(btn.enableTextColor, colors.textInverseMain);

        await tester.tap(find.text('重新认证'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(retried, 1);

        // unapprovedAndEnd 不展示底部按钮与 2 天内提示
        await tester.pumpWidget(
          _wrapWidget(
            MSXUnApprovedWidget(
              MSXUserAuthStatus.unapprovedAndEnd,
              '多次不通过',
              null,
            ),
            dark: dark,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('未通过审核的原因：多次不通过'), findsOneWidget);
        expect(find.text('重新认证'), findsNothing);
        expect(find.text('审核时间：2天内'), findsNothing);
      });

      testWidgets('已认证页展示用户信息、UID复制、6项绿勾权益、脱敏切换与空生日占位（$modeLabel）',
          (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final birthdayMs = DateTime(1991, 3, 19).millisecondsSinceEpoch;
        final user = MSXUserInfoModel(
          userAccountLevel: 1,
          userId: 3276242157,
          email: 'eaz***pu@gmail.com',
        );
        final authInfo = MSXUserAuthInfoVo.fromJson({
          'realName': '张三三',
          'cardId': '130123199103192345',
          'birthday': birthdayMs,
          'countryCode': 'CN',
        }, '中国大陆');

        await tester.pumpWidget(
          _wrapWidget(
            MSXApprovedWidget(userAuthInfo: authInfo, userInfo: user),
            dark: dark,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hi, eaz***pu@gmail.com'), findsOneWidget);
        expect(find.text('UID: 3276242157'), findsOneWidget);
        expect(find.text('已认证'), findsOneWidget);
        expect(find.text('认证后权益'), findsOneWidget);
        expect(find.text('个人信息'), findsOneWidget);
        expect(find.text('张三三'), findsOneWidget);
        expect(find.text('中国大陆'), findsOneWidget);
        expect(find.text('130***********2345'), findsOneWidget);
        expect(find.text('1991-03-19'), findsOneWidget);

        // 点击小眼睛切换显示完整证件号
        await tester.tap(find.byKey(const Key('kyc_card_id_eye_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('130123199103192345'), findsOneWidget);

        // 出生日期为空时显示 '-'
        final noBirthInfo = MSXUserAuthInfoVo.fromJson({
          'realName': '张三三',
          'cardId': '130123199103192345',
          'countryCode': 'CN',
        }, '中国大陆');
        await tester.pumpWidget(
          _wrapWidget(
            MSXApprovedWidget(userAuthInfo: noBirthInfo, userInfo: user),
            dark: dark,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('-'), findsOneWidget);

        final allowedIcons = tester
            .widgetList<SvgPicture>(find.byType(SvgPicture))
            .where((w) =>
                w.bytesLoader is SvgAssetLoader &&
                (w.bytesLoader as SvgAssetLoader).assetName ==
                    'assets/images/icon/kyc_benefit_allowed.svg');
        expect(allowedIcons.length, 6);
      });
    }
  });
}
