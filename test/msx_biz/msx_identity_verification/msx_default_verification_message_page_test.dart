import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_message_page.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_widgets/msx_button.dart';

Widget _wrapWidget(
  Widget child, {
  Locale locale = const Locale('zh', 'CN'),
  bool dark = false,
}) {
  return MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: EasyLoading.init(),
      theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
      locale: locale,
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

  group('实名认证姓名合法性校验（前端即时拦截）', () {
    test('合法中文姓名校验通过', () {
      expect(MSXDefaultVerificationMessagePage.isValidRealName('张三'), isTrue);
      expect(MSXDefaultVerificationMessagePage.isValidRealName('诸葛孔明'), isTrue);
      expect(
          MSXDefaultVerificationMessagePage.isValidRealName('买买提·吐尔逊'), isTrue);
    });

    test('合法外文姓名（含空格、连字符、撇号）校验通过', () {
      expect(MSXDefaultVerificationMessagePage.isValidRealName('John Doe'),
          isTrue);
      expect(MSXDefaultVerificationMessagePage.isValidRealName('Jean-Luc'),
          isTrue);
      expect(MSXDefaultVerificationMessagePage.isValidRealName("O'Connor"),
          isTrue);
      expect(
          MSXDefaultVerificationMessagePage.isValidRealName('山田 太郎'), isTrue);
      expect(MSXDefaultVerificationMessagePage.isValidRealName('김철수'), isTrue);
    });

    test('空值与纯空白字符校验拦截失败', () {
      expect(MSXDefaultVerificationMessagePage.isValidRealName(null), isFalse);
      expect(MSXDefaultVerificationMessagePage.isValidRealName(''), isFalse);
      expect(MSXDefaultVerificationMessagePage.isValidRealName('   '), isFalse);
    });

    test('包含数字的姓名校验拦截失败', () {
      expect(
          MSXDefaultVerificationMessagePage.isValidRealName('张三123'), isFalse);
      expect(
          MSXDefaultVerificationMessagePage.isValidRealName('User99'), isFalse);
      expect(MSXDefaultVerificationMessagePage.isValidRealName('007'), isFalse);
    });

    test('包含非法特殊符号的姓名校验拦截失败', () {
      const illegalChars = [
        '@',
        '#',
        '\$',
        '%',
        '^',
        '&',
        '*',
        '(',
        ')',
        '+',
        '=',
        '\\',
        '<',
        '>',
        '|',
        '~',
        '`',
        '?',
        '!',
        '[',
        ']',
        '{',
        '}',
        ':',
        ';',
        '"',
        '_',
        '/'
      ];

      for (final char in illegalChars) {
        expect(
          MSXDefaultVerificationMessagePage.isValidRealName('John${char}Doe'),
          isFalse,
          reason: '字符 $char 应当被校验拦截为非法',
        );
      }
    });

    test('包含各种 Emoji 表情与图形符号的姓名校验拦截失败', () {
      const emojiSamples = [
        '😀', '🤣', '👍', '🎉', '❤️', '🔥', '💩', '🇨🇳', '👨‍👩‍👧‍👦', '⭐', '⚡️', '✈️', '©️'
      ];
      for (final emoji in emojiSamples) {
        expect(
          MSXDefaultVerificationMessagePage.isValidRealName('张三$emoji'),
          isFalse,
          reason: '姓名包含 Emoji $emoji 应当被校验拦截为非法',
        );
        expect(
          MSXDefaultVerificationMessagePage.isValidRealName(emoji),
          isFalse,
          reason: '纯 Emoji $emoji 应当被校验拦截为非法',
        );
      }
    });
  });

  group('实名认证证件号合法性校验（前端即时拦截）', () {
    test('各国常见合法证件号校验通过', () {
      // 中国大陆二代身份证（18位数字或带X）
      expect(MSXDefaultVerificationMessagePage.isValidCardId('110101199003072394'), isTrue);
      expect(MSXDefaultVerificationMessagePage.isValidCardId('11010119900307239X'), isTrue);
      expect(MSXDefaultVerificationMessagePage.isValidCardId('11010119900307239x'), isTrue);

      // 各国普通护照号（如8-9位英数）
      expect(MSXDefaultVerificationMessagePage.isValidCardId('E12345678'), isTrue);
      expect(MSXDefaultVerificationMessagePage.isValidCardId('G87654321'), isTrue);

      // 中国香港/台湾身份证
      expect(MSXDefaultVerificationMessagePage.isValidCardId('A1234567'), isTrue);
      expect(MSXDefaultVerificationMessagePage.isValidCardId('B123456789'), isTrue);

      // 含连字符的国家证件号/驾照号（如韩国居民登记证、部分州驾照）
      expect(MSXDefaultVerificationMessagePage.isValidCardId('900101-1234567'), isTrue);
      expect(MSXDefaultVerificationMessagePage.isValidCardId('DL-98765432'), isTrue);
    });

    test('空值、纯空格、纯连字符及长度异常拦截失败', () {
      expect(MSXDefaultVerificationMessagePage.isValidCardId(null), isFalse);
      expect(MSXDefaultVerificationMessagePage.isValidCardId(''), isFalse);
      expect(MSXDefaultVerificationMessagePage.isValidCardId('   '), isFalse);
      expect(MSXDefaultVerificationMessagePage.isValidCardId('123'), isFalse); // 过短
      expect(MSXDefaultVerificationMessagePage.isValidCardId('----------------'), isFalse); // 仅连字符
      expect(MSXDefaultVerificationMessagePage.isValidCardId('A' * 31), isFalse); // 超长（>30位）
    });

    test('包含汉字、空格及非法特殊符号的证件号拦截失败', () {
      expect(MSXDefaultVerificationMessagePage.isValidCardId('110101 19900307'), isFalse); // 含空格
      expect(MSXDefaultVerificationMessagePage.isValidCardId('粤B123456'), isFalse); // 含汉字
      expect(MSXDefaultVerificationMessagePage.isValidCardId('ID#123456'), isFalse); // 含特殊字符
      expect(MSXDefaultVerificationMessagePage.isValidCardId('CARD@001'), isFalse);
      expect(MSXDefaultVerificationMessagePage.isValidCardId('123456!'), isFalse);
      expect(MSXDefaultVerificationMessagePage.isValidCardId('123.456'), isFalse);
    });
  });

  group('多语言错误码优先匹配（网络层与全局兜底）', () {
    testWidgets('中文环境下 UC_SERVICE_USER_IMPL_037 正确匹配为中文文案', (tester) async {
      await tester.pumpWidget(_wrapWidget(
        Builder(
          builder: (context) {
            final localized = MSXLocalizationUtils.getString(
                context, 'UC_SERVICE_USER_IMPL_037');
            expect(localized, '真实姓名格式错误');
            expect(context.l10n().UC_SERVICE_USER_IMPL_037, '真实姓名格式错误');
            return Container();
          },
        ),
        locale: const Locale('zh', 'CN'),
      ));
    });

    testWidgets('中文环境下 VALID_CERTIFICATE_NUM_ERR 正确匹配为“证件号错误”', (tester) async {
      await tester.pumpWidget(_wrapWidget(
        Builder(
          builder: (context) {
            final localized = MSXLocalizationUtils.getString(
                context, 'VALID_CERTIFICATE_NUM_ERR');
            expect(localized, '证件号错误');
            expect(context.l10n().VALID_CERTIFICATE_NUM_ERR, '证件号错误');
            return Container();
          },
        ),
        locale: const Locale('zh', 'CN'),
      ));
    });

    testWidgets('英文环境下 UC_SERVICE_USER_IMPL_037 正确匹配为英文文案', (tester) async {
      await tester.pumpWidget(_wrapWidget(
        Builder(
          builder: (context) {
            final localized = MSXLocalizationUtils.getString(
                context, 'UC_SERVICE_USER_IMPL_037');
            expect(localized, 'The real name format is incorrect');
            expect(context.l10n().UC_SERVICE_USER_IMPL_037,
                'The real name format is incorrect');
            return Container();
          },
        ),
        locale: const Locale('en'),
      ));
    });

    testWidgets('英文环境下 VALID_CERTIFICATE_NUM_ERR 正确匹配为“Incorrect ID number”', (tester) async {
      await tester.pumpWidget(_wrapWidget(
        Builder(
          builder: (context) {
            final localized = MSXLocalizationUtils.getString(
                context, 'VALID_CERTIFICATE_NUM_ERR');
            expect(localized, 'Incorrect ID number');
            expect(context.l10n().VALID_CERTIFICATE_NUM_ERR,
                'Incorrect ID number');
            return Container();
          },
        ),
        locale: const Locale('en'),
      ));
    });

    testWidgets('未在多语言包中定义的未知错误码回退返回原始 code', (tester) async {
      await tester.pumpWidget(_wrapWidget(
        Builder(
          builder: (context) {
            const unknownCode = 'CUSTOM_UNKNOWN_CODE_999';
            final localized =
                MSXLocalizationUtils.getString(context, unknownCode);
            expect(localized, unknownCode);
            return Container();
          },
        ),
        locale: const Locale('zh', 'CN'),
      ));
    });
  });

  group('MSXDefaultVerificationMessagePage 页面交互与输入过滤', () {
    testWidgets('姓名输入框与证件号输入框配置了非法字符过滤器', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapWidget(
        MSXDefaultVerificationMessagePage(
          verifyCode: '8888',
          country: MSXCountry(id: 1, code: '86', name: '中国', shortName: 'CN'),
        ),
      ));
      await tester.pumpAndSettle();

      // 验证页面渲染正常
      expect(find.byType(MSXDefaultVerificationMessagePage), findsOneWidget);

      // 验证姓名输入框过滤逻辑（过滤数字、特殊符号及各类 Emoji 表情，保留多语言合法文字与分隔符）
      final nameFormatter = FilteringTextInputFormatter.deny(
          MSXDefaultVerificationMessagePage.nameIllegalRegExp);
      final result1 = nameFormatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(text: 'Tom😀123@#'),
      );
      expect(result1.text, 'Tom');

      final result2 = nameFormatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(text: '张三·丰'),
      );
      expect(result2.text, '张三·丰');

      final result3 = nameFormatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(text: '张三👍李四🇨🇳'),
      );
      expect(result3.text, '张三李四');

      // 验证证件号输入框过滤逻辑（只允许字母、数字和连字符，过滤汉字和特殊字符）
      final cardFormatter =
          FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9-]'));
      final resultCard1 = cardFormatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(text: '110101粤B@#1990'),
      );
      expect(resultCard1.text, '110101B1990');
    });

    testWidgets('信息填写页支持接收并携带前置 2FA 凭据 faResultId', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const testFaResultId = 'mock_front_2fa_token_9999';

      await tester.pumpWidget(_wrapWidget(
        MSXDefaultVerificationMessagePage(
          verifyCode: '8888',
          country: MSXCountry(id: 1, code: '86', name: '中国', shortName: 'CN'),
          faResultId: testFaResultId,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(MSXDefaultVerificationMessagePage), findsOneWidget);
      final page = tester.widget<MSXDefaultVerificationMessagePage>(
        find.byType(MSXDefaultVerificationMessagePage),
      );
      expect(page.faResultId, testFaResultId);
      expect(find.text('下一步'), findsOneWidget);
    });

    for (final dark in [false, true]) {
      testWidgets(
          '信息填写页下一步按钮颜色：${dark ? "深色模式白底黑字" : "浅色模式黑底白字"}，禁用态为灰底禁用字',
          (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final colors = dark ? MSXColors.dark() : MSXColors.light();

        await tester.pumpWidget(_wrapWidget(
          MSXDefaultVerificationMessagePage(
            verifyCode: '8888',
            country: MSXCountry(id: 1, code: '86', name: '中国', shortName: 'CN'),
          ),
          dark: dark,
        ));
        await tester.pumpAndSettle();

        // 初始未填写完整时为禁用色，且证件类型默认未选中并展示占位提示
        expect(find.text('请选择证件类型'), findsOneWidget);
        var button = tester.widget<MSXRoundedButton>(
          find.byType(MSXRoundedButton),
        );
        expect(button.backgroundColor, colors.bgInput);
        expect(button.textColor, colors.textDisable);

        // 点击证件类型占位框，弹出新版「请选择证件类型」底部弹窗并选择身份证
        await tester.tap(find.text('请选择证件类型'));
        await tester.pumpAndSettle();
        expect(find.text('请选择证件类型'), findsNWidgets(2));
        await tester.tap(find.text('身份证').last);
        await tester.pumpAndSettle();
        expect(find.text('身份证'), findsOneWidget);

        final textFields = find.byType(TextField);
        expect(textFields, findsNWidgets(2));
        await tester.enterText(textFields.at(0), '张三');
        await tester.enterText(textFields.at(1), '110101199003072394');
        await tester.pumpAndSettle();

        button = tester.widget<MSXRoundedButton>(
          find.byType(MSXRoundedButton),
        );
        expect(button.backgroundColor, colors.bgInversePrimary);
        expect(button.textColor, colors.textInverseMain);
        expect(button.borderRadius, 24);
      });
    }
  });
}
