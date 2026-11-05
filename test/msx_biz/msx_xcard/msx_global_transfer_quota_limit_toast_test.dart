import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_purpose_step_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';

/// 隔离真实网络请求的私有测试桩，所有未显式覆盖的请求由空 getHandler / postHandler 拦截
class _FakeQuotaTransferRepository extends MSXGlobalTransferRepository {
  _FakeQuotaTransferRepository()
      : super(
          getHandler: ({required path, queryParameters, headers}) async => null,
          postHandler: ({required path, data, headers}) async => null,
        );

  @override
  Future<MSXXCard2FaExchangeResult> exchangeGoogle2FaCode(
    String googleCode, {
    String? faBizType,
  }) {
    return MSXXCard2FaService(
      getHandler: ({
        required String path,
        Map<String, dynamic>? queryParameters,
      }) async {
        if (path == MSXXCard2FaService.getFaCheckItemPath) {
          return <String, dynamic>{
            'faCheckId': 'fa_check_mock_000000000000000004',
            'faType': 2,
            'faLastEnable': false,
            'faItems': <Map<String, dynamic>>[
              <String, dynamic>{
                'validateItemType': 2,
                'priority': 1,
                'msgType': 'USER_2011',
              },
            ],
          };
        }
        if (path == MSXXCard2FaService.checkSendCodePath) {
          return true;
        }
        if (path == MSXXCard2FaService.getFaResultV2Path) {
          return <String, dynamic>{
            'faResultId': 'fa_res_quota_test_00000000000001',
          };
        }
        return null;
      },
    ).exchangeGoogleCode(googleCode, faBizType: faBizType);
  }

  @override
  Future<dynamic> getFundAccountBalances([
    Map<String, dynamic>? queryParameters,
  ]) async =>
      {
        'totalUsdtAmount': '500000.0000',
        'assets': [
          {'currency': 'usdt', 'walletBalance': '500000.00000000'},
        ],
      };

  @override
  Future<dynamic> getAvailableCurrencies([Map<String, dynamic>? data]) async =>
      {
        'currencies': [
          {
            'payoutCurrency': 'CAD',
            'currencyNameZh': '加元',
            'currencyNameEn': 'Canadian Dollar',
            'exchangeRate': '1.360',
            'feeRate': '0.5',
            'fixedFee': '2.00',
            'minQuota': '500',
            'maxQuota': '50000',
          },
        ],
      };

  @override
  Future<dynamic> getClientSenders([Map<String, dynamic>? data]) async => {
        'records': [
          {
            'id': 101,
            'status': 'pass_audit',
            'extData': {
              'senderFirstName': 'Alice',
              'senderLastName': 'Wang',
            },
          },
        ],
      };

  @override
  Future<dynamic> getClientReceivers([Map<String, dynamic>? data]) async => {
        'records': [
          {
            'id': 202,
            'status': 'pass_audit',
            'extData': {
              'receiverFirstName': 'Bob',
              'receiverLastName': 'Chen',
            },
          },
        ],
      };

  @override
  Future<dynamic> getAvailableFieldParams([Map<String, dynamic>? data]) async =>
      {
        'fieldParams': [
          {
            'fieldName': 'purposeOfRemittance',
            'fieldTitle': '汇款目的',
            'fieldUserType': 'common',
            'mandatory': true,
          },
          {
            'fieldName': 'relationshipWithReceiver',
            'fieldTitle': '与收款人关系',
            'fieldUserType': 'common',
            'mandatory': true,
          },
          {
            'fieldName': 'remark',
            'fieldTitle': '附言',
            'fieldUserType': 'common',
            'mandatory': true,
          },
        ],
      };

  @override
  Future<dynamic> getTransactionList(Map<String, dynamic> data) async =>
      {'records': [], 'total': 0};
}

