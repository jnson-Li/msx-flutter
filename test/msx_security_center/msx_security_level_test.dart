import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_text_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_tick_ring_painter.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 覆盖安全等级计分新增实名认证与防钓鱼码（0~6 分）及档位映射：
/// 0~2 低、3~5 中、6 高；圆环为 2/6、3/6、4/6、5/6、满格。
void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  MSXUserInfoModel buildUser({
    int? googleAuth,
    int? emailAuth,
    String? loginPwd,
    int? authLevel,
    int? userAccountLevel,
    String? antiFishingCode,
  }) {
    return MSXUserInfoModel(
      googleAuth: googleAuth,
      emailAuth: emailAuth,
      loginPwd: loginPwd,
      authLevel: authLevel,
      userAccountLevel: userAccountLevel,
      antiFishingCode: antiFishingCode,
    );
  }

  MSXUserFaConfigs buildConfigs({int ga = 0, int email = 0}) {
    final configs = MSXUserFaConfigs();
    configs.ga = MSXFaUserConfig(type: MSXSecurityFaType.ga, bind: ga);
    configs.email = MSXFaUserConfig(type: MSXSecurityFaType.email, bind: email);
    return configs;
  }

  group('securityLevel() 计入实名认证', () {
    test('四项全开为 4 分', () {
      final user =
          buildUser(googleAuth: 1, emailAuth: 1, loginPwd: '1', authLevel: 2);
      expect(user.securityLevel(), 4);
    });

    test('未实名时最多 3 分', () {
      final user =
          buildUser(googleAuth: 1, emailAuth: 1, loginPwd: '1', authLevel: 0);
      expect(user.securityLevel(), 3);
    });

    test('审核中 authLevel=1 与未认证 null 不得分', () {
      expect(
          buildUser(googleAuth: 1, emailAuth: 1, loginPwd: '1', authLevel: 1)
              .securityLevel(),
          3);
      expect(
          buildUser(googleAuth: 1, emailAuth: 1, loginPwd: '1').securityLevel(),
          3);
    });

    test('企业认证 authLevel=3 得 1 分', () {
      expect(buildUser(authLevel: 3).securityLevel(), 1);
    });

    test('全部未开启为 0 分', () {
      expect(buildUser().securityLevel(), 0);
    });

    test('防钓鱼码已设置加 1 分，空白不加分，六项全开为 6 分', () {
      expect(buildUser(antiFishingCode: 'MSX387').securityLevel(), 1);
      expect(buildUser(antiFishingCode: '   ').securityLevel(), 0);
      final fullUser = buildUser(
        googleAuth: 1,
        emailAuth: 1,
        loginPwd: '1',
        authLevel: 2,
        antiFishingCode: 'MSX387',
      );
      expect(fullUser.securityLevel(passkeySupported: true, passkeyBound: true),
          6);
    });
  });

  group('levelNum() 计入实名认证', () {
    test('主账号四项全开为 4 分', () {
      MSXUserInfoCase().setUserInfoCase = buildUser(loginPwd: '1');
      final configs = buildConfigs(ga: 1, email: 1);
      expect(configs.levelNum(hasLoginPwd: true, authLevel: 2), 4);
    });

    test('未传 hasLoginPwd 时不计登录密码', () {
      MSXUserInfoCase().setUserInfoCase = buildUser(loginPwd: '1');
      final configs = buildConfigs(ga: 1, email: 1);
      expect(configs.levelNum(authLevel: 2), 3);
    });

    test('子账号邮箱也计分，四项为 4 分', () {
      MSXUserInfoCase().setUserInfoCase =
          buildUser(loginPwd: '1', userAccountLevel: 2);
      final configs = buildConfigs(ga: 1, email: 1);
      expect(configs.levelNum(hasLoginPwd: true, authLevel: 2), 4);
    });

    test('authLevel=1 不加分', () {
      MSXUserInfoCase().setUserInfoCase = buildUser(loginPwd: '1');
      final configs = buildConfigs(ga: 1, email: 1);
      expect(configs.levelNum(hasLoginPwd: true, authLevel: 1), 3);
    });
  });

  test('通行密钥仅设备支持且绑定时加一分', () {
    final user =
        buildUser(googleAuth: 1, emailAuth: 1, loginPwd: '1', authLevel: 2);
    final configs = buildConfigs(ga: 1, email: 1);
    configs.passkey = MSXFaUserConfig(type: MSXSecurityFaType.passkey, bind: 1);
    MSXUserInfoCase().setUserInfoCase = user;
    for (final supported in [false, true]) {
      expect(
          configs.levelNum(
              hasLoginPwd: true, authLevel: 2, passkeySupported: supported),
          supported ? 5 : 4);
      expect(
          user.securityLevel(passkeySupported: supported, passkeyBound: true),
          supported ? 5 : 4);
    }
    expect(user.securityLevel(passkeySupported: true, passkeyBound: false), 4);
  });

  group('分数映射档位', () {
    test('0 和 1 为低', () {
      expect(securityLevelGrade(0), MSXSecurityLevelGrade.low);
      expect(securityLevelGrade(1), MSXSecurityLevelGrade.low);
    });

    test('2 为低，3、4、5 为中', () {
      expect(securityLevelGrade(2), MSXSecurityLevelGrade.low);
      expect(securityLevelGrade(3), MSXSecurityLevelGrade.middle);
      expect(securityLevelGrade(4), MSXSecurityLevelGrade.middle);
      expect(securityLevelGrade(5), MSXSecurityLevelGrade.middle);
    });

    test('6 为高', () {
      expect(securityLevelGrade(6), MSXSecurityLevelGrade.high);
    });
  });

  Future<TickRingPainter> pumpLevelWidget(WidgetTester tester, int current,
      {double width = 390,
      double scale = 1,
      Locale locale = const Locale('zh', 'CN'),
      bool dark = false,
      bool supported = true,
      int bound = 1,
      bool antiPhishingBound = true}) async {
    tester.view.physicalSize = Size(width, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                child: MSXSecurityLevelWidget(
          current: current,
          authLevel: 2,
          passkeySupported: supported,
          antiPhishingBound: antiPhishingBound,
          configs: buildConfigs(ga: 1, email: 1)
            ..passkey =
                MSXFaUserConfig(type: MSXSecurityFaType.passkey, bind: bound),
        ))),
      ),
    ));
    await tester.pump();
    final customPaint = tester.widget<CustomPaint>(find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is TickRingPainter,
    ));
    return customPaint.painter! as TickRingPainter;
  }

  testWidgets('低档圆环为 2/6 且显示低', (tester) async {
    final painter = await pumpLevelWidget(tester, 1);
    expect(painter.progress, 2 / 6);
    expect(find.text('低'), findsOneWidget);
  });

  testWidgets('3 分为中档，圆环 3/6', (tester) async {
    final painter = await pumpLevelWidget(tester, 3);
    expect(painter.progress, 3 / 6);
    expect(find.text('中'), findsOneWidget);
    expect(find.text('高'), findsNothing);
  });

  testWidgets('6 分为高档，圆环满格', (tester) async {
    final painter = await pumpLevelWidget(tester, 6);
    expect(painter.progress, 1.0);
    expect(find.text('高'), findsOneWidget);
  });
  testWidgets('0、2、4、5分的边界进度与颜色', (tester) async {
    for (final score in [0, 2, 4, 5]) {
      final painter = await pumpLevelWidget(tester, score);
      final context = tester.element(find.byType(MSXSecurityLevelWidget));
      expect(painter.progress, score <= 2 ? 2 / 6 : score / 6);
      expect(
          painter.activeColor,
          score <= 2
              ? context.cvColors().textError
              : context.cvColors().textWarning);
    }
  });

  testWidgets('通行密钥排在身份认证前，防钓鱼码标签按绑定状态渲染', (tester) async {
    for (final supported in [false, true]) {
      for (final bound in [0, 1]) {
        for (final antiPhishing in [false, true]) {
          await pumpLevelWidget(
            tester,
            4,
            supported: supported,
            bound: bound,
            antiPhishingBound: antiPhishing,
          );
          final context = tester.element(find.byType(MSXSecurityLevelWidget));
          final strings = Lt.of(context);
          final tags = tester
              .widgetList<Text>(find.descendant(
                  of: find.byType(Wrap), matching: find.byType(Text)))
              .toList();
          expect(
              tags[tags.length - 3].data, startsWith(strings.passkey_fido_title));
          expect(tags[tags.length - 2].data, strings.personal_verification);
          expect(tags.last.data, strings.anti_phishing_code);
          final passkey = tags[tags.length - 3];
          expect(
              passkey.style?.color,
              supported && bound == 1
                  ? context.cvColors().textSuccess
                  : context.cvColors().textSecond);
          expect(passkey.data!.contains(strings.security_passkey_unsupported),
              !supported);
          expect(
              tags.last.style?.color,
              antiPhishing
                  ? context.cvColors().textSuccess
                  : context.cvColors().textSecond);
        }
      }
    }
  });

  for (final locale in [const Locale('zh', 'CN'), const Locale('en')]) {
    for (final dark in [false, true]) {
      testWidgets('窄屏、大字体与长文案适配 $locale dark=$dark', (tester) async {
        await pumpLevelWidget(tester, 5,
            width: 320, scale: 2, locale: locale, dark: dark, supported: false);
        expect(tester.takeException(), isNull);
        final context = tester.element(find.byType(MSXSecurityLevelWidget));
        expect(find.textContaining(Lt.of(context).passkey_fido_title),
            findsOneWidget);
      });
    }
  }
}
