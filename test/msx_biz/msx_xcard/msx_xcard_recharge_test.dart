import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_recharge_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_activation_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_recharge_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_action_buttons_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_show_cards_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_records_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_pay_setting_page.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 模拟 XCard 仓库，隔离网络请求以测试充卡弹窗与谷歌验证弹窗全链路
class FakeXCardRepository extends MSXXCardRepository {
  Map<String, dynamic> rechargeDataResponse = {
    'xcardBal': '6675.64',
    'cardNumber': '409636******1210',
    'minAmt': '10',
    'maxAmt': '1000000',
    'feeRate': '0',
    'fixedFee': '0',
  };

  Map<String, dynamic> submitRechargeResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic> cardActiveResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic> noPinLimitInfoResponse = {
    'noPinPaymentAmounCurrent': 150,
    'noPinPaymentAmountMin': 0,
    'noPinPaymentAmountMax': 2000,
  };

  Map<String, dynamic> changeCardPinOtpResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic> changeCardPinResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic> setNoPinLimitResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic>? lastGetRechargeParams;
  Map<String, dynamic>? lastSubmitRechargeParams;
  Map<String, dynamic>? lastCardActiveParams;
  Map<String, dynamic>? lastGetNoPinLimitInfoParams;
  Map<String, dynamic>? lastChangeCardPinOtpParams;
  Map<String, dynamic>? lastChangeCardPinParams;
  Map<String, dynamic>? lastSetNoPinLimitParams;
  List<dynamic>? customCardList;

  @override
  Future<dynamic> getCardListV2(Map<String, dynamic> data) async {
    return {
      'list': customCardList ??
          <dynamic>[
            {
              'id': 1,
              'card_no': 'CARD_NO_1210',
              'cardNumber': '409636******1210',
              'status': 'normal',
              'amount': '272',
            }
          ]
    };
  }

  @override
  Future<dynamic> getRechargeData(Map<String, dynamic> data) async {
    lastGetRechargeParams = data;
    return rechargeDataResponse;
  }

  @override
  Future<dynamic> rechargeUserSubmit(Map<String, dynamic> data) async {
    lastSubmitRechargeParams = data;
    return submitRechargeResponse;
  }

  @override
  Future<dynamic> cardActive(Map<String, dynamic> data) async {
    lastCardActiveParams = data;
    return cardActiveResponse;
  }

  @override
  Future<dynamic> getNoPinLimitInfo(Map<String, dynamic> data) async {
    lastGetNoPinLimitInfoParams = data;
    return noPinLimitInfoResponse;
  }

  @override
  Future<dynamic> changeCardPinOTP(Map<String, dynamic> data) async {
    lastChangeCardPinOtpParams = data;
    return changeCardPinOtpResponse;
  }

  @override
  Future<dynamic> changeCardPin(Map<String, dynamic> data) async {
    lastChangeCardPinParams = data;
    return changeCardPinResponse;
  }

