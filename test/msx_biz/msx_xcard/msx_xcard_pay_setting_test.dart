import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_pay_setting_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_pay_setting_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_pay_setting_page.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

/// 支付设置可编程仓储桩：隔离网络层，支持验证字段兼容、异常脱敏与成功后重拉校准
class PaySettingFakeRepository extends MSXXCardRepository {
  Future<dynamic> Function(Map<String, dynamic> data)? onGetNoPinLimitInfo;
  Future<dynamic> Function(Map<String, dynamic> data)? onSendOtp;
  Future<dynamic> Function(Map<String, dynamic> data)? onChangePin;
  Future<dynamic> Function(Map<String, dynamic> data)? onSetNoPinLimit;

  int getNoPinLimitCallCount = 0;
  Map<String, dynamic>? lastSendOtpParams;
  Map<String, dynamic>? lastChangePinParams;
  Map<String, dynamic>? lastSetLimitParams;

  @override
  Future<dynamic> getNoPinLimitInfo(Map<String, dynamic> data) async {
    getNoPinLimitCallCount++;
    if (onGetNoPinLimitInfo != null) {
      return onGetNoPinLimitInfo!(data);
    }
    return <String, dynamic>{
      'noPinPaymentAmounCurrent': 150,
      'noPinPaymentAmountMin': 0,
      'noPinPaymentAmountMax': 2000,
    };
  }

  @override
  Future<dynamic> changeCardPinOTP(Map<String, dynamic> data) async {
    lastSendOtpParams = data;
    if (onSendOtp != null) {
      return onSendOtp!(data);
    }
    return <String, dynamic>{'code': 0, 'msg': 'ok'};
  }

  @override
  Future<dynamic> changeCardPin(Map<String, dynamic> data) async {
    lastChangePinParams = data;
    if (onChangePin != null) {
      return onChangePin!(data);
    }
    return <String, dynamic>{'code': 0, 'msg': 'ok'};
  }

  @override
  Future<dynamic> setNoPinLimit(Map<String, dynamic> data) async {
    lastSetLimitParams = data;
    if (onSetNoPinLimit != null) {
      return onSetNoPinLimit!(data);
    }
    return <String, dynamic>{'code': 0, 'msg': 'ok'};
  }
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

