import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_activation_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_simple_bind_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_activation_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 模拟 XCard 仓库，返回绑卡激活页面所需的卡片等级与卡段信息
class FakeBindCardXCardRepository extends MSXXCardRepository {
  @override
  Future<dynamic> getCardType(Map<String, dynamic> data) async {
    return {
      'card_base_info': [
        {
          'cardTypeId': '1001',
          'type': 'Physical',
          'organization': 'Visa',
          'country': 'HK',
          'cardPriceCurrency': 'USD',
        }
      ],
      'card_ext_info': [
        {
          'card_level': 'level_silver',
          'min_recharge_card': 10,
          'max_recharge_card': 1000000,
          'recharge_card_rate': 0,
          'recharge_card_fix_rate': 0,
        },
        {
          'card_level': 'level_silver2',
          'min_recharge_card': 10,
          'max_recharge_card': 1000000,
          'recharge_card_rate': 0,
          'recharge_card_fix_rate': 0,
        },
        {
          'card_level': 'level_gold',
          'min_recharge_card': 50,
          'max_recharge_card': 2000000,
          'recharge_card_rate': 0.01,
          'recharge_card_fix_rate': 0,
        },
        {
          'card_level': 'level_black',
          'min_recharge_card': 100,
          'max_recharge_card': 3000000,
          'recharge_card_rate': 0.005,
          'recharge_card_fix_rate': 0,
        },
        {
          'card_level': 'level_supreme',
          'min_recharge_card': 200,
          'max_recharge_card': 5000000,
          'recharge_card_rate': 0,
          'recharge_card_fix_rate': 0,
        },
      ],
    };
  }

  Map<String, dynamic>? lastCreatedV2Payload;
  Object? checkError;
  Map<String, dynamic> checkResponse = const {'isInputEmail': false};
  Map<String, dynamic> b2cAuthResponse = const {
    'status': 'none',
    'needAuth': false,
    'reason': '',
  };

  @override
  Future<dynamic> xcardCardV2CreatedCheck(Map<String, dynamic> data) async {
    if (checkError != null) {
      throw checkError!;
    }
    return checkResponse;
  }

  @override
  Future<dynamic> xcardCardV2B2cAuth(Map<String, dynamic> data) async {
    return b2cAuthResponse;
  }

  @override
  Future<dynamic> xcardCardV2Created(Map<String, dynamic> data) async {
    lastCreatedV2Payload = data;
    return {'code': 0, 'msg': 'success'};
  }
}