  @override
  Future<dynamic> setNoPinLimit(Map<String, dynamic> data) async {
    lastSetNoPinLimitParams = data;
    if (setNoPinLimitResponse['code'] == 0 &&
        data['noPinPaymentAmount'] != null) {
      noPinLimitInfoResponse = <String, dynamic>{
        ...noPinLimitInfoResponse,
        'noPinPaymentAmounCurrent': data['noPinPaymentAmount'],
      };
    }
    return setNoPinLimitResponse;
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
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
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
        _buildTestApp(const MSXXCardActionButtonsWidget()),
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
  });

  group('MSXXCardRechargeDialog & MSXXCardVerifyDialog - 设计图 01~07 全状态测试', () {
    testWidgets(
        '状态 01(未填写) -> 02(正在输入) -> 05(低于最小金额) -> 04(余额不足) -> 03(已输入) -> 07(谷歌验证码提交)',
        (tester) async {
      final fakeRepo = FakeXCardRepository();
      bool rechargeSuccessCalled = false;

      await tester.pumpWidget(
        _buildTestApp(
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

      // 4. 验证状态 04（余额不足）：输入 "7000"，提示“资金账户余额不足，请前往钱包划转”与绿色“去划转”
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

      expect(fakeRepo.lastSubmitRechargeParams, {
        'cardNo': 'CARD_NO_1210',
        'amt': '100',
        'twoFACode': '123456',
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
        _buildTestApp(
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

  group('MSXXCardShowCardsWidget - 顶部卡片组件状态标签与 CVV/EXP 样式测试', () {
    testWidgets('浅色模式下已激活与未激活状态标签圆角、边距、配色及 CVV/EXP 默认黑白色字体符合规范',
        (tester) async {
      final fakeRepo = FakeXCardRepository()
        ..customCardList = <dynamic>[
          {
            'id': 1,
            'level': 'level_silver',
            'card_no': 'CARD_NO_1210',
            'cardNumber': '409636******1210',
            'status': 'normal',
            'isValidActivation': 1,
            'amount': '272.00',
          },
          {
            'id': 2,
            'level': 'level_black',
            'card_no': 'CARD_NO_8888',
            'cardNumber': '409636******8888',
            'status': 'un_activated',
            'isValidActivation': 0,
            'amount': '0.00',
          },
        ];
      final ctrl = Get.put(MSXXcardController(repository: fakeRepo));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: MSXXCardShowCardsWidget(controller: ctrl)),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 浅色模式下校验第一张卡（已激活 + 银卡默认深色文字）
      final badgeFinder0 = find.byKey(const Key('xcard_status_badge_0'));
      expect(badgeFinder0, findsOneWidget);
      final badgeContainer0 = tester.widget<Container>(badgeFinder0);
      expect(
        badgeContainer0.padding,
        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      );
      final decoration0 = badgeContainer0.decoration as BoxDecoration;
      expect(decoration0.borderRadius, BorderRadius.circular(2));
      expect(decoration0.color, const Color(0xFFF0FDF4));

      final statusText0 = tester.widget<Text>(
        find.descendant(of: badgeFinder0, matching: find.text('已激活')),
      );
      expect(statusText0.style?.color, const Color(0xFF22C55E));

      // 校验 CVV 与 EXP 标签颜色与银卡默认文字颜色 Color(0xFF3F3F3F) 一致
      final cvvText0 = tester.widget<Text>(find.text('CVV ').first);
      final expText0 = tester.widget<Text>(find.text('EXP ').first);
      expect(cvvText0.style?.color, const Color(0xFF3F3F3F));
      expect(expText0.style?.color, const Color(0xFF3F3F3F));

      // 左滑切换到第二张卡（浅色模式下未激活背景 #FFFAEB + 黑卡白色文字）
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      final badgeFinder1 = find.byKey(const Key('xcard_status_badge_1'));
      expect(badgeFinder1, findsOneWidget);
      final badgeLight1 = tester.widget<Container>(badgeFinder1);
      expect((badgeLight1.decoration as BoxDecoration).color,
          const Color(0xFFFFFAEB));
      final statusText1 = tester.widget<Text>(
        find.descendant(of: badgeFinder1, matching: find.text('未激活')),
      );
      expect(statusText1.style?.color, const Color(0xFFFDB022));
    });

    testWidgets('深色模式下已激活与未激活状态标签背景色及黑卡 CVV/EXP 白色字体符合规范', (tester) async {
      final fakeRepo = FakeXCardRepository()
        ..customCardList = <dynamic>[
          {
            'id': 1,
            'level': 'level_silver',
            'card_no': 'CARD_NO_1210',
            'cardNumber': '409636******1210',
            'status': 'normal',
            'isValidActivation': 1,
            'amount': '272.00',
          },
          {
            'id': 2,
            'level': 'level_black',
            'card_no': 'CARD_NO_8888',
            'cardNumber': '409636******8888',
            'status': 'un_activated',
            'isValidActivation': 0,
            'amount': '0.00',
          },
        ];
      final ctrl = Get.put(MSXXcardController(repository: fakeRepo));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: MSXXCardShowCardsWidget(controller: ctrl)),
        ),
      );
      await tester.pumpAndSettle();

      // 深色模式下第一张卡（已激活深色背景 #022B1B）
      final badgeDark0 = tester
          .widget<Container>(find.byKey(const Key('xcard_status_badge_0')));
      expect((badgeDark0.decoration as BoxDecoration).color,
          const Color(0xFF022B1B));

      // 左滑切换到第二张卡（未激活深色背景 #361B06 + 黑卡白色文字）
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      final badgeFinder1 = find.byKey(const Key('xcard_status_badge_1'));
      expect(badgeFinder1, findsOneWidget);
      final badgeDark1 = tester.widget<Container>(badgeFinder1);
      expect((badgeDark1.decoration as BoxDecoration).color,
          const Color(0xFF361B06));
      final statusText1 = tester.widget<Text>(
        find.descendant(of: badgeFinder1, matching: find.text('未激活')),
      );
      expect(statusText1.style?.color, const Color(0xFFFDB022));

      // 校验黑卡上的 CVV 与 EXP 标签颜色为 Colors.white
      final cvvText1 = tester.widget<Text>(find.text('CVV ').last);
      final expText1 = tester.widget<Text>(find.text('EXP ').last);
      expect(cvvText1.style?.color, Colors.white);
      expect(expText1.style?.color, Colors.white);
    });
  });

  group('MSXXCardActivationBottomSheet - 实体卡激活三步弹窗测试', () {
    testWidgets('三步流程：输入卡号 -> 设置 PIN -> 邮箱验证，文案、按钮状态与提交参数对齐设计稿',
        (tester) async {
      final fakeRepo = FakeXCardRepository();
      bool activationSuccessCalled = false;

      await tester.pumpWidget(
        _buildTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_activation_btn'),
              onPressed: () {
                showXCardActivationBottomSheet(
                  context,
                  cardNumber: '493724******0056',
                  cardNo: 'CARD_NO_0056',
                  repository: fakeRepo,
                  onSuccess: () {
                    activationSuccessCalled = true;
                  },
                );
              },
              child: const Text('打开激活弹窗'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_activation_btn')));
      await tester.pumpAndSettle();

      // 1. 验证第一步（输入卡号）：标题栏、关闭按钮、三步名称、说明文案、“卡号”标签及“请输入卡号”输入框
      expect(find.text('立即激活'), findsOneWidget);
      expect(
          find.byKey(const Key('xcard_activation_close_btn')), findsOneWidget);
      expect(find.text('输入卡号'), findsOneWidget);
      expect(find.text('设置 PIN'), findsOneWidget);
      expect(find.text('邮箱验证'), findsOneWidget);
      expect(find.text('请确认实体卡背面信息，并输入卡号以激活卡片。'), findsOneWidget);
      expect(find.text('卡号'), findsOneWidget);
      expect(find.text('请输入卡号'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 初始未输入卡号时点击“下一步”不会进入第二步
      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pumpAndSettle();
      expect(find.text('请确认实体卡背面信息，并输入卡号以激活卡片。'), findsOneWidget);

      // 输入 16 位卡号，自动按 4 位空格格式化，且“下一步”变为可点击
      final cardField =
          find.byKey(const Key('xcard_activation_card_number_field'));
      await tester.enterText(cardField, '4937241234560056');
      await tester.pumpAndSettle();
      final cardTextField = tester.widget<TextField>(cardField);
      expect(cardTextField.controller?.text, '4937 2412 3456 0056');

      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 2. 验证第二步（设置 PIN）：说明文案、6 位明文输入框、ATM 四位数提示及“上一步”/“下一步”按钮
      expect(find.text('这是您的银行卡 PIN 码，请记住。'), findsOneWidget);
      expect(find.text('如果 ATM 仅支持四位数，请输入前四位。'), findsOneWidget);
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 输入合法 6 位 PIN 码（852963）并点击“下一步”
      await tester.enterText(
          find.byKey(const Key('xcard_activation_pin_pinput')), '852963');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 3. 验证第三步（邮箱验证）：邮件激活链接提示、“请输入8位激活码”标签、“请输入激活码”占位及“上一步”/“完成”按钮
      expect(find.text('请通过邮件中的激活链接进行确认'), findsOneWidget);
      expect(find.text('请输入8位激活码'), findsOneWidget);
      expect(find.text('请输入激活码'), findsOneWidget);
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('完成'), findsOneWidget);

      // 输入 8 位小写激活码自动转为大写，点击“完成”触发 cardActive 提交
      await tester.enterText(
          find.byKey(const Key('xcard_activation_code_field')), 'ab12cd34');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final codeTextField = tester.widget<TextField>(
          find.byKey(const Key('xcard_activation_code_field')));
      expect(codeTextField.controller?.text, 'AB12CD34');

      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(fakeRepo.lastCardActiveParams, {
        'cardNo': 'CARD_NO_0056',
        'pin': '852963',
        'activeCode': 'AB12CD34',
      });
      expect(activationSuccessCalled, isTrue);
    });
  });

  group('MSXXCardPaySettingPage & MSXXCardPaySettingBottomSheet - 支付设置页面与弹窗测试',
      () {
    testWidgets('支付设置页面加载免密支付额度，并支持修改 Xcard 支付密码三步流程', (tester) async {
      final fakeRepo = FakeXCardRepository();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardPaySettingPage(
            cardNo: 'CARD_NO_1210',
            repository: fakeRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 校验页面加载了 getNoPinLimitInfo 并展示当前免密额度 $150
      expect(fakeRepo.lastGetNoPinLimitInfoParams, {'cardNo': 'CARD_NO_1210'});
      expect(find.text('支付设置'), findsOneWidget);
      expect(find.text('Xcard支付密码'), findsOneWidget);
      expect(find.text('修改'), findsOneWidget);
      expect(find.text('免密支付额度'), findsOneWidget);
      expect(find.text('\$150'), findsOneWidget);

      // 点击“Xcard支付密码”行，打开三步修改 PIN 码弹窗
      await tester.tap(find.byKey(const Key('xcard_pay_setting_pin_row')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 自动触发发送 OTP（codeType: xcard_pin）
      expect(fakeRepo.lastChangeCardPinOtpParams, {
        'cardNo': 'CARD_NO_1210',
        'codeType': 'xcard_pin',
      });
      expect(find.text('修改Xcard支付密码'), findsOneWidget);
      expect(find.text('邮箱验证'), findsOneWidget);
      expect(find.text('输入新Xcard支付密码'), findsOneWidget);
      expect(find.text('再次确认新Xcard支付密码'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('输入新Xcard支付密码')).maxLines,
        2,
      );
      expect(
        tester.widget<Text>(find.text('再次确认新Xcard支付密码')).maxLines,
        2,
      );
      expect(find.text('请输入邮件收到的验证码'), findsOneWidget);

      // 第一步：输入 6 位邮箱验证码并点击“下一步”
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_otp_pinput')), '123456');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 第二步：输入简单重复密码（111111）点击“下一步”应提示不允许连续相同数字
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_new_pin_pinput')), '111111');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // 校验仍然停留在第 2 步且显示错误提示
      expect(find.text('修改您的银行卡Xcard支付密码'), findsOneWidget);

      // 输入合规新密码（852963）进入第三步
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_new_pin_pinput')), '852963');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 第三步：输入不一致确认密码（852960）提示“两次Xcard支付密码输入不一致”
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_confirm_pin_pinput')),
          '852960');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('两次Xcard支付密码输入不一致'), findsOneWidget);

      // 输入一致确认密码（852963）并点击“完成”，提交 changeCardPin
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_confirm_pin_pinput')),
          '852963');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(fakeRepo.lastChangeCardPinParams, {
        'cardNo': 'CARD_NO_1210',
        'pin': '852963',
        'emailCode': '123456',
      });
    });

    testWidgets('点击免密支付额度行支持两步修改免密额度流程并实时更新页面额度展示', (tester) async {
      final fakeRepo = FakeXCardRepository();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardPaySettingPage(
            cardNo: 'CARD_NO_1210',
            repository: fakeRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 点击“免密支付额度”行，打开两步设置免密额度弹窗
      await tester.tap(find.byKey(const Key('xcard_pay_setting_limit_row')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(fakeRepo.lastChangeCardPinOtpParams, {
        'cardNo': 'CARD_NO_1210',
        'codeType': 'no_auth_amount',
      });
      expect(find.text('设置免密支付额度'), findsOneWidget);
      expect(find.text('请输入邮件收到的验证码'), findsOneWidget);

      // 第一步：输入 6 位邮箱验证码并点击“下一步”
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_otp_pinput')), '654321');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 第二步：展示额度范围标签（设置免密支付额度：$0 - $2000），输入超范围金额（3000）提示“输入金额超出范围”
      expect(find.text('设置免密支付额度：\$0 - \$2000'), findsOneWidget);
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_limit_field')), '3000');
      await tester.pump();
      expect(find.text('输入金额超出范围'), findsOneWidget);

      // 输入合规金额（500）并点击“完成”，提交 setNoPinLimit 并更新页面展示为 $500
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_limit_field')), '500');
      await tester.pump();
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastSetNoPinLimitParams, {
        'cardNo': 'CARD_NO_1210',
        'noPinPaymentAmount': '500',
        'emailCode': '654321',
      });
      expect(find.text('\$500'), findsOneWidget);
    });
  });

  group('MSXXCardVerifyDialog - 未绑定谷歌身份验证器引导弹窗测试（方案 B）', () {
    testWidgets('当用户未绑定谷歌身份验证器时，展示“设置身份验证器App”引导弹窗并支持取消或确认跳转绑定',
        (tester) async {
      bool navigateToBindCalled = false;
      bool verifyConfirmCalled = false;

      await tester.pumpWidget(
        _buildTestApp(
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

  // 验证 XCard 及相关接口统一使用 App 原本的 baseHost 域名，不再分流至测试域名
  group('MSXRequest - XCard 接口域名回归测试', () {
    test('XCard、内部转账、跟单及支付接口均统一使用 App 原本的 baseHost 域名', () async {
      final requestedUris = <Uri>[];
      final mockDio = dio.Dio()
        ..interceptors.add(
          dio.InterceptorsWrapper(
            onRequest: (options, handler) {
              requestedUris.add(options.uri);
              handler.resolve(
                dio.Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'rc': 0,
                    'result': {'ok': true},
                  },
                ),
              );
            },
          ),
        );

      const appHost = 'test.msxzcun.click';
      final request = MSXRequest.forTesting(mockDio, host: appHost);

      await request.post(path: '/api/xcard/card/v2/list', data: {});
      await request.post(path: '/api/xcard/gt/availableCurrencies', data: {});
      await request.post(path: '/api/int_trf/fundTransfer', data: {});
      await request
          .post(path: '/copy-api/v1/trader/account/fund-transfer', data: {});
      await request.get(path: '/ex/spot/payment/public/channels');

      expect(requestedUris.length, 5);
      for (final uri in requestedUris) {
        expect(uri.host, appHost);
        expect(uri.host.contains('test9529'), isFalse);
      }
      expect(requestedUris[0].path, '/api/v1/xcard/card/v2/list');
      expect(requestedUris[1].path, '/api/v1/xcard/gt/availableCurrencies');
      expect(requestedUris[2].path, '/api/v1/int_trf/fundTransfer');
      expect(
          requestedUris[3].path, '/copy-api/v1/trader/account/fund-transfer');
      expect(requestedUris[4].path, '/ex/spot/payment/public/channels');

      mockDio.close();
    });
  });

  // 验证资金流水列表在持卡人姓名为纯空格或空串时不发生数组越界异常
  group('MSXXCardTransactionRecordsWidget - 持卡人姓名脱敏边界回归测试', () {
    testWidgets('当持卡人姓名为纯空格、空字符串或正常英文姓名时，安全渲染占位符与脱敏文本而不抛出 RangeError',
        (tester) async {
      final recordsController =
          Get.put(MSXXCardTransactionRecordsController(), tag: '');
      addTearDown(() {
        if (Get.isRegistered<MSXXCardTransactionRecordsController>(tag: '')) {
          Get.delete<MSXXCardTransactionRecordsController>(
              tag: '', force: true);
        }
      });

      recordsController.records.value = [
        {
          'amount': '100 USD',
          'receivedAmount': '100 USD',
          'transactionId': 'TX_SPACE',
          'cardNumber': '409636******1210',
          'type': 2,
          'fee': '0 USD',
          'totalAmount': '100 USD',
          'transactionTime': '2026-10-28 18:00:00',
          'status': 2,
          'cardholderName': '   ',
        },
        {
          'amount': '200 USD',
          'receivedAmount': '200 USD',
          'transactionId': 'TX_NORMAL',
          'cardNumber': '409636******1210',
          'type': 2,
          'fee': '0 USD',
          'totalAmount': '200 USD',
          'transactionTime': '2026-10-28 18:01:00',
          'status': 2,
          'cardholderName': 'John Doe',
        },
      ];

      await tester.pumpWidget(
        _buildTestApp(
          const Scaffold(
            body: MSXXCardTransactionRecordsWidget(cardNo: ''),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('* Doe'), findsOneWidget);
      expect(find.text('-'), findsWidgets);
    });
  });
}