  group('MSXXCardPaySettingController - 字段兼容、纯函数校验与写操作契约测试', () {
    test('MSXXCardNoPinLimitInfo 兼容历史拼写差异，空响应或上下限反转时返回 null 标记 loadError',
        () async {
      // 1. 历史缺少字母 t 的字段名 noPinPaymentAmounCurrent（Web PaySetting.jsx 契约）
      final legacy = MSXXCardNoPinLimitInfo.tryParse(<String, dynamic>{
        'noPinPaymentAmounCurrent': '180.00',
        'noPinPaymentAmountMin': 10,
        'noPinPaymentAmountMax': 1500,
      });
      expect(legacy, isNotNull);
      expect(legacy!.currentAmount.toString(), '180');
      expect(legacy.minAmount.toString(), '10');
      expect(legacy.maxAmount.toString(), '1500');

      // 2. 标准拼写且包裹在 data 信封内
      final standard = MSXXCardNoPinLimitInfo.tryParse(<String, dynamic>{
        'code': 0,
        'data': <String, dynamic>{
          'noPinPaymentAmountCurrent': 320,
          'noPinPaymentAmountMin': 0,
          'noPinPaymentAmountMax': 2000,
        },
      });
      expect(standard, isNotNull);
      expect(standard!.currentAmount.toString(), '320');

      // 3. 空 Map、非 0 code 或 min > max 异常配置均返回 null
      expect(MSXXCardNoPinLimitInfo.tryParse(<String, dynamic>{}), isNull);
      expect(
        MSXXCardNoPinLimitInfo.tryParse(<String, dynamic>{
          'code': 500,
          'data': <String, dynamic>{'noPinPaymentAmounCurrent': 100},
        }),
        isNull,
      );
      expect(
        MSXXCardNoPinLimitInfo.tryParse(<String, dynamic>{
          'noPinPaymentAmountMin': 3000,
          'noPinPaymentAmountMax': 2000,
        }),
        isNull,
      );

      // 4. Controller 在异常响应时标记 loadError 并拒绝免密额度校验通过
      final repo = PaySettingFakeRepository()
        ..onGetNoPinLimitInfo = (_) async => <String, dynamic>{};
      final ctrl = MSXXCardPaySettingController(
        cardNo: 'CARD_NO_1210',
        repository: repo,
      );
      await ctrl.fetchNoPinLimitInfo();

      expect(ctrl.loadError.value, isTrue);
      expect(ctrl.hasLoadedLimit.value, isFalse);
      expect(ctrl.isLimitAmountValid('100'), isFalse);
    });

    test('validatePinRule 与 isLimitAmountValid 纯函数覆盖所有规则与边界值', () async {
      // PIN 长度与数字格式校验
      expect(
        MSXXCardPaySettingController.validatePinRule('12345'),
        MSXXCardPinValidationError.invalidLength,
      );
      expect(
        MSXXCardPaySettingController.validatePinRule('12ab56'),
        MSXXCardPinValidationError.invalidLength,
      );

      // 连续 6 位相同数字
      expect(
        MSXXCardPaySettingController.validatePinRule('000000'),
        MSXXCardPinValidationError.consecutiveRepeat,
      );
      expect(
        MSXXCardPaySettingController.validatePinRule('888888'),
        MSXXCardPinValidationError.consecutiveRepeat,
      );

      // 递增或递减顺序数字
      expect(
        MSXXCardPaySettingController.validatePinRule('123456'),
        MSXXCardPinValidationError.sequential,
      );
      expect(
        MSXXCardPaySettingController.validatePinRule('987654'),
        MSXXCardPinValidationError.sequential,
      );

      // AABBCC 重复片段
      expect(
        MSXXCardPaySettingController.validatePinRule('112233'),
        MSXXCardPinValidationError.repeatedSegment,
      );

      // 合规 6 位 PIN 码
      expect(MSXXCardPaySettingController.validatePinRule('852963'), isNull);
      expect(MSXXCardPaySettingController.validatePinRule('394817'), isNull);

      // 免密额度范围校验（[50, 1500]）
      final repo = PaySettingFakeRepository()
        ..onGetNoPinLimitInfo = (_) async => <String, dynamic>{
              'noPinPaymentAmountCurrent': '200',
              'noPinPaymentAmountMin': '50',
              'noPinPaymentAmountMax': '1500',
            };
      final ctrl = MSXXCardPaySettingController(
        cardNo: 'CARD_NO_1210',
        repository: repo,
      );
      await ctrl.fetchNoPinLimitInfo();

      expect(ctrl.isLimitAmountValid(''), isFalse);
      expect(ctrl.isLimitAmountValid('abc'), isFalse);
      expect(ctrl.isLimitAmountValid('49'), isFalse);
      expect(ctrl.isLimitAmountValid('50'), isTrue);
      expect(ctrl.isLimitAmountValid('1500'), isTrue);
      expect(ctrl.isLimitAmountValid('1501'), isFalse);
    });

    test(
        'sendOtp / submitChangePin / submitNoPinLimit 拒绝 null 与非 0 响应，脱敏通用异常并在修改额度后重拉校准',
        () async {
      int currentServerLimit = 150;
      final repo = PaySettingFakeRepository()
        ..onGetNoPinLimitInfo = (_) async => <String, dynamic>{
              'noPinPaymentAmounCurrent': currentServerLimit,
              'noPinPaymentAmountMin': 0,
              'noPinPaymentAmountMax': 2000,
            };

      final ctrl = MSXXCardPaySettingController(
        cardNo: 'CARD_NO_1210',
        repository: repo,
      );
      await ctrl.fetchNoPinLimitInfo();
      expect(ctrl.currentLimitValue.value, '150');

      // 1. sendOtp 通用异常绝不暴露 Exception.toString() 或硬编码 'Error'
      repo.onSendOtp = (_) async => throw Exception('smtp secret password');
      final otpErr = await ctrl.sendOtp('changePayPIN');
      expect(otpErr, '操作失败，请稍后重试');
      expect(otpErr!.contains('smtp'), isFalse);

      // 2. submitChangePin 捕获 MSXJCBizError 时透出可读业务错误文案
      repo.onChangePin = (_) async => throw MSXJCBizError.jc3(
            requestOptions:
                dio.RequestOptions(path: '/api/xcard/card/revise/pin'),
            code: '4002',
            ma: const <dynamic>[],
            reason: '邮箱验证码不正确',
          );
      final pinBizErr = await ctrl.submitChangePin(
        pin: '852963',
        emailCode: '123456',
      );
      expect(pinBizErr, '邮箱验证码不正确');

      // 3. submitNoPinLimit 返回 null 或无 code 的空 Map 时必须失败且不篡改本地额度
      repo.onSetNoPinLimit = (_) async => null;
      final nullLimitErr = await ctrl.submitNoPinLimit(
        amount: '600',
        emailCode: '123456',
      );
      expect(nullLimitErr, '操作失败，请稍后重试');
      expect(ctrl.currentLimitValue.value, '150');

      // 4. submitNoPinLimit 返回 code == 0 时成功更新额度并重新调用 getNoPinLimitInfo 校准服务端真实值
      final countBefore = repo.getNoPinLimitCallCount;
      repo.onSetNoPinLimit = (data) async {
        // 模拟服务端按提交值落库为 600
        currentServerLimit = int.parse(data['noPinPaymentAmount'].toString());
        return <String, dynamic>{'code': 0, 'msg': 'success'};
      };
      final okErr = await ctrl.submitNoPinLimit(
        amount: '600',
        emailCode: '123456',
      );
      expect(okErr, isNull);
      expect(repo.getNoPinLimitCallCount, countBefore + 1);
      expect(ctrl.currentLimitValue.value, '600');
    });
  });

