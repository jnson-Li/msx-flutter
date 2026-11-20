import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_recharge_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_recharge_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_action_buttons_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:pinput/pinput.dart';
import 'support/msx_xcard_test_support.dart';

void main() {
  late MSXChannelConfigModel? previousConfig;

  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.reset();
    previousConfig = Global.channelConfigModel;
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideTransfer: false),
    );
  });

  tearDown(() {
    Global.channelConfigModel = previousConfig;
    Get.reset();
  });

  testWidgets('XCard 余额不足时去划转默认从币币现货转入资金账户',
      (tester) async {
    final previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-xcard-login');
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previousUser);
    final previousNavigatorKey = Global.navigatorKey;
    Global.navigatorKey = GlobalKey<NavigatorState>();
    addTearDown(() => Global.navigatorKey = previousNavigatorKey);

    Map<String, String>? transferParams;
    final repository = FakeXCardRepository();
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => showXCardRechargeDialog(
                context,
                'CARD_NO_1210',
                repository: repository,
              ),
              child: const Text('打开充卡'),
            ),
          ),
        ),
        GoRoute(
          path: MSXRouterManifest.transferMainPath,
          builder: (_, state) {
            transferParams = state.queryParams;
            return const Scaffold(body: Text('内部划转'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(
      routerConfig: router,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('打开充卡'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('xcard_recharge_amount_field')),
      '7000',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('xcard_recharge_go_transfer_btn')));
    await tester.pumpAndSettle();

    expect(find.text('内部划转'), findsOneWidget);
    expect(find.byKey(const Key('xcard_recharge_amount_field')), findsNothing);
    expect(transferParams, containsPair('fromAccount', 'SPOT'));
    expect(transferParams, containsPair('toAccount', 'FUND'));
    expect(transferParams, containsPair('currencyName', 'usdt'));
  });

  group('MSXXCardActionButtonsWidget - 充卡金刚位点击唤起测试', () {
    testWidgets('当卡片列表返回 snake_case 的 card_no 时，点击充卡金刚位能正常弹出充卡弹窗',
        (tester) async {
      final fakeRepo = FakeXCardRepository();
      final ctrl = Get.put(MSXXcardController(repository: fakeRepo));
      // 模拟接口返回的卡片列表（仅含 card_no，不含驼峰 cardNo）
      ctrl.cardList.assignAll([
        {
          'id': 1,
          'card_no': 'CARD_NO_1210',
          'cardNumber': '409636******1210',
          'status': 'normal',
          'amount': '272',
        }
      ]);
      ctrl.activeCardIndex.value = 0;

      await tester.pumpWidget(
        buildXCardTestApp(const MSXXCardActionButtonsWidget()),
      );
      await tester.pumpAndSettle();

      // 点击“充卡”金刚位按钮
      expect(find.text('充卡'), findsOneWidget);
      await tester.tap(find.text('充卡'));
      await tester.pumpAndSettle();

      // 验证充卡弹窗成功弹出且注册了 MSXXCardRechargeController
      expect(Get.isRegistered<MSXXCardRechargeController>(), isTrue);
      final rechargeCtrl = Get.find<MSXXCardRechargeController>();
      expect(rechargeCtrl.cardNo, 'CARD_NO_1210');
      expect(find.byKey(const Key('xcard_recharge_close_btn')), findsOneWidget);
    });

    testWidgets(
        '绑卡、充卡、全球速汇三个金刚位统一使用灰色圆形背景，并支持浅色 / 深色双主题动态切换（不依赖 Get.isDarkMode）',
        (tester) async {
      final fakeRepo = FakeXCardRepository();
      final ctrl = Get.put(MSXXcardController(repository: fakeRepo));
      ctrl.cardList.assignAll([
        {
          'id': 1,
          'card_no': 'CARD_NO_1210',
          'cardNumber': '409636******1210',
          'status': 'normal',
          'amount': '272',
        }
      ]);

      Widget buildThemedActionButtons({required bool isDark}) {
        final appTheme =
            isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light();
        return MSXAppTheme(
          theme: appTheme,
          child: MaterialApp(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            theme: isDark ? MSXJCThemeData.dark : MSXJCThemeData.light,
            home: const Scaffold(
              body: MSXXCardActionButtonsWidget(),
            ),
          ),
        );
      }

      void expectActionButtonsTheme(MSXColors expected) {
        final actionKeys = <Key>[
          MSXXCardActionButtonsWidget.bindCardActionKey,
          MSXXCardActionButtonsWidget.rechargeCardActionKey,
          MSXXCardActionButtonsWidget.globalTransferActionKey,
        ];

        for (final key in actionKeys) {
          final itemFinder = find.byKey(key);
          expect(itemFinder, findsOneWidget);

          final circleContainer = tester.widget<Container>(
            find.descendant(of: itemFinder, matching: find.byType(Container)),
          );
          final decoration = circleContainer.decoration as BoxDecoration;
          expect(decoration.shape, BoxShape.circle);
          expect(decoration.color, expected.container);

          final svg = tester.widget<SvgPicture>(
            find.descendant(of: itemFinder, matching: find.byType(SvgPicture)),
          );
          expect(
            svg.colorFilter,
            ColorFilter.mode(expected.textFirst, BlendMode.srcIn),
          );

          final label = tester.widget<Text>(
            find.descendant(of: itemFinder, matching: find.byType(Text)),
          );
          expect(label.style?.color, expected.textFirst);
        }
      }

      // 1. 浅色模式：三个金刚位均为浅灰圆形背景（#F2F4F6）+ 深色图标与文字
      await tester.pumpWidget(buildThemedActionButtons(isDark: false));
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expect(MSXColors.light().container, const Color(0xFFF2F4F6));
      expectActionButtonsTheme(MSXColors.light());

      // 2. 动态切换深色模式（Get.isDarkMode 仍为 false）：三个金刚位均切为深灰圆形背景（#2B2E33）+ 浅色图标与文字
      await tester.pumpWidget(buildThemedActionButtons(isDark: true));
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expect(MSXColors.dark().container, const Color(0xFF2B2E33));
      expectActionButtonsTheme(MSXColors.dark());

      // 3. 未挂载 MSXAppTheme 时仅凭 ThemeData.dark() 也能回退到深灰背景
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          theme: ThemeData.dark(),
          home: const Scaffold(
            body: MSXXCardActionButtonsWidget(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expectActionButtonsTheme(MSXColors.dark());
    });
  });

  group('MSXXCardRechargeDialog & MSXXCardVerifyDialog - 设计图 01~07 全状态测试', () {
    testWidgets(
        '状态 01(未填写) -> 02(正在输入) -> 05(低于最小金额) -> 04(余额不足) -> 03(已输入) -> 07(谷歌验证码提交)',
        (tester) async {
      final fakeRepo = FakeXCardRepository();
      bool rechargeSuccessCalled = false;

      await tester.pumpWidget(
        buildXCardTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_recharge_btn'),
              onPressed: () {
                showXCardRechargeDialog(
                  context,
                  'CARD_NO_1210',
                  initialCardNumber: '4096361234561210',
                  repository: fakeRepo,
                  onSuccess: () {
                    rechargeSuccessCalled = true;
                  },
                );
              },
              child: const Text('打开充卡'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_recharge_btn')));
      await tester.pumpAndSettle();

      // 1. 验证状态 01（金额未填写）：标题、余额、掩码卡号、限额范围、4项明细及禁用态“充卡 $0”按钮
      expect(find.text('充卡'), findsOneWidget);
      expect(find.text('资金账户余额'), findsOneWidget);
      expect(find.text('\$6675.64'), findsOneWidget);
      expect(find.text('所属卡号'), findsOneWidget);
      expect(find.text('409636******1210'), findsOneWidget);
      expect(find.text('请输入充值金额'), findsOneWidget);
      expect(find.text('USDT'), findsOneWidget);
      expect(find.text('全部'), findsOneWidget);
      expect(find.text('充值金额范围 : \$10 - 1000000'), findsOneWidget);
      expect(find.text('充值明细'), findsOneWidget);
      expect(find.text('\$0（费率 0%）'), findsOneWidget);
      expect(find.text('预计到账金额'), findsOneWidget);
      expect(find.text('费用合计'), findsOneWidget);
      expect(find.text('充卡 \$0'), findsOneWidget);

      final ctrl = Get.find<MSXXCardRechargeController>();
      expect(ctrl.canConfirm, isFalse);

      // 2. 验证状态 02（正在输入）：聚焦并输入 "10"，出现清除按钮 ×，底部按钮变为“充卡 $10”
      final amountField = find.byKey(const Key('xcard_recharge_amount_field'));
      await tester.tap(amountField);
      await tester.enterText(amountField, '10');
      await tester.pumpAndSettle();

      expect(ctrl.isAmountFocused.value, isTrue);
      expect(find.byKey(const Key('xcard_recharge_clear_btn')), findsOneWidget);
      expect(find.text('充卡 \$10'), findsOneWidget);
      expect(ctrl.canConfirm, isTrue);

      // 点击清除按钮 × 清空输入
      await tester.tap(find.byKey(const Key('xcard_recharge_clear_btn')));
      await tester.pumpAndSettle();
      expect(ctrl.amount.value, isEmpty);
      expect(find.text('充卡 \$0'), findsOneWidget);

      // 3. 验证状态 05（低于最小金额）：输入 "1"，提示“充值金额不能小于最小充值金额 10 USDT”
      await tester.enterText(amountField, '1');
      await tester.pumpAndSettle();

      expect(find.text('充值金额不能小于最小充值金额 10 USDT'), findsOneWidget);
      expect(find.byKey(const Key('xcard_recharge_go_transfer_btn')),
          findsNothing);
      expect(find.text('充卡 \$1'), findsOneWidget);
      expect(ctrl.canConfirm, isFalse);

      // 4. 验证状态 04（余额不足）：显示内部划转入口，充卡保持禁用。
      await tester.enterText(amountField, '7000');
      await tester.pumpAndSettle();

      expect(find.text('资金账户余额不足，请前往钱包划转'), findsOneWidget);
      expect(find.byKey(const Key('xcard_recharge_go_transfer_btn')),
          findsOneWidget);
      expect(find.text('去划转'), findsOneWidget);
      expect(find.text('充卡 \$7000'), findsOneWidget);
      expect(ctrl.canConfirm, isFalse);

      // 5. 验证状态 03（已输入 100）：收起焦点后无报错，显示 $100 明细与“充卡 $100”可点击按钮
      await tester.enterText(amountField, '100');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      expect(ctrl.amountError.value, isNull);
      expect(ctrl.canConfirm, isTrue);
      expect(find.text('充卡 \$100'), findsOneWidget);

      // 6. 验证状态 07（点击充卡按钮唤起谷歌验证码弹窗并完成提交）
      await tester.tap(find.byKey(const Key('xcard_recharge_submit_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(MSXXCardVerifyDialog), findsOneWidget);
      expect(find.text('谷歌验证码'), findsOneWidget);
      expect(find.text('请输入谷歌验证器中的6位验证码以完成安全验证。'), findsOneWidget);
      expect(find.byKey(const Key('xcard_verify_cancel_btn')), findsOneWidget);
      expect(find.byKey(const Key('xcard_verify_confirm_btn')), findsOneWidget);

      // 输入 6 位谷歌验证码并点击确认
      await tester.enterText(
          find.byKey(const Key('xcard_verify_pinput')), '123456');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(fakeRepo.last2FaBizType, '21');
      expect(fakeRepo.last2FaCodeType, 'USER_2011');
      expect(fakeRepo.last2FaVerifiedCode, '123456');
      expect(fakeRepo.lastSubmitRechargeParams, {
        'cardNo': 'CARD_NO_1210',
        'amt': '100',
        'twoFACode': 'fa_res_test_00000000000000123456',
      });
      expect(rechargeSuccessCalled, isTrue);
    });

    testWidgets('点击“全部”按钮自动填入向下截断 2 位小数的可用余额', (tester) async {
      final fakeRepo = FakeXCardRepository();
      final ctrl = MSXXCardRechargeController(
        cardNo: 'CARD_NO_1210',
        repository: fakeRepo,
      );
      ctrl.onInit();
      await tester.pumpWidget(
        buildXCardTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ctrl.handleUseAll(context),
              child: const Text('全部'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('全部'));
      await tester.pumpAndSettle();

      expect(ctrl.amount.value, '6675.64');
      expect(ctrl.chargeAmount, Decimal.parse('6675.64'));
      expect(ctrl.canConfirm, isTrue);
      ctrl.onClose();
    });
  });

  group('MSXXCardVerifyDialog - 未绑定谷歌身份验证器引导弹窗测试（方案 B）', () {
    testWidgets('当用户未绑定谷歌身份验证器时，展示“设置身份验证器App”引导弹窗并支持取消或确认跳转绑定',
        (tester) async {
      bool navigateToBindCalled = false;
      bool verifyConfirmCalled = false;

      await tester.pumpWidget(
        buildXCardTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_verify_dialog_btn'),
              onPressed: () {
                final verifyKey = GlobalKey<MSXXCardVerifyDialogState>();
                showXCardVerifyDialog(
                  context,
                  dialogKey: verifyKey,
                  title: '查看敏感信息',
                  subtitle: '请输入谷歌验证码以查看卡号和CVV。',
                  isGoogleBound: false,
                  onNavigateToBindGoogle: () {
                    navigateToBindCalled = true;
                  },
                  onConfirm: (_) {
                    verifyConfirmCalled = true;
                  },
                );
              },
              child: const Text('打开验证弹窗'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 打开弹窗：应展示“设置身份验证器App”引导文案，不展示 6 位验证码输入框
      await tester.tap(find.byKey(const Key('open_verify_dialog_btn')));
      await tester.pumpAndSettle();

      expect(find.text('设置身份验证器App'), findsOneWidget);
      expect(find.text('此操作需要先绑定身份验证器App，是否前往绑定身份验证器App'), findsOneWidget);
      expect(find.byKey(const Key('xcard_verify_pinput')), findsNothing);
      expect(
          find.byKey(const Key('xcard_bind_2fa_cancel_btn')), findsOneWidget);
      expect(
          find.byKey(const Key('xcard_bind_2fa_confirm_btn')), findsOneWidget);

      // 2. 点击“取消”按钮：关闭弹窗且不触发跳转
      await tester.tap(find.byKey(const Key('xcard_bind_2fa_cancel_btn')));
      await tester.pumpAndSettle();
      expect(find.text('设置身份验证器App'), findsNothing);
      expect(navigateToBindCalled, isFalse);

      // 3. 再次打开弹窗并点击“确认”按钮：关闭弹窗并触发前往安全中心绑定回调
      await tester.tap(find.byKey(const Key('open_verify_dialog_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('xcard_bind_2fa_confirm_btn')));
      await tester.pumpAndSettle();

      expect(find.text('设置身份验证器App'), findsNothing);
      expect(navigateToBindCalled, isTrue);
      expect(verifyConfirmCalled, isFalse);
    });
  });

  group('充卡弹窗与查看敏感信息弹框 - 浅色 / 深色双主题动态适配测试', () {
    testWidgets(
        '充卡弹窗中的充值金额输入框、清除按钮、分割线与全部/提交按钮支持浅色与深色动态切换（不依赖 Get.isDarkMode）',
        (tester) async {
      final fakeRepo = FakeXCardRepository();
      final isDarkNotifier = ValueNotifier<bool>(false);
      addTearDown(isDarkNotifier.dispose);

      await tester.pumpWidget(
        ValueListenableBuilder<bool>(
          valueListenable: isDarkNotifier,
          builder: (_, isDark, __) {
            final appTheme =
                isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light();
            return MSXAppTheme(
              theme: appTheme,
              child: MaterialApp(
                locale: const Locale('zh', 'CN'),
                localizationsDelegates: Lt.localizationsDelegates,
                supportedLocales: Lt.supportedLocales,
                theme: isDark ? MSXJCThemeData.dark : MSXJCThemeData.light,
                home: Scaffold(
                  body: Builder(
                    builder: (context) => ElevatedButton(
                      key: const Key('open_themed_recharge_btn'),
                      onPressed: () {
                        showXCardRechargeDialog(
                          context,
                          'CARD_NO_1210',
                          initialCardNumber: '4096361234561210',
                          repository: fakeRepo,
                        );
                      },
                      child: const Text('打开充卡'),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_themed_recharge_btn')));
      await tester.pumpAndSettle();

      // 1. 浅色模式初始态（未输入禁用态）
      expect(Get.isDarkMode, isFalse);
      final lightColors = MSXColors.light();
      final darkColors = MSXColors.dark();

      Container sheetContainer() => tester.widget<Container>(
            find.byKey(const Key('xcard_recharge_sheet_container')),
          );
      Container inputContainer() => tester.widget<Container>(
            find.byKey(const Key('xcard_recharge_input_container')),
          );
      TextField amountTextField() => tester.widget<TextField>(
            find.byKey(const Key('xcard_recharge_amount_field')),
          );
      Container dividerContainer() => tester.widget<Container>(
            find.byKey(const Key('xcard_recharge_input_divider')),
          );
      Text useAllText() => tester.widget<Text>(
            find.descendant(
              of: find.byKey(const Key('xcard_recharge_use_all_btn')),
              matching: find.byType(Text),
            ),
          );
      Container submitBtnContainer() => tester.widget<Container>(
            find.descendant(
              of: find.byKey(const Key('xcard_recharge_submit_btn')),
              matching: find.byType(Container),
            ),
          );
      Text submitBtnText() => tester.widget<Text>(
            find.descendant(
              of: find.byKey(const Key('xcard_recharge_submit_btn')),
              matching: find.byType(Text),
            ),
          );

      expect(
        (sheetContainer().decoration as BoxDecoration).color,
        lightColors.bgFirst,
      );
      expect(
        (inputContainer().decoration as BoxDecoration).color,
        const Color(0xFFF2F4F6),
      );
      expect(amountTextField().style?.color, lightColors.textFirst);
      expect(amountTextField().cursorColor, const Color(0xFF95CD21));
      expect(dividerContainer().color, const Color(0xFFD7DADF));
      expect(useAllText().style?.color, const Color(0xFF7AA61E));
      expect(
        (submitBtnContainer().decoration as BoxDecoration).color,
        const Color(0xFFF2F4F6),
      );
      expect(submitBtnText().style?.color, const Color(0xFF9EA4AF));

      // 聚焦并输入有效金额 "20"：校验浅色聚焦边框、清除按钮与可提交按钮样式
      final amountFieldFinder =
          find.byKey(const Key('xcard_recharge_amount_field'));
      await tester.tap(amountFieldFinder);
      await tester.enterText(amountFieldFinder, '20');
      await tester.pumpAndSettle();

      expect(
        ((inputContainer().decoration as BoxDecoration).border as Border)
            .top
            .color,
        lightColors.borderInput,
      );
      final lightClearBox = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('xcard_recharge_clear_btn')),
          matching: find.byType(Container),
        ),
      );
      expect(
        (lightClearBox.decoration as BoxDecoration).color,
        const Color(0xFF9EA4AF),
      );
      expect(
        (submitBtnContainer().decoration as BoxDecoration).color,
        lightColors.textFirst,
      );
      expect(submitBtnText().style?.color, lightColors.bgFirst);

      // 2. 弹窗保持打开时动态切换至深色模式（Get.isDarkMode 仍为 false）
      isDarkNotifier.value = true;
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);

      expect(
        (sheetContainer().decoration as BoxDecoration).color,
        darkColors.bgFirst,
      );
      expect(
        (inputContainer().decoration as BoxDecoration).color,
        const Color(0xFF2B2E33),
      );
      expect(amountTextField().style?.color, darkColors.textFirst);
      expect(amountTextField().cursorColor, const Color(0xFFBCFF2F));
      expect(
        ((inputContainer().decoration as BoxDecoration).border as Border)
            .top
            .color,
        darkColors.borderInput,
      );
      final darkClearBox = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('xcard_recharge_clear_btn')),
          matching: find.byType(Container),
        ),
      );
      expect(
        (darkClearBox.decoration as BoxDecoration).color,
        const Color(0xFF535963),
      );
      expect(dividerContainer().color, const Color(0xFF3C4047));
      expect(useAllText().style?.color, const Color(0xFFBCFF2F));
      expect(
        (submitBtnContainer().decoration as BoxDecoration).color,
        darkColors.textFirst,
      );
      expect(submitBtnText().style?.color, darkColors.bgFirst);

      // 3. 深色模式下输入低于最小金额 "1"：校验错误红框与深色禁用态主按钮
      await tester.enterText(amountFieldFinder, '1');
      await tester.pumpAndSettle();
      expect(
        ((inputContainer().decoration as BoxDecoration).border as Border)
            .top
            .color,
        darkColors.textError,
      );
      expect(
        (submitBtnContainer().decoration as BoxDecoration).color,
        const Color(0xFF2B2E33),
      );
      expect(submitBtnText().style?.color, const Color(0xFF5C626E));
    });

    testWidgets(
        '查看敏感信息弹框中的6位验证码输入框与取消/确认按钮支持浅色与深色动态切换（含未绑GA视图与 ThemeData.dark 回退）',
        (tester) async {
      final isDarkNotifier = ValueNotifier<bool>(false);
      addTearDown(isDarkNotifier.dispose);

      await tester.pumpWidget(
        ValueListenableBuilder<bool>(
          valueListenable: isDarkNotifier,
          builder: (_, isDark, __) {
            final appTheme =
                isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light();
            return MSXAppTheme(
              theme: appTheme,
              child: MaterialApp(
                locale: const Locale('zh', 'CN'),
                localizationsDelegates: Lt.localizationsDelegates,
                supportedLocales: Lt.supportedLocales,
                theme: isDark ? MSXJCThemeData.dark : MSXJCThemeData.light,
                home: Scaffold(
                  body: Builder(
                    builder: (context) => Column(
                      children: [
                        ElevatedButton(
                          key: const Key('open_sensitive_bound_btn'),
                          onPressed: () {
                            showXCardVerifyDialog(
                              context,
                              dialogKey: GlobalKey<MSXXCardVerifyDialogState>(),
                              title: '查看敏感信息',
                              subtitle: '请输入谷歌验证码以查看卡号和CVV。',
                              isGoogleBound: true,
                              onConfirm: (_) {},
                            );
                          },
                          child: const Text('查看敏感信息(已绑GA)'),
                        ),
                        ElevatedButton(
                          key: const Key('open_sensitive_unbound_btn'),
                          onPressed: () {
                            showXCardVerifyDialog(
                              context,
                              dialogKey: GlobalKey<MSXXCardVerifyDialogState>(),
                              title: '查看敏感信息',
                              subtitle: '请输入谷歌验证码以查看卡号和CVV。',
                              isGoogleBound: false,
                              onConfirm: (_) {},
                            );
                          },
                          child: const Text('查看敏感信息(未绑GA)'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      final lightColors = MSXColors.light();
      final darkColors = MSXColors.dark();

      Container verifySheetContainer() => tester.widget<Container>(
            find.byKey(const Key('xcard_verify_sheet_container')),
          );
      Pinput verifyPinput() => tester.widget<Pinput>(
            find.byKey(const Key('xcard_verify_pinput')),
          );
      Container btnContainer(Key btnKey) => tester.widget<Container>(
            find.descendant(of: find.byKey(btnKey), matching: find.byType(Container)),
          );
      Text btnText(Key btnKey) => tester.widget<Text>(
            find.descendant(of: find.byKey(btnKey), matching: find.byType(Text)),
          );

      // 1. 打开已绑定 GA 的“查看敏感信息”弹框：校验浅色模式输入框与禁用/可用按钮
      await tester.tap(find.byKey(const Key('open_sensitive_bound_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(Get.isDarkMode, isFalse);
      expect(
        (verifySheetContainer().decoration as BoxDecoration).color,
        lightColors.bgFirst,
      );
      expect(
        verifyPinput().defaultPinTheme?.decoration?.color,
        const Color(0xFFF2F4F6),
      );
      expect(
        verifyPinput().defaultPinTheme?.textStyle?.color,
        lightColors.textFirst,
      );
      expect(
        verifyPinput().focusedPinTheme?.decoration?.color,
        lightColors.bgFirst,
      );
      expect(
        (verifyPinput().focusedPinTheme?.decoration?.border as Border)
            .top
            .color,
        lightColors.borderInput,
      );
      expect(
        (btnContainer(const Key('xcard_verify_cancel_btn')).decoration
                as BoxDecoration)
            .color,
        const Color(0xFFF2F4F6),
      );
      expect(
        btnText(const Key('xcard_verify_cancel_btn')).style?.color,
        lightColors.textFirst,
      );
      expect(
        (btnContainer(const Key('xcard_verify_confirm_btn')).decoration
                as BoxDecoration)
            .color,
        const Color(0xFFF2F4F6),
      );
      expect(
        btnText(const Key('xcard_verify_confirm_btn')).style?.color,
        const Color(0xFF9EA4AF),
      );

      // 2. 弹窗保持打开时动态切换为深色模式（未满6位禁用态）
      isDarkNotifier.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(Get.isDarkMode, isFalse);
      expect(
        (verifySheetContainer().decoration as BoxDecoration).color,
        darkColors.bgFirst,
      );
      expect(
        verifyPinput().defaultPinTheme?.decoration?.color,
        const Color(0xFF2B2E33),
      );
      expect(
        verifyPinput().defaultPinTheme?.textStyle?.color,
        darkColors.textFirst,
      );
      expect(
        verifyPinput().focusedPinTheme?.decoration?.color,
        const Color(0xFF2B2E33),
      );
      expect(
        (verifyPinput().focusedPinTheme?.decoration?.border as Border)
            .top
            .color,
        darkColors.borderInput,
      );
      expect(
        (btnContainer(const Key('xcard_verify_cancel_btn')).decoration
                as BoxDecoration)
            .color,
        const Color(0xFF2B2E33),
      );
      expect(
        btnText(const Key('xcard_verify_cancel_btn')).style?.color,
        darkColors.textFirst,
      );
      expect(
        (btnContainer(const Key('xcard_verify_confirm_btn')).decoration
                as BoxDecoration)
            .color,
        const Color(0xFF2B2E33),
      );
      expect(
        btnText(const Key('xcard_verify_confirm_btn')).style?.color,
        const Color(0xFF5C626E),
      );

      // 3. 深色模式下输入满 6 位验证码：确认按钮切换为深色高亮态（浅底深字）
      await tester.enterText(
          find.byKey(const Key('xcard_verify_pinput')), '123456');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        (btnContainer(const Key('xcard_verify_confirm_btn')).decoration
                as BoxDecoration)
            .color,
        darkColors.textFirst,
      );
      expect(
        btnText(const Key('xcard_verify_confirm_btn')).style?.color,
        darkColors.bgFirst,
      );

      // 关闭弹窗并校验未绑定 GA 引导视图在深色模式下的取消/确认按钮样式
      await tester.tap(find.byKey(const Key('xcard_verify_cancel_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_sensitive_unbound_btn')));
      await tester.pumpAndSettle();
      expect(
        (btnContainer(const Key('xcard_bind_2fa_cancel_btn')).decoration
                as BoxDecoration)
            .color,
        const Color(0xFF2B2E33),
      );
      expect(
        btnText(const Key('xcard_bind_2fa_cancel_btn')).style?.color,
        darkColors.textFirst,
      );
      expect(
        (btnContainer(const Key('xcard_bind_2fa_confirm_btn')).decoration
                as BoxDecoration)
            .color,
        darkColors.textFirst,
      );
      expect(
        btnText(const Key('xcard_bind_2fa_confirm_btn')).style?.color,
        darkColors.bgFirst,
      );
      await tester.tap(find.byKey(const Key('xcard_bind_2fa_cancel_btn')));
      await tester.pumpAndSettle();

      // 4. 未挂载 MSXAppTheme 时仅凭 ThemeData.dark() 也能回退深色样式
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          theme: ThemeData.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                key: const Key('open_fallback_dark_verify_btn'),
                onPressed: () {
                  showXCardVerifyDialog(
                    context,
                    dialogKey: GlobalKey<MSXXCardVerifyDialogState>(),
                    title: '查看敏感信息',
                    subtitle: '请输入谷歌验证码以查看卡号和CVV。',
                    isGoogleBound: true,
                    onConfirm: (_) {},
                  );
                },
                child: const Text('打开深色回退验证弹窗'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_fallback_dark_verify_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        verifyPinput().defaultPinTheme?.decoration?.color,
        const Color(0xFF2B2E33),
      );
      expect(
        (btnContainer(const Key('xcard_verify_cancel_btn')).decoration
                as BoxDecoration)
            .color,
        const Color(0xFF2B2E33),
      );
    });
  });
}
