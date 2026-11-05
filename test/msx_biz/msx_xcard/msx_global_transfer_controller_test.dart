import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'support/msx_global_transfer_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MSXGlobalTransferController controller;

  setUp(() {
    Get.reset();
    controller = Get.put(
      MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
    );
  });

  group('MSXGlobalTransferController - 高精度数学截断与转换测试', () {
    test('truncateDecimals 截断逻辑对齐 Web 规范', () {
      expect(MSXGlobalTransferController.truncateDecimals('1.2399', 2), '1.23');
      expect(
          MSXGlobalTransferController.truncateDecimals('7.24589', 3), '7.245');
      expect(MSXGlobalTransferController.truncateDecimals('100', 2), '100');
      expect(MSXGlobalTransferController.truncateDecimals('100.5', 2), '100.5');
      expect(MSXGlobalTransferController.truncateDecimals('', 2), '0');
    });

    test('正向汇率换算与手续费外扣计算', () {
      controller.selectedCurrency.value = {
        'payoutCurrency': 'CNY',
        'exchangeRate': '7.24589', // 截断至3位为 7.245
        'feeRate': '0.5', // 0.5%
        'fixedFee': '2.00', // 固定 2.00 USD
        'minQuota': '10',
        'maxQuota': '50000',
      };
      controller.accountBalance.value = '1000.00';

      // 用户输入 100 USD
      controller.onSendAmountChanged('100.00');

      // 接收金额: 100.00 * 7.245 = 724.5
      expect(controller.receiveNumber.value, '724.5');

      // 手续费: (100 * 0.5%) + 2.00 = 0.5 + 2.00 = 2.5
      expect(controller.feeAmount.value, '2.5');

      // 外扣实际总扣减: 100.00 + 2.5 = 102.50
      expect(controller.totalDeductionAmount.value, '102.50');
      expect(controller.isOverBalance, false);
    });

    test('反向换算：输入到账法币金额反推发送 USD 金额', () {
      controller.selectedCurrency.value = {
        'payoutCurrency': 'CNY',
        'exchangeRate': '7.24589', // 截断至 7.245
        'feeRate': '0.5',
        'fixedFee': '2.00',
      };
      controller.accountBalance.value = '1000.00';

      // 用户反向输入目标法币 724.50
      controller.onReceiveAmountChanged('724.50');

      // 反推: 724.50 / 7.245 = 100.00
      expect(controller.sendNumber.value, '100.00');
      expect(controller.feeAmount.value, '2.5');
      expect(controller.totalDeductionAmount.value, '102.50');
    });

    test('100% 全部：内扣模式精确扣减与净发送额计算', () {
      controller.selectedCurrency.value = {
        'payoutCurrency': 'CNY',
        'exchangeRate': '7.245',
        'feeRate': '1.0', // 1.0%
        'fixedFee': '1.00',
      };
      // 账户余额 100.00
      controller.accountBalance.value = '100.00';

      // 用户点击 100% 全部
      controller.onPercentSelected(1.0);

      expect(controller.isInternalDeduct.value, true);

      // 手续费以余额 100.00 为基数: (100 * 1%) + 1 = 2
      expect(controller.feeAmount.value, '2');

      // 输入框展示净发送额: 100.00 - 2.00 = 98
      expect(controller.sendNumber.value, '98');

      // 总扣款恰好等于余额: 100.00
      expect(controller.totalDeductionAmount.value, '100.00');

      // 接收金额以净发送额计算: 98 * 7.245 = 710.01
      expect(controller.receiveNumber.value, '710.01');
      expect(controller.isOverBalance, false);
    });

    test('余额不足判定与步骤一校验', () {
      controller.selectedCurrency.value = {
        'payoutCurrency': 'CNY',
        'exchangeRate': '7.245',
        'feeRate': '1.0',
        'fixedFee': '1.00',
      };
      controller.accountBalance.value = '50.00';

      controller.onSendAmountChanged('100.00');
      // 总扣减为 102.00 > 50.00
      expect(controller.isOverBalance, true);

      final err = controller.validateStepOne();
      expect(err, 'insufficient_xcard_balance');
    });

    test('步骤二与步骤三付款人/收款人选择与拒绝状态校验', () {
      // 初始无付款人
      controller.payerList.value = [];
      controller.selectedPayer.value = null;
      expect(controller.validateStepTwo(), 'please_add_sender_first');

      // 选中的付款人被拒绝
      controller.payerList.value = [
        {'id': 1, 'status': 'rejected', 'reason': '证件模糊'}
      ];
      controller.selectedPayer.value = controller.payerList.first;
      expect(controller.validateStepTwo(), 'kyc_rejected');

      // 正常付款人通过
      controller.selectedPayer.value = {'id': 2, 'status': 'pass_audit'};
      expect(controller.validateStepTwo(), null);

      // 收款人校验
      controller.payeeList.value = [];
      controller.selectedPayee.value = null;
      expect(controller.validateStepThree(), 'please_add_payee_first');

      controller.payeeList.value = [
        {'id': 10, 'status': 'rejected'}
      ];
      controller.selectedPayee.value = controller.payeeList.first;
      expect(controller.validateStepThree(), 'payee_kyc_rejected');

      controller.selectedPayee.value = {'id': 11, 'status': 'pass_audit'};
      expect(controller.validateStepThree(), null);
    });

    test('步骤四动态必填表单校验', () {
      controller.commonFields.value = [
        {
          'fieldName': 'purposeOfRemittance',
          'fieldTitle': '汇款用途',
          'mandatory': true,
        },
        {
          'fieldName': 'remittanceSourceOfFunds',
          'fieldTitle': '资金来源',
          'mandatory': false,
        }
      ];

      // 未填写必填项
      controller.purposeFormValues.clear();
      expect(controller.validateStepFour(), '汇款目的不能为空');

      // 填写必填项后校验通过
      controller.purposeFormValues['purposeOfRemittance'] = '1';
      expect(controller.validateStepFour(), null);
    });

    test('四步流程状态流转 nextStep 与 prevStep', () {
      controller.selectedCurrency.value = {
        'payoutCurrency': 'CNY',
        'exchangeRate': '7.245',
        'feeRate': '0.5',
        'fixedFee': '1.00',
      };
      controller.accountBalance.value = '1000.00';
      controller.onSendAmountChanged('100.00');

      expect(controller.currentStep.value, 1);

      // 第一步校验通过，流转至第二步
      final step1Success = controller.nextStep();
      expect(step1Success, true);
      expect(controller.currentStep.value, 2);

      // 第二步设置付款人
      controller.payerList.value = [
        {'id': 1, 'status': 'pass_audit'}
      ];
      controller.selectedPayer.value = controller.payerList.first;
      final step2Success = controller.nextStep();
      expect(step2Success, true);
      expect(controller.currentStep.value, 3);

      // 第三步设置收款人
      controller.payeeList.value = [
        {'id': 10, 'status': 'pass_audit'}
      ];
      controller.selectedPayee.value = controller.payeeList.first;
      final step3Success = controller.nextStep();
      expect(step3Success, true);
      expect(controller.currentStep.value, 4);

      // 后退至第三步
      controller.prevStep();
      expect(controller.currentStep.value, 3);
    });
  });

  group('MSXGlobalTransferController & Strings - 边界、竞态与契约修复回归测试', () {
    tearDown(() => MSXAppInfoManager().appInfo = null);

    test(
        'fetchAccountBalance 读取 fundAccount/balances 的 walletBalance，覆盖空资产、异常与并发防覆盖',
        () async {
      final mockRepo = MockGlobalTransferRepository()
        ..fundAccountBalancesResponse = {
          'biz': 'spot',
          'code': 200,
          'data': {
            'totalUsdtAmount': '839.8600',
            'assets': [
              {'currency': 'btc', 'walletBalance': '0.01051401'},
              {
                'currency': 'USDT',
                'totalAmount': '839.86000000',
                'walletBalance': '809.56990000',
                'frozen': '30.30000000',
              },
            ],
          },
        };
      final ctrl = MSXGlobalTransferController(repository: mockRepo);
      await ctrl.fetchAccountBalance();
      // 必须取 USDT 的 walletBalance 截断两位小数 (809.56)，不误取含冻结的 totalAmount (839.86)
      expect(ctrl.accountBalance.value, '809.56');
      expect(ctrl.balanceLoadError.value, isFalse);

      // 合法空 USDT 资产列表按 0.00 可用处理且不标记错误
      mockRepo.fundAccountBalancesResponse = {
        'totalUsdtAmount': '0.0000',
        'assets': [],
      };
      await ctrl.fetchAccountBalance();
      expect(ctrl.accountBalance.value, '0.00');
      expect(ctrl.balanceLoadError.value, isFalse);

      // 非法响应结构重置旧余额并标记 balanceLoadError，避免残留上一笔余额或伪装成功
      ctrl.accountBalance.value = '809.56';
      mockRepo.fundAccountBalancesResponse = {'assets': 'invalid'};
      await ctrl.fetchAccountBalance();
      expect(ctrl.accountBalance.value, '0.00');
      expect(ctrl.balanceLoadError.value, isTrue);

      // 并发请求竞态保护：旧慢请求晚返回时不得覆盖新请求结果
      final firstCompleter = Completer<dynamic>();
      final secondCompleter = Completer<dynamic>();
      int callSeq = 0;
      mockRepo.onGetFundAccountBalances = ([_]) =>
          (++callSeq == 1) ? firstCompleter.future : secondCompleter.future;

      final firstFuture = ctrl.fetchAccountBalance();
      final secondFuture = ctrl.fetchAccountBalance();
      secondCompleter.complete({
        'assets': [
          {'currency': 'usdt', 'walletBalance': '809.56000000'}
        ]
      });
      await secondFuture;
      expect(ctrl.accountBalance.value, '809.56');

      firstCompleter.complete({
        'assets': [
          {'currency': 'usdt', 'walletBalance': '12.34000000'}
        ]
      });
      await firstFuture;
      expect(ctrl.accountBalance.value, '809.56');
    });

    test('反向编辑接收金额后切换币种与无效汇率：重算或清空 sendNumber，杜绝旧金额残留', () {
      controller.accountBalance.value = '5000.00';
      controller.selectedCurrency.value = {
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.500',
        'feeRate': '1.0',
        'fixedFee': '1.00',
      };
      controller.onReceiveAmountChanged('150.00');
      expect(controller.sendNumber.value, '100.00');

      // 切换币种时保持当前编辑维度重算发送金额与手续费
      controller.selectCurrency({
        'payoutCurrency': 'CAD',
        'exchangeRate': '2.000',
        'feeRate': '1.0',
        'fixedFee': '2.00',
      });
      expect(controller.receiveNumber.value, '150.00');
      expect(controller.sendNumber.value, '75.00');
      expect(controller.feeAmount.value, '2.75');

      // 切换到汇率为 0 的异常币种时清空发送金额并拦截步骤一校验
      controller.selectCurrency({'payoutCurrency': 'EUR', 'exchangeRate': '0'});
      expect(controller.sendNumber.value, '');
      expect(controller.feeAmount.value, '0.00');
      expect(controller.validateStepOne(), 'please_select_exchange_currency');

      // 100% 全部内扣模式下切换币种同步重算净发送额与到账额
      controller.accountBalance.value = '200.00';
      controller.selectCurrency({
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.500',
        'feeRate': '1.0',
        'fixedFee': '1.00',
      });
      controller.onPercentSelected(1.0);
      expect(controller.sendNumber.value, '197');
      controller.selectCurrency({
        'payoutCurrency': 'CAD',
        'exchangeRate': '2.000',
        'feeRate': '2.0',
        'fixedFee': '1.00',
      });
      expect(controller.sendNumber.value, '195');
      expect(controller.receiveNumber.value, '390');
      expect(controller.totalDeductionAmount.value, '200.00');
    });

    test('validateStepOne 使用 Decimal 精确校验最小/最大限额边界，validateStepTwo 拦截 CNY 身份证',
        () {
      controller.accountBalance.value = '500000.00';
      controller.selectedCurrency.value = {
        'payoutCurrency': 'CNY',
        'exchangeRate': '1.000',
        'feeRate': '0',
        'fixedFee': '0',
        'minQuota': '50.00',
        'maxQuota': '100000.00',
      };
      controller.onSendAmountChanged('49.99');
      expect(controller.validateStepOne(), 'minimum_limit_not_met');
      controller.onSendAmountChanged('50.00');
      expect(controller.validateStepOne(), isNull);
      controller.onSendAmountChanged('100000.00');
      expect(controller.validateStepOne(), isNull);
      controller.onSendAmountChanged('100000.01');
      expect(controller.validateStepOne(), 'maximum_limit_exceeded');

      // 步骤二：CNY 收款币种下中国身份证限制（覆盖枚举 valueId 反查与 JSON 字符串 extData）
      controller.idTypeSelectValues.value = [
        {'valueId': '1', 'value': 'Passport'},
        {'valueId': '2', 'value': 'Identification Card'},
      ];
      final idCardPayer = {
        'id': 101,
        'status': 'pass_audit',
        'extData': jsonEncode({'senderIdType': '2'}),
      };
      final passportPayer = {
        'id': 102,
        'status': 'pass_audit',
        'extData': {'senderIdType': '1'},
      };
      controller.payerList.value = [idCardPayer, passportPayer];
      controller.selectedPayer.value = idCardPayer;
      expect(controller.validateStepTwo(), 'fee_rate_cny_id_card_restriction');

      controller.selectedPayer.value = passportPayer;
      expect(controller.validateStepTwo(), isNull);

      controller.selectedCurrency.value = {
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.500'
      };
      controller.selectedPayer.value = idCardPayer;
      expect(controller.validateStepTwo(), isNull);
    });

    test('submitTransfer 提交前全步复核、extData ID 回退提取与并发防重锁', () async {
      final mockRepo = MockGlobalTransferRepository();
      final submitCompleter = Completer<dynamic>();
      int transferCallCount = 0;
      mockRepo.onTransfer = (data) {
        transferCallCount++;
        return submitCompleter.future;
      };
      final ctrl = MSXGlobalTransferController(repository: mockRepo);
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');

      await expectLater(
        () => ctrl.submitTransfer(twoFACode: '123456'),
        throwsA(isA<MSXGlobalTransferValidationException>()),
      );
      expect(transferCallCount, 0);

      ctrl.accountBalance.value = '1000.00';
      ctrl.selectedCurrency.value = {
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.500',
        'feeRate': '1.0',
        'fixedFee': '1.00',
        'minQuota': '10',
        'maxQuota': '10000',
      };
      ctrl.onSendAmountChanged('100.00');
      ctrl.payerList.value = [
        {
          'status': 'pass_audit',
          'extData': {'senderId': 'S_EXT_01'}
        }
      ];
      ctrl.selectedPayer.value = ctrl.payerList.first;
      ctrl.payeeList.value = [
        {
          'status': 'pass_audit',
          'extData': {'receiverId': 'R_EXT_02'}
        }
      ];
      ctrl.selectedPayee.value = ctrl.payeeList.first;
      ctrl.commonFields.value = [
        {'fieldName': 'purposeOfRemittance', 'required': true},
        {'fieldName': 'relationshipWithReceiver', 'required': true},
        {'fieldName': 'remark', 'required': true},
      ];
      ctrl.purposeFormValues.assignAll({
        'purposeOfRemittance': '1',
        'relationshipWithReceiver': '2',
        'remark': 'tuition fee',
      });

      final firstCall = ctrl.submitTransfer(twoFACode: '654321');
      final duplicateCall = await ctrl.submitTransfer(twoFACode: '654321');
      expect(duplicateCall, isNull);
      expect(transferCallCount, 1);

      submitCompleter.complete({'merchantOrderNo': 'ORD_OK_99'});
      final firstRes = await firstCall;
      expect(firstRes['merchantOrderNo'], 'ORD_OK_99');
      expect(mockRepo.lastTransferParams?['senderId'], 'S_EXT_01');
      expect(mockRepo.lastTransferParams?['receiverId'], 'R_EXT_02');
      expect(mockRepo.lastTransferParams?['lang'], 'en');
      expect(mockRepo.lastTransferParams?['remark'], 'tuition fee');
      expect(ctrl.isSubmitting.value, isFalse);
    });
  });
}