  group('MSXXCardPaySettingPage & BottomSheet - 加载失败重试与提交失败保持弹窗测试', () {
    testWidgets('免密额度加载失败时展示 -- 与重试条并拦截打开弹窗，点击重试成功后恢复正常并展示最新额度',
        (tester) async {
      bool shouldFail = true;
      final repo = PaySettingFakeRepository()
        ..onGetNoPinLimitInfo = (_) async {
          if (shouldFail) {
            throw Exception('timeout');
          }
          return <String, dynamic>{
            'noPinPaymentAmountCurrent': 260,
            'noPinPaymentAmountMin': 0,
            'noPinPaymentAmountMax': 2000,
          };
        };

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardPaySettingPage(
            cardNo: 'CARD_NO_1210',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 初次加载失败：展示 -- 与重试按钮
      expect(find.text('--'), findsOneWidget);
      expect(find.text('数据加载失败，请点击重试'), findsOneWidget);
      expect(
        find.byKey(const Key('xcard_pay_setting_retry_btn')),
        findsOneWidget,
      );

      // 失败态下点击“免密支付额度”行不会打开带有假默认范围的弹窗
      await tester.tap(find.byKey(const Key('xcard_pay_setting_limit_row')));
      await tester.pumpAndSettle();
      expect(find.byType(MSXXCardPaySettingBottomSheet), findsNothing);

      // 恢复接口后点击重试按钮，成功渲染 $260
      shouldFail = false;
      await tester.tap(find.byKey(const Key('xcard_pay_setting_retry_btn')));
      await tester.pumpAndSettle();

      expect(find.text('\$260'), findsOneWidget);
      expect(find.text('数据加载失败，请点击重试'), findsNothing);

      // 此时点击“免密支付额度”行正常弹出弹窗；若提交返回业务失败则保留弹窗并展示错误文案
      repo.onSetNoPinLimit = (_) async => <String, dynamic>{
            'code': 4009,
            'msg': '验证码已失效',
          };
      await tester.tap(find.byKey(const Key('xcard_pay_setting_limit_row')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(MSXXCardPaySettingBottomSheet), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('xcard_pay_setting_otp_pinput')),
        '123456',
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.enterText(
        find.byKey(const Key('xcard_pay_setting_limit_field')),
        '500',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump(const Duration(milliseconds: 300));

      // 提交失败：弹窗不关闭，内联显示“验证码已失效”，页面额度仍保持 $260
      expect(find.byType(MSXXCardPaySettingBottomSheet), findsOneWidget);
      expect(find.text('验证码已失效'), findsOneWidget);
      expect(find.text('\$260'), findsOneWidget);
    });
  });
}