/// 构建带国际化委托的测试宿主应用
Widget _buildTestApp(Widget child) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.reset();
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('MSXXCardActivationController & MSXXCardActivationWidget - 绑卡页测试', () {
    testWidgets(
        '当用户中心身份认证状态为被拒绝 (unapprovedAndRetry) 时，对齐 Web 端隐藏顶部 KYC 横幅且前端不阻止底部绑定按钮操作',
        (tester) async {
      bool bindTapped = false;

      final ctrl = Get.put(
        MSXXCardActivationController(
          repository: FakeBindCardXCardRepository(),
          authInfoFetcher: () async => MSXRealAuthInfoVO.fromJson({
            'userAuthInfoVo': {
              'advanceAuthStatus': MSXUserAuthStatus.unapprovedAndRetry.value,
              'failReason': '请上传真实证件照片',
            },
          }),
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          MSXXCardActivationWidget(
            controller: ctrl,
            onTapBind: () {
              bindTapped = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证顶部 KYC 横幅已注释隐藏
      expect(find.byKey(const Key('xcard_kyc_banner')), findsNothing);

      // 验证“绑定”按钮位于 SingleChildScrollView 外部（固定在页面底部），且距离底部为 40
      final bindBtnFinder = find.byKey(const Key('xcard_bind_bottom_btn'));
      expect(bindBtnFinder, findsOneWidget);
      expect(
        find.ancestor(
          of: bindBtnFinder,
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );
      final bottomPaddingWidget = tester.widget<Padding>(
        find
            .ancestor(
              of: bindBtnFinder,
              matching: find.byType(Padding),
            )
            .first,
      );
      expect(
        bottomPaddingWidget.padding,
        const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 40.0),
      );

      // 验证底部固定“绑定”按钮文案为“绑定”并点击正常触发绑卡跳转，不受 KYC 状态阻断
      expect(find.text('绑定'), findsOneWidget);
      await tester.tap(find.text('绑定'));
      await tester.pump();
      expect(bindTapped, isTrue);
    });

    testWidgets('当用户中心身份认证状态为未提交 (notSubmit) 时，隐藏顶部 KYC 横幅且允许点击绑定',
        (tester) async {
      bool bindTapped = false;
      final ctrl = Get.put(
        MSXXCardActivationController(
          repository: FakeBindCardXCardRepository(),
          authInfoFetcher: () async => MSXRealAuthInfoVO.fromJson({
            'userAuthInfoVo': {
              'advanceAuthStatus': MSXUserAuthStatus.notSubmit.value,
            },
          }),
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          MSXXCardActivationWidget(
            controller: ctrl,
            onTapBind: () {
              bindTapped = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('xcard_kyc_banner')), findsNothing);
      await tester.tap(find.byKey(const Key('xcard_bind_bottom_btn')));
      await tester.pump();
      expect(bindTapped, isTrue);
    });

    testWidgets('当用户中心身份认证状态为审核中 (inReview) 时，隐藏顶部 KYC 横幅且允许点击绑定',
        (tester) async {
      bool bindTapped = false;
      final ctrl = Get.put(
        MSXXCardActivationController(
          repository: FakeBindCardXCardRepository(),
          authInfoFetcher: () async => MSXRealAuthInfoVO.fromJson({
            'userAuthInfoVo': {
              'advanceAuthStatus': MSXUserAuthStatus.inReview.value,
            },
          }),
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          MSXXCardActivationWidget(
            controller: ctrl,
            onTapBind: () {
              bindTapped = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('xcard_kyc_banner')), findsNothing);
      await tester.tap(find.byKey(const Key('xcard_bind_bottom_btn')));
      await tester.pump();
      expect(bindTapped, isTrue);
    });

    testWidgets('当用户中心身份认证状态为已通过 (approved) 时，隐藏顶部 KYC 横幅', (tester) async {
      final ctrl = Get.put(
        MSXXCardActivationController(
          repository: FakeBindCardXCardRepository(),
          authInfoFetcher: () async => MSXRealAuthInfoVO.fromJson({
            'userAuthInfoVo': {
              'advanceAuthStatus': MSXUserAuthStatus.approved.value,
            },
          }),
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          MSXXCardActivationWidget(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('xcard_kyc_banner')), findsNothing);
      expect(find.byKey(const Key('xcard_bind_bottom_btn')), findsOneWidget);
    });

    testWidgets(
        '绑卡页面轮播卡片严格对齐 Web 端 SwitchCards.jsx：即使接口返回 5 条 card_ext_info，也固定展示 4 张卡（level_silver -> level_gold -> level_black -> level_supreme）并联动匹配扩展信息',
        (tester) async {
      final ctrl = Get.put(
        MSXXCardActivationController(
          repository: FakeBindCardXCardRepository(),
          authInfoFetcher: () async => MSXRealAuthInfoVO.fromJson({
            'userAuthInfoVo': {
              'advanceAuthStatus': MSXUserAuthStatus.approved.value,
            },
          }),
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          MSXXCardActivationWidget(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 接口返回 5 条 card_ext_info，但固定卡片配置为 4 张，默认选中 level_silver
      expect(ctrl.cardExtInfo.length, 5);
      expect(MSXXCardActivationController.defaultCards.length, 4);
      expect(ctrl.selectedCardLevel.value, 'level_silver');
      expect(find.text('10 - 1000000USD'), findsOneWidget);

      // 2. 向左滑动到第 2 张卡（level_gold），联动展示金卡充值范围
      await tester.drag(find.byType(PageView), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(ctrl.selectedCardLevel.value, 'level_gold');
      expect(find.text('50 - 2000000USD'), findsOneWidget);

      // 3. 向左滑动到第 3 张卡（level_black）
      await tester.drag(find.byType(PageView), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(ctrl.selectedCardLevel.value, 'level_black');
      expect(find.text('100 - 3000000USD'), findsOneWidget);

      // 4. 向左滑动到第 4 张卡（level_supreme）
      await tester.drag(find.byType(PageView), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(ctrl.selectedCardLevel.value, 'level_supreme');
      expect(find.text('200 - 5000000USD'), findsOneWidget);
    });

    testWidgets(
        '当 /api/xcard/card/type 返回空数据（无 card_base_info / card_ext_info）时，对齐 Web 端依然渲染 4 张默认卡片、实体卡标识、-- 占位符与底部绑定按钮，不展示暂无数据',
        (tester) async {
      final emptyTypeRepo = _EmptyCardTypeRepository();
      final ctrl = Get.put(
        MSXXCardActivationController(
          repository: emptyTypeRepo,
          authInfoFetcher: () async => MSXRealAuthInfoVO.fromJson({
            'userAuthInfoVo': {
              'advanceAuthStatus': MSXUserAuthStatus.approved.value,
            },
          }),
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          MSXXCardActivationWidget(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      expect(ctrl.cardExtInfo, isEmpty);
      expect(ctrl.binOptions, isEmpty);
      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('实体卡'), findsOneWidget);
      expect(find.text('--/--'), findsOneWidget);
      expect(find.text('--'), findsNWidgets(2));
      expect(find.byKey(const Key('xcard_bind_bottom_btn')), findsOneWidget);
    });

    testWidgets(
        '更换邮箱底部弹窗对齐谷歌验证码弹窗样式：顶部标题与右侧关闭按钮左右对称，底部取消/下一步按钮为全圆角胶囊（borderRadius: 24, height: 48）',
        (tester) async {
      final repo = FakeBindCardXCardRepository();
      final simpleBindCtrl = Get.put(
        MSXXcardSimpleBindController(
          repository: repo,
          initialOldEmail: 'old@example.com',
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_change_email_sheet_btn'),
              onPressed: () {
                simpleBindCtrl.showEmailChangeBottomSheet(
                  context,
                  '4096360000001210',
                );
              },
              child: const Text('打开更换邮箱弹窗'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_change_email_sheet_btn')));
      await tester.pumpAndSettle();

      // 1. 验证顶部左右对称标题栏：左侧标题 + 右侧关闭按钮 ×
      expect(find.text('更换邮箱'), findsOneWidget);
      expect(
        find.byKey(const Key('xcard_change_email_close_btn')),
        findsOneWidget,
      );
      expect(find.text('邮箱 old@example.com 已被使用'), findsOneWidget);

      // 2. 验证底部取消与下一步按钮均为全圆角胶囊（height: 48, borderRadius: 24）
      final cancelBtnFinder =
          find.byKey(const Key('xcard_change_email_cancel_btn'));
      final confirmBtnFinder =
          find.byKey(const Key('xcard_change_email_confirm_btn'));
      expect(cancelBtnFinder, findsOneWidget);
      expect(confirmBtnFinder, findsOneWidget);

      final cancelContainer = tester.widget<Container>(
        find.descendant(of: cancelBtnFinder, matching: find.byType(Container)),
      );
      final confirmContainer = tester.widget<Container>(
        find.descendant(of: confirmBtnFinder, matching: find.byType(Container)),
      );
      expect(
        (cancelContainer.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(24),
      );
      expect(
        (confirmContainer.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(24),
      );

      // 3. 输入合法新邮箱并点击“下一步”，验证提交绑卡接口并关闭弹窗
      await tester.enterText(
        find.byKey(const Key('xcard_change_email_input')),
        'new@example.com',
      );
      await tester.tap(confirmBtnFinder);
      await tester.pumpAndSettle();

      expect(repo.lastCreatedV2Payload, {
        'cardNumber': '4096360000001210',
        'email': 'new@example.com',
      });
      expect(simpleBindCtrl.viewState.value, 'success');
    });

    testWidgets(
        'onConfirmBind 对齐 Web simple-bind-card.jsx：reviewing 跳转审核结果页，rejected 携带 16 位明文卡号直接进入开卡申请页重新上传材料',
        (tester) async {
      final repo = FakeBindCardXCardRepository()
        ..b2cAuthResponse = {
          'status': 'reviewing',
          'needAuth': false,
          'reason': '',
        };
      String? resultCard;
      String? resultStatus;
      String? openCardNo;

      final ctrl = MSXXcardSimpleBindController(
        repository: repo,
        onNavigateToResult: (cardNo, {required status, reason}) {
          resultCard = cardNo;
          resultStatus = status;
        },
        onNavigateToOpenCard: (cardNo, {email}) {
          openCardNo = cardNo;
        },
      );
      ctrl.onCardInput('8172121225629191');

      await tester.pumpWidget(
        _buildTestApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => ctrl.onConfirmBind(ctx),
              child: const Text('confirm_bind'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. reviewing -> 进入审核结果页
      await tester.tap(find.text('confirm_bind'));
      await tester.pumpAndSettle();

      expect(resultCard, '8172121225629191');
      expect(resultStatus, 'reviewing');
      expect(openCardNo, isNull);

      // 2. rejected -> 即使 created-check 报错，仍对齐 Web 优先跳转开卡申请页重新上传材料
      resultCard = null;
      resultStatus = null;
      repo
        ..checkError = StateError('卡片状态需重传材料')
        ..b2cAuthResponse = {
          'status': 'rejected',
          'needAuth': false,
          'reason': '证件已过期',
        };

      await tester.tap(find.text('confirm_bind'));
      await tester.pumpAndSettle();

      expect(openCardNo, '8172121225629191');
      expect(resultCard, isNull);
    });

    testWidgets(
        'onConfirmBind 当 needAuth 为 true 且 isInputEmail 为 true 时依次弹出身份验证引导与更换邮箱弹窗并携带新邮箱进入开卡页',
        (tester) async {
      final repo = FakeBindCardXCardRepository()
        ..checkResponse = {
          'isInputEmail': true,
          'reason': '当前邮箱已绑定其他卡片',
        }
        ..b2cAuthResponse = {
          'status': 'none',
          'needAuth': true,
          'reason': '',
        };
      String? openCardNo;
      String? openCardEmail;

      final ctrl = MSXXcardSimpleBindController(
        repository: repo,
        onNavigateToOpenCard: (cardNo, {email}) {
          openCardNo = cardNo;
          openCardEmail = email;
        },
      );
      ctrl.onCardInput('8172121225629191');

      await tester.pumpWidget(
        _buildTestApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => ctrl.onConfirmBind(ctx),
              child: const Text('confirm_bind_b2c'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('confirm_bind_b2c'));
      await tester.pumpAndSettle();

      expect(find.text('开卡前需完成身份验证'), findsOneWidget);
      await tester
          .tap(find.byKey(const Key('xcard_identity_verify_confirm_btn')));
      await tester.pumpAndSettle();

      expect(find.text('当前邮箱已绑定其他卡片'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('xcard_change_email_input')),
        'b2c@msx.com',
      );
      await tester.tap(find.byKey(const Key('xcard_change_email_confirm_btn')));
      await tester.pumpAndSettle();

      expect(openCardNo, '8172121225629191');
      expect(openCardEmail, 'b2c@msx.com');
    });

    testWidgets(
        '更换邮箱底部弹窗适配浅色与深色双色主题（即使 Get.isDarkMode 为 false，仍基于 MSXAppTheme 正确切换输入框与取消/下一步按钮配色）',
        (tester) async {
      final repo = FakeBindCardXCardRepository();
      final simpleBindCtrl = Get.put(
        MSXXcardSimpleBindController(
          repository: repo,
          initialOldEmail: 'old@example.com',
        ),
      );

      Future<void> pumpThemedHost({required bool isDark}) async {
        await tester.pumpWidget(
          MSXAppTheme(
            theme: isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
            child: MaterialApp(
              theme: isDark ? MSXJCThemeData.dark : MSXJCThemeData.light,
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    key: const Key('open_themed_email_sheet_btn'),
                    onPressed: () {
                      simpleBindCtrl.showEmailChangeBottomSheet(
                        context,
                        '4096360000001210',
                      );
                    },
                    child: const Text('打开弹窗'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      void expectSheetColors(MSXColors expected) {
        final sheetContainer = tester.widget<Container>(
          find.byKey(const Key('xcard_change_email_sheet_container')),
        );
        expect(
          (sheetContainer.decoration as BoxDecoration).color,
          expected.bgFirst,
        );

        final inputContainer = tester.widget<Container>(
          find.byKey(const Key('xcard_change_email_input_container')),
        );
        expect(
          (inputContainer.decoration as BoxDecoration).color,
          expected.bgInput,
        );

        final inputField = tester.widget<TextField>(
          find.byKey(const Key('xcard_change_email_input')),
        );
        expect(inputField.style?.color, expected.textFirst);
        expect(inputField.cursorColor, expected.textFirst);
        expect(inputField.decoration?.hintStyle?.color, expected.textSecond);

        final cancelBtn = find.byKey(const Key('xcard_change_email_cancel_btn'));
        final cancelContainer = tester.widget<Container>(
          find.descendant(of: cancelBtn, matching: find.byType(Container)),
        );
        final cancelText = tester.widget<Text>(
          find.descendant(of: cancelBtn, matching: find.byType(Text)),
        );
        expect(
          (cancelContainer.decoration as BoxDecoration).color,
          expected.bgInput,
        );
        expect(cancelText.style?.color, expected.textFirst);

        final confirmBtn =
            find.byKey(const Key('xcard_change_email_confirm_btn'));
        final confirmContainer = tester.widget<Container>(
          find.descendant(of: confirmBtn, matching: find.byType(Container)),
        );
        final confirmText = tester.widget<Text>(
          find.descendant(of: confirmBtn, matching: find.byType(Text)),
        );
        expect(
          (confirmContainer.decoration as BoxDecoration).color,
          expected.bgInversePrimary,
        );
        expect(confirmText.style?.color, expected.textInverseMain);
      }

      // 1. 浅色模式校验
      await pumpThemedHost(isDark: false);
      await tester.tap(find.byKey(const Key('open_themed_email_sheet_btn')));
      await tester.pumpAndSettle();
      expectSheetColors(MSXColors.light());

      await tester.tap(find.byKey(const Key('xcard_change_email_cancel_btn')));
      await tester.pumpAndSettle();

      // 2. 深色模式校验（模拟真实 App 中 Get.isDarkMode 恒为 false 的场景）
      expect(Get.isDarkMode, isFalse);
      await pumpThemedHost(isDark: true);
      await tester.tap(find.byKey(const Key('open_themed_email_sheet_btn')));
      await tester.pumpAndSettle();
      expectSheetColors(MSXColors.dark());
    });

    testWidgets(
        '底部绑定按钮适配浅色 / 深色双主题模式（对齐 MSXAppTheme 与 Theme.brightness，不依赖 Get.isDarkMode）',
        (tester) async {
      final ctrl = Get.put(
        MSXXCardActivationController(
          repository: FakeBindCardXCardRepository(),
          authInfoFetcher: () async => MSXRealAuthInfoVO.fromJson({
            'userAuthInfoVo': {
              'advanceAuthStatus': MSXUserAuthStatus.approved.value,
            },
          }),
        ),
      );

      Widget buildThemedActivation({required bool isDark}) {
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
              backgroundColor: appTheme.colors.bgFirst,
              body: MSXXCardActivationWidget(controller: ctrl),
            ),
          ),
        );
      }

      void expectBindButtonTheme(
        MSXColors expected, {
        required String expectedVisaAsset,
      }) {
        final bindBtnBox = find.byKey(const Key('xcard_bind_bottom_btn'));
        expect(bindBtnBox, findsOneWidget);

        final elevatedBtn = tester.widget<ElevatedButton>(
          find.descendant(
            of: bindBtnBox,
            matching: find.byType(ElevatedButton),
          ),
        );
        expect(
          elevatedBtn.style?.backgroundColor?.resolve(const <WidgetState>{}),
          expected.bgInversePrimary,
        );
        expect(
          elevatedBtn.style?.foregroundColor?.resolve(const <WidgetState>{}),
          expected.textInverseMain,
        );

        final btnText = tester.widget<Text>(
          find.descendant(of: bindBtnBox, matching: find.byType(Text)),
        );
        expect(btnText.style?.color, expected.textInverseMain);

        final visaImg = tester.widgetList<Image>(find.byType(Image)).firstWhere(
              (img) =>
                  img.image is AssetImage &&
                  (img.image as AssetImage).assetName.contains('visa'),
            );
        expect((visaImg.image as AssetImage).assetName, expectedVisaAsset);
      }

      // 1. 浅色模式：黑底白字（#111214 / #F2F4F6）+ 浅色 Visa 图标
      await tester.pumpWidget(buildThemedActivation(isDark: false));
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectBindButtonTheme(
        MSXColors.light(),
        expectedVisaAsset: ImagesXcardAsset.assetPngVisa,
      );

      // 2. 动态切换深色模式（Get.isDarkMode 仍为 false）：白底深字（#FFFFFF / #0D0E0F）+ 深色 Visa 图标
      await tester.pumpWidget(buildThemedActivation(isDark: true));
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectBindButtonTheme(
        MSXColors.dark(),
        expectedVisaAsset: ImagesXcardAsset.assetPngVisaDark,
      );

      // 3. 未挂载 MSXAppTheme 时仅凭 ThemeData.dark() 也能回退到深色按钮配色
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          theme: ThemeData.dark(),
          home: Scaffold(
            body: MSXXCardActivationWidget(controller: ctrl),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expectBindButtonTheme(
        MSXColors.dark(),
        expectedVisaAsset: ImagesXcardAsset.assetPngVisaDark,
      );
    });
  });
}

/// 模拟 /api/xcard/card/type 返回空分页对象（不含 card_base_info 与 card_ext_info）的场景
class _EmptyCardTypeRepository extends MSXXCardRepository {
  @override
  Future<dynamic> getCardType(Map<String, dynamic> data) async {
    return {
      'count': 0,
      'list': null,
      'pageIndex': 1,
      'pageSize': 100,
    };
  }
}