/// 构建指定 Locale 的测试宿主容器
Widget _buildLocaleApp(Locale locale, Widget child) => MaterialApp(
      locale: locale,
      supportedLocales: const [
        Locale('zh'),
        Locale('zh', 'TW'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    );

void main() {
  tearDown(Get.reset);

  group('全球速汇最小/最大限额提示文案完整性测试 (resolveValidationErrorMessage)', () {
    testWidgets('简中/繁中/英文下最小限额与最大限额提示均拼接 Decimal 规范化金额与目标币种单位', (tester) async {
      final repo = _FakeQuotaTransferRepository();
      final ctrl = Get.put(MSXGlobalTransferController(repository: repo));
      await ctrl.initData();
      ctrl.selectedCurrency.value = {
        'payoutCurrency': 'CAD',
        'exchangeRate': '1.360',
        'minQuota': '500.00',
        'maxQuota': '50000.00',
      };

      late BuildContext zhCtx;
      await tester.pumpWidget(_buildLocaleApp(
        const Locale('zh'),
        Builder(builder: (ctx) {
          zhCtx = ctx;
          return const SizedBox.shrink();
        }),
      ));
      expect(
        ctrl.resolveValidationErrorMessage(zhCtx, 'minimum_limit_not_met'),
        '最小限额不能低于：500 CAD',
      );
      expect(
        ctrl.resolveValidationErrorMessage(zhCtx, 'maximum_limit_exceeded'),
        '最大限额不能超过：50000 CAD',
      );
      expect(
        ctrl.resolveValidationErrorMessage(
            zhCtx, 'please_enter_valid_send_amount'),
        '请输入有效的发送金额',
      );

      late BuildContext twCtx;
      await tester.pumpWidget(_buildLocaleApp(
        const Locale('zh', 'TW'),
        Builder(builder: (ctx) {
          twCtx = ctx;
          return const SizedBox.shrink();
        }),
      ));
      expect(
        ctrl.resolveValidationErrorMessage(twCtx, 'minimum_limit_not_met'),
        '最小限額不能低於：500 CAD',
      );
      expect(
        ctrl.resolveValidationErrorMessage(twCtx, 'maximum_limit_exceeded'),
        '最大限額不能超過：50000 CAD',
      );

      late BuildContext enCtx;
      await tester.pumpWidget(_buildLocaleApp(
        const Locale('en'),
        Builder(builder: (ctx) {
          enCtx = ctx;
          return const SizedBox.shrink();
        }),
      ));
      expect(
        ctrl.resolveValidationErrorMessage(enCtx, 'minimum_limit_not_met'),
        'The minimum limit cannot be lower than：500 CAD',
      );
      expect(
        ctrl.resolveValidationErrorMessage(enCtx, 'maximum_limit_exceeded'),
        'The maximum limit cannot exceed：50000 CAD',
      );
    });

    testWidgets('当币种或限额字段缺失时安全回退为基础多语言文案，不拼接空冒号', (tester) async {
      final repo = _FakeQuotaTransferRepository();
      final ctrl = Get.put(MSXGlobalTransferController(repository: repo));
      await ctrl.initData();
      ctrl.selectedCurrency.value = null;

      late BuildContext zhCtx;
      await tester.pumpWidget(_buildLocaleApp(
        const Locale('zh'),
        Builder(builder: (ctx) {
          zhCtx = ctx;
          return const SizedBox.shrink();
        }),
      ));
      expect(
        ctrl.resolveValidationErrorMessage(zhCtx, 'minimum_limit_not_met'),
        '最小限额不能低于',
      );

      ctrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      expect(
        ctrl.resolveValidationErrorMessage(zhCtx, 'maximum_limit_exceeded'),
        '最大限额不能超过',
      );
    });

    testWidgets('步骤一点击下一步触发最小/最大限额拦截时保持在步骤一，步骤四谷歌验证弹窗完整展示带金额与币种的限额报错',
        (tester) async {
      final repo = _FakeQuotaTransferRepository();
      final ctrl = Get.put(MSXGlobalTransferController(repository: repo));
      await ctrl.initData();

      await tester.pumpWidget(
        _buildLocaleApp(const Locale('zh'), const MSXGlobalTransferPage()),
      );
      await tester.pumpAndSettle();

      // 1. 输入低于 minQuota (500 CAD) 的发送金额：100 USD * 1.36 = 136 CAD < 500 CAD
      ctrl.onSendAmountChanged('100');
      expect(ctrl.receiveNumber.value, '136');
      expect(ctrl.validateStepOne(), 'minimum_limit_not_met');

      await tester.tap(find.text('下一步'));
      await tester.pump();
      expect(ctrl.currentStep.value, 1);

      // 2. 进入步骤四后若接收金额低于最小限额，在谷歌 2FA 弹窗确认时展示完整 "最小限额不能低于：500 CAD"
      ctrl.selectedPayer.value = ctrl.payerList.first;
      ctrl.selectedPayee.value = ctrl.payeeList.first;
      ctrl.onPurposeFieldChanged('purposeOfRemittance', '1');
      ctrl.onPurposeFieldChanged('relationshipWithReceiver', '2');
      ctrl.onPurposeFieldChanged('remark', 'tuition');
      ctrl.currentStep.value = 4;
      await tester.pumpAndSettle();

      await tester.tap(find.text('下一步'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final sheetState = tester.state<MSXGlobalTransferGoogleVerifySheetState>(
        find.byType(MSXGlobalTransferGoogleVerifySheet),
      );
      sheetState.fillCode('123456');
      await tester.pump();
      await tester.tap(find.byKey(const Key('google_2fa_confirm_btn')));
      await tester.pumpAndSettle();

      expect(find.text('最小限额不能低于：500 CAD'), findsOneWidget);

      // 3. 当接收金额超出 maxQuota (50000 CAD) 时，在谷歌 2FA 弹窗确认时展示完整 "最大限额不能超过：50000 CAD"
      ctrl.onSendAmountChanged('50000');
      expect(ctrl.validateStepOne(), 'maximum_limit_exceeded');
      sheetState.fillCode('654321');
      await tester.pump();
      await tester.tap(find.byKey(const Key('google_2fa_confirm_btn')));
      await tester.pumpAndSettle();

      expect(find.text('最大限额不能超过：50000 CAD'), findsOneWidget);
    });
  });
}
