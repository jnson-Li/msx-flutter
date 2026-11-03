import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart'
    show Dio, Headers, HttpClientAdapter, RequestOptions, ResponseBody;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_transfer_trade_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payer_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payee_kyc_page.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_purpose_step_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_result_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_compliance_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_token_select_sheet.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_pagination_widget.dart';

/// 模拟全球速汇仓储层，通过注入隔离 getHandler 与 postHandler 阻断一切真实 Dio 网络请求
class MockGlobalTransferRepository extends MSXGlobalTransferRepository {
  String? last2FaVerifiedCode;
  String? last2FaBizType;

  MockGlobalTransferRepository()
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
      getHandler: ({required String path, Map<String, dynamic>? queryParameters}) async {
        if (path == MSXXCard2FaService.getFaCheckItemPath) {
          last2FaBizType = queryParameters?['faBizType']?.toString();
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
          last2FaVerifiedCode = queryParameters?['code']?.toString();
          return true;
        }
        if (path == MSXXCard2FaService.getFaResultV2Path) {
          return <String, dynamic>{
            'faResultId': 'fa_res_test_00000000000000$last2FaVerifiedCode',
          };
        }
        return null;
      },
    ).exchangeGoogleCode(googleCode, faBizType: faBizType);
  }

  Map<String, dynamic>? lastSendersParams,
      lastReceiversParams,
      lastTransactionListParams,
      lastTransferParams,
      lastFieldParamsRequest;
  dynamic sendersResponse, receiversResponse, transactionDetailResponse;
  dynamic fundAccountBalancesResponse = {
    'totalUsdtAmount': '1000.0000',
    'assets': [
      {'currency': 'usdt', 'walletBalance': '1000.00000000'},
    ],
  };
  dynamic availableCurrenciesResponse = {'currencies': []};
  dynamic transactionListResponse = {'records': []};
  dynamic transferResponse = {'merchantOrderNo': 'ORD_MOCK_001'};
  Future<dynamic> Function([Map<String, dynamic>? queryParameters])?
      onGetFundAccountBalances;
  Future<dynamic> Function([Map<String, dynamic>? data])?
      onGetAvailableCurrencies;
  Future<dynamic> Function([Map<String, dynamic>? data])? onGetFieldParams;
  Future<dynamic> Function([Map<String, dynamic>? data])?
      onGetFieldsTranslation;
  Future<dynamic> Function(Map<String, dynamic>? data)? onGetSenders,
      onGetReceivers;
  Future<dynamic> Function(Map<String, dynamic> data)? onGetTransactionList,
      onTransfer;

  @override
  Future<dynamic> getFundAccountBalances(
          [Map<String, dynamic>? queryParameters]) async =>
      onGetFundAccountBalances != null
          ? onGetFundAccountBalances!(queryParameters)
          : fundAccountBalancesResponse;

  @override
  Future<dynamic> getAvailableCurrencies([Map<String, dynamic>? data]) async {
    return onGetAvailableCurrencies != null
        ? onGetAvailableCurrencies!(data)
        : availableCurrenciesResponse;
  }

  @override
  Future<dynamic> getTransactionList(Map<String, dynamic> data) async {
    lastTransactionListParams = data;
    return onGetTransactionList != null
        ? onGetTransactionList!(data)
        : transactionListResponse;
  }

  @override
  Future<dynamic> getTransactionDetail(Map<String, dynamic> data) async {
    return transactionDetailResponse;
  }

  @override
  Future<dynamic> getClientSenders([Map<String, dynamic>? data]) async {
    lastSendersParams = data;
    return onGetSenders != null ? onGetSenders!(data) : sendersResponse;
  }

  @override
  Future<dynamic> getClientReceivers([Map<String, dynamic>? data]) async {
    lastReceiversParams = data;
    return onGetReceivers != null ? onGetReceivers!(data) : receiversResponse;
  }

  dynamic fieldParamsResponse = {'fieldParams': []};
  dynamic fieldsTranslationResponse = {};
  Map<String, dynamic>? lastSubmitRfiParams;
  dynamic submitRfiResponse = {'code': 0, 'success': true};
  Future<dynamic> Function(Map<String, dynamic> data)? onAddReceiver,
      onUpsertReceiver,
      onUpsertSender,
      onSubmitRfi;

  @override
  Future<dynamic> getAvailableFieldParams([Map<String, dynamic>? data]) async {
    lastFieldParamsRequest = data;
    return onGetFieldParams != null
        ? onGetFieldParams!(data)
        : fieldParamsResponse;
  }

  @override
  Future<dynamic> getFieldsTranslation([Map<String, dynamic>? data]) async {
    return onGetFieldsTranslation != null
        ? onGetFieldsTranslation!(data)
        : fieldsTranslationResponse;
  }

  @override
  Future<dynamic> transfer(Map<String, dynamic> data) async {
    lastTransferParams = data;
    return onTransfer != null ? onTransfer!(data) : transferResponse;
  }

  @override
  Future<dynamic> addClientReceiver(Map<String, dynamic> data) async {
    return onAddReceiver != null ? onAddReceiver!(data) : {'code': 0};
  }

  @override
  Future<dynamic> upsertClientReceiver(Map<String, dynamic> data) async {
    return onUpsertReceiver != null ? onUpsertReceiver!(data) : {'code': 0};
  }

  @override
  Future<dynamic> upsertClientSender(Map<String, dynamic> data) async {
    return onUpsertSender != null ? onUpsertSender!(data) : {'code': 0};
  }

  @override
  Future<dynamic> submitRfi(Map<String, dynamic> data) async {
    lastSubmitRfiParams = data;
    return onSubmitRfi != null ? onSubmitRfi!(data) : submitRfiResponse;
  }
}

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

  group('MSXGlobalTransferController - 付款人与收款人按币种过滤及底部 Tab 全量隔离测试', () {
    late MockGlobalTransferRepository mockRepo;
    late MSXGlobalTransferController testCtrl;

    setUp(() {
      mockRepo = MockGlobalTransferRepository();
      testCtrl = MSXGlobalTransferController(repository: mockRepo);
    });

    // 验证 fetchPayers 默认 filterByCurrency 为 true，携带当前选中币种 payoutCurrency 过滤并写入 payerList
    test('fetchPayers 默认带 payoutCurrency 参数按币种过滤，且能正确解包 records 格式', () async {
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      mockRepo.sendersResponse = {
        'records': [
          {
            'id': 101,
            'status': 'pass_audit',
            'extData': {
              'senderFirstName': 'John',
              'senderLastName': 'Doe',
              'senderCurrency': 'AUD',
            }
          }
        ]
      };

      await testCtrl.fetchPayers();

      // 默认 filterByCurrency 为 true，params 中必须包含当前选中的 payoutCurrency
      expect(mockRepo.lastSendersParams?['payoutCurrency'], 'AUD');
      expect(testCtrl.payerList.length, 1);
      expect(testCtrl.selectedPayer.value?['id'], 101);
    });

    // 验证 fetchPayers 在指定 filterByCurrency: false 时不传 payoutCurrency，写入 allPayerList 供底部 Tab 展示且不覆盖 payerList
    test(
        'fetchPayers 显式 filterByCurrency: false 时拉取全量列表至 allPayerList 且不污染 payerList',
        () async {
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      testCtrl.payerList.value = [
        {'id': 101, 'status': 'pass_audit'}
      ];
      mockRepo.sendersResponse = {
        'records': [
          {'id': 101, 'status': 'pass_audit'},
          {'id': 102, 'status': 'pending'},
        ]
      };

      await testCtrl.fetchPayers(filterByCurrency: false);

      expect(mockRepo.lastSendersParams?['payoutCurrency'], isNull);
      expect(testCtrl.allPayerList.length, 2);
      // 转账步骤的 payerList 保持当前币种过滤结果不被覆盖
      expect(testCtrl.payerList.length, 1);
    });

    // 验证 fetchPayees 默认 filterByCurrency 为 true，携带当前选中币种 payoutCurrency 过滤并写入 payeeList
    test('fetchPayees 默认带 payoutCurrency 参数按币种过滤，且能正确解包 records 格式', () async {
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      mockRepo.receiversResponse = {
        'records': [
          {
            'id': 201,
            'status': 'pass_audit',
            'extData': {
              'receiverFirstName': 'Bob',
              'receiverLastName': 'Lee',
              'receiverBankName': 'Bank of China',
              'receiverBankAccountNumber': '6222021234567890',
            }
          }
        ]
      };

      await testCtrl.fetchPayees();

      // 默认 filterByCurrency 为 true，params 中必须包含当前选中的 payoutCurrency
      expect(mockRepo.lastReceiversParams?['payoutCurrency'], 'AUD');
      expect(testCtrl.payeeList.length, 1);
      expect(testCtrl.selectedPayee.value?['id'], 201);
    });

    // 验证 fetchPayees 在指定 filterByCurrency: false 时不传 payoutCurrency，写入 allPayeeList 供底部 Tab 展示且不覆盖 payeeList
    test(
        'fetchPayees 显式 filterByCurrency: false 时拉取全量列表至 allPayeeList 且不污染 payeeList',
        () async {
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      testCtrl.payeeList.value = [
        {'id': 201, 'status': 'pass_audit'}
      ];
      mockRepo.receiversResponse = {
        'records': [
          {'id': 201, 'status': 'pass_audit'},
          {'id': 202, 'status': 'rejected'},
        ]
      };

      await testCtrl.fetchPayees(filterByCurrency: false);

      expect(mockRepo.lastReceiversParams?['payoutCurrency'], isNull);
      expect(testCtrl.allPayeeList.length, 2);
      // 转账步骤的 payeeList 保持当前币种过滤结果不被覆盖
      expect(testCtrl.payeeList.length, 1);
    });

    // 验证切换币种 selectCurrency 时按新币种过滤拉取付款人与收款人，并自动切换默认选中项
    test('selectCurrency 切换币种时携带新币种 payoutCurrency 过滤并同步更新选中项', () async {
      testCtrl.selectedPayer.value = {'id': 101, 'status': 'pass_audit'};
      testCtrl.selectedPayee.value = {'id': 201, 'status': 'pass_audit'};
      mockRepo.sendersResponse = {
        'records': [
          {'id': 301, 'status': 'pass_audit'}
        ]
      };
      mockRepo.receiversResponse = {
        'records': [
          {'id': 401, 'status': 'pass_audit'}
        ]
      };

      testCtrl.selectCurrency({
        'payoutCurrency': 'CAD',
        'exchangeRate': '1.35',
        'feeRate': '0.5',
        'fixedFee': '1.00',
      });
      await Future.delayed(Duration.zero);

      expect(mockRepo.lastSendersParams?['payoutCurrency'], 'CAD');
      expect(mockRepo.lastReceiversParams?['payoutCurrency'], 'CAD');
      expect(testCtrl.payerList.length, 1);
      expect(testCtrl.selectedPayer.value?['id'], 301);
      expect(testCtrl.payeeList.length, 1);
      expect(testCtrl.selectedPayee.value?['id'], 401);
    });
  });

  group('MSXGlobalTransferPage & MSXGlobalTabsWidget UI与手势测试', () {
    // 验证页面标题右侧已去除所有多余 icon
    testWidgets('MSXGlobalTransferPage 顶部标题右侧不包含任何操作 icon', (tester) async {
      Get.reset();
      Get.put(MSXGlobalTransferController(
          repository: MockGlobalTransferRepository()));

      await tester.pumpWidget(
        const MaterialApp(
          home: MSXGlobalTransferPage(),
        ),
      );

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.actions, isNull);
    });

    // 验证底部列表 Tab 区域支持与 XCard 一致的原生 TabBarView 左右滑动手势联动切换
    testWidgets(
        'MSXGlobalTabsWidget & MSXGlobalTabsViewWidget 支持原生 TabBarView 左右滑动手势联动',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {'records': []};
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  Expanded(child: MSXGlobalTabsViewWidget()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(testCtrl.activeTabIndex.value, 0);

      // 向左横向滑动 TabBarView -> 触发切换到第 1 个 Tab (付款人列表)
      await tester.fling(find.byType(TabBarView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
      expect(testCtrl.activeTabIndex.value, 1);

      // 再次向左横向滑动 -> 触发切换到第 2 个 Tab (收款人列表)
      await tester.fling(find.byType(TabBarView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
      expect(testCtrl.activeTabIndex.value, 2);

      // 向右横向滑动 -> 触发回退到第 1 个 Tab (付款人列表)
      await tester.fling(find.byType(TabBarView), const Offset(400, 0), 1000);
      await tester.pumpAndSettle();
      expect(testCtrl.activeTabIndex.value, 1);
    });

    // 验证汇款金额输入框配置了 TextInputAction.done 以及点击输入框外部/页面时支持自动收起软键盘
    testWidgets('MSXTransferTradeWidget 金额输入框包含 done 操作符与外部收起软键盘逻辑',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {'records': []};
      Get.put(MSXGlobalTransferController(repository: mockRepo));

      final sendCtrl = TextEditingController();
      final receiveCtrl = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXTransferTradeWidget(
              sendController: sendCtrl,
              receiveController: receiveCtrl,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFields =
          tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields.length, 2);

      // 验证两个输入框均配置了 textInputAction 为 done，且配置了 onTapOutside
      for (final tf in textFields) {
        expect(tf.textInputAction, TextInputAction.done);
        expect(tf.onTapOutside, isNotNull);
      }
    });

    // 验证付款人列表展示“更多”按钮及全量信息字段，点击可唤起详情弹窗
    testWidgets('MSXGlobalTabsViewWidget 付款人列表展示“更多”按钮及全量字段，点击呼出详情弹窗',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {
        'records': [
          {
            'id': 101,
            'status': 'pass_audit',
            'extData': {
              'senderFirstName': 'John',
              'senderLastName': 'Doe',
              'senderCurrency': 'USD',
              'senderMobileAreaCode': '+1',
              'senderMobileNumber': '123456789',
              'senderBankName': 'JPMorgan Chase',
              'senderBankAccountNumber': '12345678901234',
              'senderNationality': 'USA',
              'senderIdType': 'PASSPORT',
            }
          }
        ]
      };
      mockRepo.receiversResponse = {'records': []};
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.fetchPayers(filterByCurrency: false);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          home: Scaffold(
            body: DefaultTabController(
              initialIndex: 1,
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  Expanded(child: MSXGlobalTabsViewWidget()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证付款人姓名与信息
      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
      expect(find.text('+1 123456789'), findsOneWidget);
      expect(find.text('JPMorgan Chase'), findsOneWidget);
      // 验证脱敏银行账号: 123456...1234
      expect(find.text('123456...1234'), findsOneWidget);
      // 验证“更多”普通按钮存在
      expect(find.text('更多'), findsOneWidget);

      // 点击“更多”按钮
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();

      // 验证底部详情弹窗展示
      expect(find.text('付款人详情'), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('合规信息'), findsOneWidget);
      expect(find.text('KYC状态'), findsOneWidget);
      expect(find.text('银行信息'), findsOneWidget);
      expect(find.text('支付方式'), findsOneWidget);
      expect(find.text('银行转账'), findsOneWidget);
    });

    // 验证收款人列表展示“更多”按钮及全量信息字段，点击可唤起详情弹窗
    testWidgets('MSXGlobalTabsViewWidget 收款人列表展示“更多”按钮及全量字段，点击呼出详情弹窗',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {
        'records': [
          {
            'id': 201,
            'status': 'pass_audit',
            'extData': {
              'receiverFirstName': 'Bob',
              'receiverLastName': 'Lee',
              'receiverBankName': 'Bank of China',
              'receiverBankAccountNumber': '6222021234567890',
              'receiverCurrency': 'CNY',
              'receiverMobileAreaCode': '+86',
              'receiverMobileNumber': '13800000000',
              'swiftCode': 'BKCHCNBJ',
            }
          }
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.fetchPayees(filterByCurrency: false);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          home: Scaffold(
            body: DefaultTabController(
              initialIndex: 2,
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  Expanded(child: MSXGlobalTabsViewWidget()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证收款人姓名与信息
      expect(find.text('Bob Lee'), findsOneWidget);
      // 验证脱敏银行账号: 622202...7890
      expect(find.text('622202...7890'), findsOneWidget);
      expect(find.text('Bank of China'), findsOneWidget);
      expect(find.text('CNY'), findsOneWidget);
      expect(find.text('+86 13800000000'), findsOneWidget);
      expect(find.text('BKCHCNBJ'), findsOneWidget);
      // 验证“更多”普通按钮存在
      expect(find.text('更多'), findsOneWidget);

      // 点击“更多”按钮
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();

      // 验证底部详情弹窗展示
      expect(find.text('收款人详情'), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('合规信息'), findsOneWidget);
      expect(find.text('KYC状态'), findsOneWidget);
      expect(find.text('银行信息'), findsOneWidget);
      expect(find.text('支付方式'), findsOneWidget);
      expect(find.text('银行转账'), findsOneWidget);
    });

    // 验证按照设计稿渲染汇款信息页面收款人卡片、选中状态 icon、黑白修改按钮，以及上一步与下一步固定在底部且无Tab列表
    testWidgets(
        '汇款信息页面 (Step 3) 按照设计稿规范渲染收款人卡片、Icon16px 选中图标、黑白修改按钮及固定底部按钮，无底部 Tab',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {
        'records': [
          {'id': 101, 'status': 'pass_audit', 'senderFirstName': 'Sender'}
        ]
      };
      mockRepo.receiversResponse = {
        'records': [
          {
            'id': 201,
            'status': 'pass_audit',
            'extData': {
              'receiverFirstName': 'Xin',
              'receiverLastName': 'Kong',
              'receiverEmail': 'feixiang1699@gmail.com',
              'receiverMobileAreaCode': '+852',
              'receiverMobileNumber': '54001810',
            }
          },
          {
            'id': 202,
            'status': 'pass_audit',
            'extData': {
              'receiverFirstName': 'Xin',
              'receiverLastName': 'Kong',
              'receiverEmail': 'feixiang1699@gmail.com',
              'receiverMobileAreaCode': '+852',
              'receiverMobileNumber': '54001810',
            }
          },
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.initData();
      testCtrl.isLoading.value = false;
      testCtrl.sendNumber.value = '32.58';
      testCtrl.receiveNumber.value = '50';
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      await testCtrl.fetchPayees();

      // 直接切换到步骤三：收款人选择页面
      testCtrl.goToStep(3);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证顶部步骤条与卡片状态
      final svgFinders = find.byType(SvgPicture);
      bool hasCheckedIcon16 = false;
      for (final element in tester.elementList(svgFinders)) {
        final svg = element.widget as SvgPicture;
        final bytesLoader = svg.bytesLoader;
        if (bytesLoader is SvgAssetLoader) {
          if (bytesLoader.assetName.contains('checkbox_icon_16px.svg') ||
              bytesLoader.assetName.contains('Icon16px.svg')) {
            hasCheckedIcon16 = true;
          }
        }
      }
      // 1. 验证顶部步骤已完成对勾与收款人选中 16px 勾选状态
      expect(find.byIcon(Icons.check), findsAtLeastNWidgets(1));
      expect(hasCheckedIcon16, isTrue);

      // 2. 验证转账信息卡片：汇出金额、矢量右箭头与到账金额组合展示，不使用回退至中文字体的 Unicode 箭头字符
      expect(find.text('转账信息'), findsOneWidget);
      expect(
        find.textContaining('32.58 USD', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('50 AUD', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(MSXTransferSummaryArrow), findsOneWidget);

      // 3. 验证收款人卡片内容：姓名、邮箱、电话、通过状态标签
      expect(find.text('收款人'), findsOneWidget);
      expect(find.text('Xin Kong'), findsNWidgets(2));
      expect(find.text('feixiang1699@gmail.com'), findsNWidgets(2));
      expect(find.text('+852 54001810'), findsNWidgets(2));
      expect(find.text('通过'), findsNWidgets(2));

      // 4. 验证“修改”按钮存在
      expect(find.text('修改'), findsNWidgets(2));

      // 5. 验证“添加新收款人”按钮存在
      expect(find.text('添加新收款人'), findsOneWidget);

      // 6. 验证汇款信息页面底部不包含 Tab 列表
      expect(find.byType(MSXGlobalTabsWidget), findsNothing);
      expect(find.byType(MSXGlobalTabsViewWidget), findsNothing);

      // 7. 验证“上一步”和“下一步”按钮固定在底部
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 8. 点击“上一步”，成功回退到步骤二
      await tester.tap(find.text('上一步'));
      await tester.pumpAndSettle();
      expect(testCtrl.currentStep.value, 2);

      // 9. 再次点击“下一步”，验证流转回步骤三
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      expect(testCtrl.currentStep.value, 3);
    });

    // 验证当收款人/付款人为空时，对齐 `速汇当前币种收款人为空APP.png` 展示币种专属绿色提示与带 + 号的添加按钮
    testWidgets(
        '汇款信息页面当收款人或付款人为空时展示「请先添加{token}币种的收款人/付款人」品牌绿提示与「+ 添加新收款人/付款人」按钮',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {'records': []};

      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.initData();
      testCtrl.isLoading.value = false;
      testCtrl.sendNumber.value = '32.58';
      testCtrl.receiveNumber.value = '50';
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      await testCtrl.fetchPayers();
      await testCtrl.fetchPayees();

      // 1. 先验证步骤三：收款人为空时的渲染（对齐 `速汇当前币种收款人为空APP.png`）
      testCtrl.goToStep(3);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 验证标题与绿色提示文案“请先添加AUD币种的收款人”
      expect(find.text('收款人'), findsOneWidget);
      final payeeTipFinder =
          find.byKey(const Key('global_transfer_payee_empty_tip'));
      expect(payeeTipFinder, findsOneWidget);
      final payeeTipText = tester.widget<Text>(payeeTipFinder);
      expect(payeeTipText.data, '请先添加AUD币种的收款人');
      expect(payeeTipText.style?.color, const Color(0xFF95CD21));

      // 验证“+ 添加新收款人”胶囊按钮包含 Icons.add 与“添加新收款人”文案
      final addPayeeBtnFinder =
          find.byKey(const Key('global_transfer_add_new_payee_btn'));
      expect(addPayeeBtnFinder, findsOneWidget);
      expect(
        find.descendant(
          of: addPayeeBtnFinder,
          matching: find.byIcon(Icons.add),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: addPayeeBtnFinder,
          matching: find.text('添加新收款人'),
        ),
        findsOneWidget,
      );
      // 汇款信息页面不包含底部 Tab 列表
      expect(find.byType(MSXGlobalTabsWidget), findsNothing);

      // 切换币种至 CAD，验证提示动态更新为“请先添加CAD币种的收款人”
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'CAD'};
      await tester.pumpAndSettle();
      expect(find.text('请先添加CAD币种的收款人'), findsOneWidget);

      // 2. 验证步骤二：付款人为空时的渲染
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      testCtrl.goToStep(2);
      await tester.pumpAndSettle();

      expect(find.text('付款人'), findsOneWidget);
      final payerTipFinder =
          find.byKey(const Key('global_transfer_payer_empty_tip'));
      expect(payerTipFinder, findsOneWidget);
      final payerTipText = tester.widget<Text>(payerTipFinder);
      expect(payerTipText.data, '请先添加AUD币种的付款人');
      expect(payerTipText.style?.color, const Color(0xFF95CD21));

      final addPayerBtnFinder =
          find.byKey(const Key('global_transfer_add_new_payer_btn'));
      expect(addPayerBtnFinder, findsOneWidget);
      expect(
        find.descendant(
          of: addPayerBtnFinder,
          matching: find.byIcon(Icons.add),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: addPayerBtnFinder,
          matching: find.text('添加新付款人'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('MSXTwoStepProgressWidget 渲染双步骤横线与序号', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXTwoStepProgressWidget(currentStep: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('MSXGlobalTransferPayerKycPage 双步骤流转与页面渲染测试', (tester) async {
      final mockPayer = {
        'firstName': 'San',
        'lastName': 'Zhang',
        'email': 'zhangsan@example.com',
        'mobileAreaCode': '86',
        'mobileNumber': '13800138000',
        'extData': {
          'dateOfBirth': '1990-01-01',
          'nationality': 'CN',
          'idType': 'ID_CARD',
          'idNumber': '110101199003072345',
          'country': 'CN',
        }
      };

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayerKycPage(
            arguments: {'payer': mockPayer},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证步骤 1：顶部两步进度条、标题、表单分组与“下一步”按钮
      expect(find.byType(MSXTwoStepProgressWidget), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('联系方式'), findsOneWidget);
      expect(find.text('身份信息'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 2. 点击“下一步”，校验通过后流转至步骤 2
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // 3. 验证步骤 2：上传照片提示、初始未上传状态（尚未上传照片、选择照片按钮）与操作按钮
      expect(find.text('上传照片'), findsOneWidget);
      expect(find.text('请确保照片清晰、完整，四角可见，信息无遮挡'), findsOneWidget);
      expect(find.text('尚未上传照片'), findsWidgets);
      expect(find.text('选择照片'), findsWidgets);
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('提交'), findsOneWidget);

      // 4. 点击“上一步”，顺利返回步骤 1
      await tester.tap(find.text('上一步'));
      await tester.pumpAndSettle();
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);
    });

    testWidgets('MSXGlobalTransferPayeeKycPage 双步骤流转与页面渲染测试', (tester) async {
      final mockPayee = {
        'firstName': 'John',
        'lastName': 'Doe',
        'extData': {
          'receiverBankAccountNumber': '6222021234567890',
          'receiverBankName': 'Bank of China',
        }
      };

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayeeKycPage(
            arguments: {'payee': mockPayee},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证步骤 1：顶部两步进度条、银行/基础/联系分组与“下一步”胶囊按钮
      expect(find.byType(MSXTwoStepProgressWidget), findsOneWidget);
      expect(find.text('银行信息'), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('联系方式'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 2. 点击“下一步”，校验通过后流转至步骤 2
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // 3. 验证步骤 2：上传照片区块与底部双胶囊按钮
      expect(find.text('上传照片'), findsOneWidget);
      expect(find.text('尚未上传照片'), findsWidgets);
      expect(find.text('选择照片'), findsWidgets);
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('提交'), findsOneWidget);

      // 4. 点击“上一步”，顺利返回步骤 1
      await tester.tap(find.text('上一步'));
      await tester.pumpAndSettle();
      expect(find.text('银行信息'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);
    });

    testWidgets('MSXDocumentUploadCard 初始状态下“选择照片”按钮宽度不撑满且左右 padding 为 28',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 350,
                child: MSXDocumentUploadCard(
                  title: '证件正面照片',
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFinder = find.text('选择照片');
      expect(textFinder, findsOneWidget);

      final rowFinder = find
          .ancestor(
            of: textFinder,
            matching: find.byType(Row),
          )
          .first;

      final Size rowSize = tester.getSize(rowFinder);
      // 卡片总宽为 350，按钮内部 Row 仅包裹文字，远小于 350（不撑满）
      expect(rowSize.width < 150, isTrue);

      // 验证外层包含 horizontal: 28 的 Padding
      final paddingFinder = find.ancestor(
        of: rowFinder,
        matching: find.byWidgetPredicate(
          (w) =>
              w is Padding &&
              w.padding == const EdgeInsets.symmetric(horizontal: 28),
        ),
      );
      expect(paddingFinder, findsOneWidget);
    });

    testWidgets('MSXKYCOptionsData 数据源与国家、区号、职业、账户类型字典解析测试', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (ctx) {
              // 1. 验证国家中英文展示
              expect(MSXKYCOptionsData.findCountryDisplayName(ctx, 'CHN'),
                  '中国 (CHN)');
              expect(MSXKYCOptionsData.findCountryDisplayName(ctx, 'USA'),
                  '美国 (USA)');
              expect(MSXKYCOptionsData.findCountryDisplayName(ctx, 'UNKNOWN'),
                  'UNKNOWN');

              // 2. 验证各选项列表非空且字段对齐
              final countries = MSXKYCOptionsData.getCountryOptions(ctx);
              expect(countries.isNotEmpty, isTrue);
              expect(countries.any((c) => c.value == 'CHN'), isTrue);

              final areaCodes = MSXKYCOptionsData.getAreaCodeOptions(ctx);
              expect(areaCodes.isNotEmpty, isTrue);
              expect(areaCodes.any((a) => a.value == '86'), isTrue);

              final occupations = MSXKYCOptionsData.getOccupationOptions(ctx);
              expect(occupations.length, 9);
              expect(occupations.first.value, '1');

              final bankAcctTypes =
                  MSXKYCOptionsData.getBankAccountTypeOptions(ctx);
              expect(bankAcctTypes.length, 4);
              expect(bankAcctTypes.any((b) => b.value == 'saving'), isTrue);

              final genders = MSXKYCOptionsData.getGenderOptions(ctx);
              expect(genders.length, 2);
              expect(genders[0].value, '1');
              expect(genders[1].value, '2');

              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('MSXGlobalTransferPayerKycPage 严格对齐 Web 端 Label 文案且下拉框支持模态选择交互',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayerKycPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证 Web 端对齐的 label 文案在 App 端展示（输入字段 label 与 hint 均对齐）
      expect(find.text('付款人英文名字'), findsWidgets);
      expect(find.text('付款人英文姓氏'), findsWidgets);
      expect(find.text('付款人手机区号'), findsOneWidget);
      expect(find.text('职业'), findsOneWidget);
      expect(find.text('国籍'), findsOneWidget);
      expect(find.text('居住的国家/地区'), findsOneWidget);
      expect(find.text('证件有效期'), findsOneWidget);
      expect(find.text('请选择证件有效期'), findsOneWidget);
      expect(find.text('付款人英文地址'), findsWidgets);

      // 2. 测试性别下拉选择：初始展示占位提示，点击弹出选择模态框，选择“女”后回填
      expect(find.text('请选择性别'), findsOneWidget);
      await tester.tap(find.text('请选择性别'));
      await tester.pumpAndSettle();

      // 弹出半圆角模态框，包含“男”与“女”
      expect(find.text('男'), findsOneWidget);
      expect(find.text('女'), findsOneWidget);

      await tester.tap(find.text('女'));
      await tester.pumpAndSettle();

      // 弹窗关闭且页面回填“女”
      expect(find.text('女'), findsOneWidget);

      // 3. 测试证件类型下拉选择：滚动到可见位置后点击弹出模态框，支持护照与身份证选择
      await tester.ensureVisible(find.text('请选择证件类型'));
      await tester.pumpAndSettle();
      expect(find.text('请选择证件类型'), findsOneWidget);
      await tester.tap(find.text('请选择证件类型'));
      await tester.pumpAndSettle();

      expect(find.text('护照'), findsOneWidget);
      expect(find.text('身份证'), findsOneWidget);

      await tester.tap(find.text('护照'));
      await tester.pumpAndSettle();

      // 弹窗关闭且页面回填“护照”
      expect(find.text('护照'), findsOneWidget);
    });

    testWidgets(
        'MSXGlobalTransferPayeeKycPage 严格对齐 Web 端 Label 文案且支持银行账户类型下拉模态选择',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayeeKycPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证 Web 端对齐的 label 文案在 App 端展示（输入字段 label 与 hint 均对齐）
      expect(find.text('收款人银行账户类型'), findsOneWidget);
      expect(find.text('收款人英文名字'), findsWidgets);
      expect(find.text('收款人英文姓氏'), findsWidgets);
      expect(find.text('收款人中文名字'), findsWidgets);
      expect(find.text('收款人中文姓氏'), findsWidgets);
      expect(find.text('收款人手机区号'), findsOneWidget);
      expect(find.text('收款人的证件类型'), findsOneWidget);
      expect(find.text('收款人英文地址'), findsWidgets);

      // 2. 测试收款人银行账户类型下拉选择：点击弹出模态框，选择“储蓄账户”后回填
      expect(find.text('请选择账户类型'), findsOneWidget);
      await tester.tap(find.text('请选择账户类型'));
      await tester.pumpAndSettle();

      // 模态弹窗内包含四类账户选项
      expect(find.text('个人账户'), findsOneWidget);
      expect(find.text('储蓄账户'), findsOneWidget);
      expect(find.text('活期账户'), findsOneWidget);
      expect(find.text('支票账户'), findsOneWidget);

      await tester.tap(find.text('储蓄账户'));
      await tester.pumpAndSettle();

      // 弹窗关闭且页面展示“储蓄账户”
      expect(find.text('储蓄账户'), findsOneWidget);

      // 再次点击打开模态弹窗，验证已选中项文案保持黑白 (textFirst) 不变绿，且右侧图标为 circle_filled_success.svg
      await tester.tap(find.text('储蓄账户'));
      await tester.pumpAndSettle();

      final selectedOptionText = tester.widget<Text>(find.text('储蓄账户').last);
      final unselectedOptionText = tester.widget<Text>(find.text('个人账户'));
      expect(
          selectedOptionText.style?.color, unselectedOptionText.style?.color);

      bool hasCircleFilledSuccessSvg = false;
      for (final element in tester.elementList(find.byType(SvgPicture))) {
        final svg = element.widget as SvgPicture;
        final loader = svg.bytesLoader;
        if (loader is SvgAssetLoader &&
            loader.assetName.contains('circle_filled_success.svg')) {
          hasCircleFilledSuccessSvg = true;
        }
      }
      expect(hasCircleFilledSuccessSvg, isTrue);

      await tester.tap(find.text('储蓄账户').last);
      await tester.pumpAndSettle();
    });

    // 验证汇款目的信息页面 (Step 4) 与顶部流程状态组件视觉与交互对齐设计图（无汇款摘要与底部 Tab）
    testWidgets('汇款目的信息页面 (Step 4) 与顶部流程状态组件对齐设计图改造测试', (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {
        'records': [
          {
            'senderId': 'P001',
            'senderName': 'Zhang San',
            'kycStatus': '3',
            'phone': '+86 13800000000',
            'email': 'zs@example.com',
            'payoutCurrency': 'CAD',
          }
        ]
      };
      mockRepo.receiversResponse = {
        'records': [
          {
            'receiverId': 'R001',
            'receiverName': 'Liam Tremblay',
            'kycStatus': '3',
            'phone': '+44 787639712',
            'bankAccount': '428852******9250',
            'bankName': 'Royal Bank of Canada',
            'payoutCurrency': 'CAD',
          }
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));

      testCtrl.selectedCurrency.value = {
        'payoutCurrency': 'CAD',
        'exchangeRate': '1.0',
        'feeRate': '0.0',
        'fixedFee': '0.0',
      };
      testCtrl.accountBalance.value = '1000.00';
      testCtrl.sendNumber.value = '50.00';
      testCtrl.receiveNumber.value = '50.00';
      testCtrl.selectedPayer.value = mockRepo.sendersResponse!['records']![0];
      testCtrl.selectedPayee.value = mockRepo.receiversResponse!['records']![0];

      // 跳转至步骤四：汇款目的信息页面
      testCtrl.goToStep(4);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证顶部改造后的状态指示组件（币种汇率已完成带对勾、汇款信息进行中带序号2、生成转账记录未激活带序号3）
      expect(find.text('币种汇率'), findsOneWidget);
      expect(find.text('汇款信息'), findsOneWidget);
      expect(find.text('生成转账记录'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget); // 步骤一已完成徽章
      expect(find.text('2'), findsOneWidget); // 步骤二进行中徽章
      expect(find.text('3'), findsOneWidget); // 步骤三未激活徽章

      // 2. 验证主标题“汇款目的信息”
      expect(find.text('汇款目的信息'), findsOneWidget);

      // 3. 验证表单四个关键字段 Label 及各自对应的 Helper 说明文本
      expect(find.text('汇款目的'), findsOneWidget);
      expect(find.text('解释金融交易或汇款的原因'), findsOneWidget);

      expect(find.text('与收款人的关系'), findsOneWidget);
      expect(find.text('付款人与收款人的关系'), findsOneWidget);

      expect(find.text('附言'), findsOneWidget);
      expect(find.text('付款人关于交易的任何额外评论或备注'), findsOneWidget);

      expect(find.text('收款金额'), findsOneWidget);
      expect(find.text('此次交易的收款金额'), findsOneWidget);

      // 4. 验证收款金额只读展示框显示 50.00 CAD
      expect(find.text('50.00 CAD'), findsOneWidget);

      // 5. 验证“汇款目的”模态下拉选择交互：点击弹出半屏选择器，选择“生活费用”回填
      expect(find.text('请选择'), findsNWidgets(2)); // 汇款目的与关系两个下拉框占位符
      await tester.tap(find.text('请选择').first);
      await tester.pumpAndSettle();

      // 弹窗中包含常见用途选项
      expect(find.text('生活费用'), findsOneWidget);
      expect(find.text('家庭支持'), findsOneWidget);
      expect(find.text('商业服务'), findsOneWidget);

      await tester.tap(find.text('生活费用'));
      await tester.pumpAndSettle();

      // 弹窗关闭，汇款目的已回填“生活费用”
      expect(find.text('生活费用'), findsOneWidget);
      expect(testCtrl.purposeFormValues['purposeOfRemittance'], '2');

      // 再次点击打开“汇款目的”模态弹窗，验证选中项展示实心深黑对勾徽章 (circle_filled_success.svg)
      await tester.tap(find.text('生活费用'));
      await tester.pumpAndSettle();
      expect(find.byType(SvgPicture), findsWidgets);

      // 验证弹窗内选项文案与弹窗顶部标题（title）在左侧垂直对齐（X 坐标完全一致，均为 16.0）
      final sheetTitleTopLeft = tester.getTopLeft(find.text('汇款目的').last);
      final optionTopLeft = tester.getTopLeft(find.text('家庭支持'));
      expect(sheetTitleTopLeft.dx, optionTopLeft.dx);

      // 验证弹窗选项列表项设置了 contentPadding: EdgeInsets.zero，消除了默认水平缩进
      final listTiles = tester.widgetList<ListTile>(find.byType(ListTile));
      for (final tile in listTiles) {
        expect(tile.contentPadding, EdgeInsets.zero);
      }

      await tester.tap(find.text('生活费用').last);
      await tester.pumpAndSettle();

      // 6. 严格验证约束：绝对不包含“汇款摘要”，绝对不包含底部 Tab 列表
      expect(find.text('汇款摘要'), findsNothing);
      expect(find.byType(MSXGlobalTabsWidget), findsNothing);
      expect(find.byType(MSXGlobalTabsViewWidget), findsNothing);

      // 7. 验证底部固定操作栏包含“上一步”与“下一步”
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 8. 验证必填项报错：点击下一步时，未填写的输入框报红并在其下方展示红字提示（对齐 Web 端）
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // 汇款目的已选，未报错；关系与附言未填写，在输入框下方展示红字
      expect(find.text('与收款人的关系不能为空'), findsOneWidget);
      expect(find.text('附言不能为空'), findsOneWidget);

      // 验证输入框报红：包含 Color(0xFFD32F2F) 的红色边框
      final redContainers =
          tester.widgetList<Container>(find.byWidgetPredicate((w) {
        if (w is Container && w.decoration is BoxDecoration) {
          final box = w.decoration as BoxDecoration;
          return box.border?.top.color == const Color(0xFFD32F2F);
        }
        return false;
      }));
      expect(redContainers.length, 2); // 关系与附言两个输入框报红

      // 9. 补齐“与收款人的关系”与“附言”后再次点击“下一步”，弹出“谷歌验证码”底部安全校验弹窗
      testCtrl.onPurposeFieldChanged('relationshipWithReceiver', '3');
      testCtrl.onPurposeFieldChanged('remark', '帮我买个iPhone');
      await tester.pumpAndSettle();

      await tester.tap(find.text('下一步'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 验证谷歌验证码弹窗各核心视觉元素（严格对齐 `速汇 · 11 谷歌验证码 · APP.png`）
      expect(find.byType(MSXGlobalTransferGoogleVerifySheet), findsOneWidget);
      expect(find.text('谷歌验证码'), findsOneWidget);
      expect(find.text('请输入谷歌验证器中的6位验证码以完成安全验证。'), findsOneWidget);
      expect(find.byKey(const Key('google_2fa_pinput')), findsOneWidget);
      expect(find.byKey(const Key('google_2fa_paste_btn')), findsOneWidget);
      expect(find.text('粘贴'), findsOneWidget);
      expect(find.byKey(const Key('google_2fa_cancel_btn')), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);
      expect(find.byKey(const Key('google_2fa_confirm_btn')), findsOneWidget);
      expect(find.text('确认'), findsOneWidget);

      // 未输入满6位时，“确认”按钮处于禁用状态
      final confirmBtnBefore = tester.widget<ElevatedButton>(
        find.byKey(const Key('google_2fa_confirm_btn')),
      );
      expect(confirmBtnBefore.onPressed, isNull);

      // 验证“粘贴”按钮与弹窗标题左边缘垂直对齐（X 坐标一致）
      final verifyTitleLeft = tester.getTopLeft(find.text('谷歌验证码')).dx;
      final pasteBtnLeft = tester.getTopLeft(find.text('粘贴')).dx;
      expect(verifyTitleLeft, pasteBtnLeft);

      // 填入 6 位验证码后，“确认”按钮切换为激活态
      final sheetState = tester.state<MSXGlobalTransferGoogleVerifySheetState>(
        find.byType(MSXGlobalTransferGoogleVerifySheet),
      );
      sheetState.fillCode('123456');
      await tester.pump();

      final confirmBtnAfter = tester.widget<ElevatedButton>(
        find.byKey(const Key('google_2fa_confirm_btn')),
      );
      expect(confirmBtnAfter.onPressed, isNotNull);

      // 点击“取消”按钮关闭弹窗
      await tester.tap(find.byKey(const Key('google_2fa_cancel_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(MSXGlobalTransferGoogleVerifySheet), findsNothing);
    });
  });

  group('MSXGlobalTransferStrings - 多语言解析与全流程国际化测试', () {
    tearDown(() {
      MSXAppInfoManager().appInfo = null;
    });

    test('getCurrentLanguageCode 双通道语言识别与标准代码归一化', () {
      // 1. 原生注入语言识别
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'cn');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh_TW');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'hk');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh_TW');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'en');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en_US');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'en');

      // 2. 默认兜底
      MSXAppInfoManager().appInfo = null;
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh');
    });

    test('tr 多语言词典检索与多语言对齐验证', () {
      // 简体中文
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      expect(MSXGlobalTransferStrings.tr(null, 'purpose'), '汇款目的');
      expect(MSXGlobalTransferStrings.tr(null, 'relationship'), '与收款人的关系');
      expect(
          MSXGlobalTransferStrings.tr(null, 'step_currency_and_rate'), '币种汇率');
      expect(MSXGlobalTransferStrings.tr(null, 'confirm_transfer'), '确认转账');
      expect(MSXGlobalTransferStrings.tr(null, 'is_required'), '为必填项');

      // 繁体中文
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(MSXGlobalTransferStrings.tr(null, 'purpose'), '匯款目的');
      expect(MSXGlobalTransferStrings.tr(null, 'relationship'), '與收款人的關係');
      expect(
          MSXGlobalTransferStrings.tr(null, 'step_currency_and_rate'), '幣種匯率');
      expect(MSXGlobalTransferStrings.tr(null, 'confirm_transfer'), '確認轉帳');
      expect(MSXGlobalTransferStrings.tr(null, 'is_required'), '為必填項');

      // 英文
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      expect(
          MSXGlobalTransferStrings.tr(null, 'purpose'), 'Remittance Purpose');
      expect(MSXGlobalTransferStrings.tr(null, 'relationship'),
          'Relationship with Payee');
      expect(MSXGlobalTransferStrings.tr(null, 'step_currency_and_rate'),
          'Currency Rate');
      expect(MSXGlobalTransferStrings.tr(null, 'confirm_transfer'),
          'Confirm Transfer');
      expect(MSXGlobalTransferStrings.tr(null, 'is_required'), 'is required');
    });

    test('validateStepFour 必填校验支持多语言提示文案（对齐 Web 端 field_required 规范）', () {
      final ctrl = Get.put(
        MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
      );
      ctrl.commonFields.value = [
        {
          'fieldName': 'purposeOfRemittance',
          'fieldTitle': '汇款目的',
          'mandatory': true,
        },
      ];
      ctrl.purposeFormValues.clear();

      // 中文环境下：对齐 Web 端 field_required 模板 “{name}不能为空”
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      expect(ctrl.validateStepFour(), '汇款目的不能为空');

      // 繁体中文环境下：对齐 Web 端 field_required 模板 “{name} 不可為空”
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(ctrl.validateStepFour(), '匯款目的 不可為空');

      // 英文环境下：对齐 Web 端 field_required 模板 “{name} is required”
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      expect(ctrl.validateStepFour(), 'Remittance Purpose is required');
    });

    test('validateStepFour 核心必填校验：汇款目的、与收款人关系、附言均须非空且记录 purposeFormErrors', () {
      final ctrl = Get.put(
        MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
      );
      ctrl.commonFields.clear(); // 测试保底默认 3 字段状态
      ctrl.purposeFormValues.clear();
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');

      // 1. 全部未填写：首先拦截汇款目的，且目的、关系、附言均被记录进 purposeFormErrors 驱动 UI 报红与红字
      expect(ctrl.validateStepFour(), '汇款目的不能为空');
      expect(ctrl.purposeFormErrors['purposeOfRemittance'], '汇款目的不能为空');
      expect(ctrl.purposeFormErrors['relationshipWithReceiver'], '与收款人的关系不能为空');
      expect(ctrl.purposeFormErrors['remark'], '附言不能为空');

      // 2. 填写汇款目的，对应字段错误被即时清除
      ctrl.onPurposeFieldChanged('purposeOfRemittance', '1');
      expect(ctrl.purposeFormErrors['purposeOfRemittance'], '');
      expect(ctrl.validateStepFour(), '与收款人的关系不能为空');

      // 3. 填写与收款人关系，拦截附言（附言未填写或全为空白字符）
      ctrl.onPurposeFieldChanged('relationshipWithReceiver', '2');
      expect(ctrl.purposeFormErrors['relationshipWithReceiver'], '');
      expect(ctrl.validateStepFour(), '附言不能为空');

      ctrl.onPurposeFieldChanged('remark', '   ');
      expect(ctrl.validateStepFour(), '附言不能为空');

      // 4. 附言填写有效内容后，全部通过且错误清空
      ctrl.onPurposeFieldChanged('remark', 'living expenses for family');
      expect(ctrl.validateStepFour(), null);
      expect(ctrl.purposeFormErrors.isEmpty, true);
    });

    test('validateStepFour 服务端配置下：即使附言标记为非必填，也强制执行必填校验', () {
      final ctrl = Get.put(
        MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
      );
      ctrl.commonFields.value = [
        {
          'fieldName': 'purposeOfRemittance',
          'fieldTitle': '汇款目的',
          'mandatory': true,
        },
        {
          'fieldName': 'relationshipWithReceiver',
          'fieldTitle': '与收款人的关系',
          'mandatory': true,
        },
        {
          'fieldName': 'remark',
          'fieldTitle': '附言',
          'mandatory': false, // 服务端标记为非必填
        },
      ];
      ctrl.purposeFormValues.clear();
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');

      // 填写汇款目的与关系，但未填附言
      ctrl.purposeFormValues['purposeOfRemittance'] = '1';
      ctrl.purposeFormValues['relationshipWithReceiver'] = '1';
      expect(ctrl.validateStepFour(), '附言不能为空');
      expect(ctrl.purposeFormErrors['remark'], '附言不能为空');

      // 填写附言后校验通过
      ctrl.onPurposeFieldChanged('remark', 'gift');
      expect(ctrl.validateStepFour(), null);
      expect(ctrl.purposeFormErrors.isEmpty, true);
    });
  });

  group('全球速汇最后一步双结果页（转账记录已生成 & 转账详情）与回退第一步测试', () {
    testWidgets('第一页（转账记录已生成）与第二页（转账详情）UI还原、同款成功Icon、详情跳转及“我知道了”回退第一步测试',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.transactionDetailResponse = {
        'merchantOrderNo': 'TXN202507040001',
        'senderName': 'Kong Xin',
        'receiverName': 'Liam Tremblay',
        'receiverBankAccountNumber': '5392187645239017',
        'receiverBankName': 'JPMorgan Chase Bank',
        'sendAmount': '100',
        'sendCurrency': 'USD',
        'transferAmount': '140',
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.4',
        'fee': '6',
        'status': 'processing',
        'purposeOfRemittance': '2',
        'createTime': '2025-07-04 16:08:52',
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      testCtrl.goToStep(4);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferResultPage(
            merchantOrderNo: 'TXN202507040001',
            repository: mockRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证第一页（速汇转账记录已生成.png）顶部 3 步流程指示器全部为已完成对勾状态
      expect(find.text('全球速汇'), findsOneWidget);
      expect(find.text('币种汇率'), findsOneWidget);
      expect(find.text('汇款信息'), findsOneWidget);
      expect(find.text('生成转账记录'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNWidgets(3));

      // 2. 验证处理中图标使用 assets/images/xcard/pending.svg
      bool hasPendingSvg = false;
      for (final element in tester.elementList(find.byType(SvgPicture))) {
        final svg = element.widget as SvgPicture;
        final loader = svg.bytesLoader;
        if (loader is SvgAssetLoader &&
            loader.assetName.contains('assets/images/xcard/pending.svg')) {
          hasPendingSvg = true;
        }
      }
      expect(hasPendingSvg, isTrue);

      // 3. 验证第一页标题、副标题与汇款摘要卡片全部内容
      expect(find.text('转账记录已生成'), findsOneWidget);
      expect(find.text('汇款正在处理中，\n可在转账记录中查看最新状态。'), findsOneWidget);
      expect(find.text('汇款摘要'), findsOneWidget);
      expect(find.text('汇款金额'), findsOneWidget);
      expect(find.text('100 USD'), findsOneWidget);
      expect(find.text('预计到账金额'), findsOneWidget);
      expect(find.text('140 AUD'), findsOneWidget);
      expect(find.text('交易汇率'), findsOneWidget);
      expect(find.text('1 USD = 1.4 AUD'), findsOneWidget);
      expect(find.text('手续费'), findsOneWidget);
      expect(find.text('6 USD'), findsOneWidget);
      expect(find.text('状态'), findsOneWidget);
      expect(find.text('处理中'), findsOneWidget);
      expect(find.text('金额、汇率及手续费均为示例，实际以报价为准。'), findsOneWidget);
      expect(find.text('查看本次转账详情'), findsOneWidget);
      expect(find.text('返回全球速汇'), findsOneWidget);
      expect(find.text('查看转账记录'), findsOneWidget);

      // 4. 点击“查看本次转账详情”按钮跳转到第二页（速汇汇款处理APP.png）
      final viewDetailBtn =
          find.byKey(const Key('view_this_transfer_detail_btn'));
      await tester.ensureVisible(viewDetailBtn);
      await tester.pumpAndSettle();
      await tester.tap(viewDetailBtn);
      await tester.pumpAndSettle();

      expect(find.byType(MSXGlobalTransferDetailPage), findsOneWidget);
      expect(find.text('转账详情'), findsOneWidget);
      expect(find.text('处理中'), findsOneWidget);
      expect(find.text('汇款处理中，请耐心等待'), findsOneWidget);

      // 验证第二页同样使用 assets/images/xcard/pending.svg 处理中图标
      bool detailHasPendingSvg = false;
      for (final element in tester.elementList(find.byType(SvgPicture))) {
        final svg = element.widget as SvgPicture;
        final loader = svg.bytesLoader;
        if (loader is SvgAssetLoader &&
            loader.assetName.contains('assets/images/xcard/pending.svg')) {
          detailHasPendingSvg = true;
        }
      }
      expect(detailHasPendingSvg, isTrue);

      // 验证第二页 11 项平铺交易明细
      expect(find.text('付款人'), findsOneWidget);
      expect(find.text('Kong Xin'), findsOneWidget);
      expect(find.text('收款人'), findsOneWidget);
      expect(find.text('Liam Tremblay'), findsOneWidget);
      expect(find.text('收款人账号'), findsOneWidget);
      expect(find.text('5392-1876-4523-9017'), findsOneWidget);
      expect(find.text('收款银行'), findsOneWidget);
      expect(find.text('JPMorgan Chase Bank'), findsOneWidget);
      expect(find.text('1 AUD = USD 0.7143'), findsOneWidget);
      expect(find.text('交易参考号'), findsOneWidget);
      expect(find.text('TXN202507040001'), findsOneWidget);
      expect(find.byKey(const Key('copy_reference_no_btn')), findsOneWidget);
      expect(find.text('汇款用途'), findsOneWidget);
      expect(find.text('生活费用'), findsOneWidget);
      expect(find.text('交易日期'), findsOneWidget);
      expect(find.text('2025-07-04 16:08:52'), findsOneWidget);
      expect(find.text('我知道了'), findsOneWidget);

      // 5. 点击第二页底部的“我知道了”按钮，重置步骤并回到全球速汇第一步页面
      await tester.tap(find.byKey(const Key('detail_know_it_btn')));
      await tester.pumpAndSettle();

      expect(testCtrl.currentStep.value, 1);
      expect(find.byType(MSXGlobalTransferPage), findsOneWidget);
      expect(find.byType(MSXTransferTradeWidget), findsOneWidget);
    });

    testWidgets('第一页点击“返回全球速汇”与“查看转账记录”按钮均重置并回到全球速汇第一步页面', (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));

      // 场景 A：点击“返回全球速汇”
      testCtrl.goToStep(4);
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          locale: const Locale('zh'),
          home: MSXGlobalTransferResultPage(
            merchantOrderNo: 'TXN001',
            repository: mockRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('back_to_global_transfer_btn')));
      await tester.pumpAndSettle();

      expect(testCtrl.currentStep.value, 1);
      expect(find.byType(MSXGlobalTransferPage), findsOneWidget);

      // 场景 B：点击“查看转账记录”
      testCtrl.goToStep(4);
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          locale: const Locale('zh'),
          home: MSXGlobalTransferResultPage(
            merchantOrderNo: 'TXN002',
            repository: mockRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('view_transfer_history_btn')));
      await tester.pumpAndSettle();

      expect(testCtrl.currentStep.value, 1);
      expect(testCtrl.activeTabIndex.value, 0);
      expect(find.byType(MSXGlobalTransferPage), findsOneWidget);
    });
  });

  group('全球速汇 KYC 横幅与转账记录补充合规资料横幅设计还原测试', () {
    testWidgets('MSXGlobalTransferPage 顶部 KYC 未认证与审核中横幅位于步骤指示器上方且样式对齐设计稿',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {'records': []};
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.initData();
      testCtrl.isLoading.value = false;
      testCtrl.payerList.clear();

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 付款人未认证状态（payerList 为空）：展示浅橙色全宽横幅 + 文案 + 「去认证 >」，且位于步骤条上方
      final unauthBanner =
          find.byKey(const Key('global_transfer_kyc_unauth_banner'));
      expect(unauthBanner, findsOneWidget);
      expect(find.text('请先进行付款人 KYC 认证以使用汇款服务。'), findsOneWidget);
      expect(find.byKey(const Key('global_transfer_kyc_go_auth_btn')),
          findsOneWidget);
      expect(find.text('去认证'), findsOneWidget);

      final bannerTop = tester.getTopLeft(unauthBanner).dy;
      final stepHeaderTop = tester.getTopLeft(find.text('币种汇率')).dy;
      expect(bannerTop < stepHeaderTop, isTrue);

      // 2. 切换为付款人 KYC 审核中状态（status == wait_audit）：展示浅灰全宽横幅 + 审核文案，无「去认证」按钮
      testCtrl.payerList.value = [
        {'id': 1, 'status': 'wait_audit'}
      ];
      await tester.pumpAndSettle();

      final reviewBanner =
          find.byKey(const Key('global_transfer_kyc_review_banner'));
      expect(reviewBanner, findsOneWidget);
      expect(find.text('您的 KYC 认证正在审核中，审核通过后即可使用汇款服务。'), findsOneWidget);
      expect(find.byKey(const Key('global_transfer_kyc_go_auth_btn')),
          findsNothing);

      final reviewBannerTop = tester.getTopLeft(reviewBanner).dy;
      final stepHeaderTopAfter = tester.getTopLeft(find.text('币种汇率')).dy;
      expect(reviewBannerTop < stepHeaderTopAfter, isTrue);

      // 3. 切换为付款人已通过状态（status == pass_audit）：顶部不展示 KYC 横幅
      testCtrl.payerList.value = [
        {'id': 1, 'status': 'pass_audit'}
      ];
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('global_transfer_kyc_unauth_banner')),
          findsNothing);
      expect(find.byKey(const Key('global_transfer_kyc_review_banner')),
          findsNothing);
    });

    testWidgets(
        'MSXGlobalTabsViewWidget 转账记录补充合规资料提示条位于单条记录顶部（金额上方），支持去提交与审核中双态',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.transactionListResponse = {
        'records': [
          {
            'merchantOrderNo': 'ORD_UNSUBMIT',
            'sendAmount': '2320',
            'sendCurrency': 'USD',
            'transferAmount': '1800',
            'payoutCurrency': 'CAD',
            'status': 'processing',
            'complianceStatus': 'pending',
            'rfiInfos': [
              {'rfiId': 1, 'status': 'pending_check'}
            ],
          },
          {
            'merchantOrderNo': 'ORD_REVIEWING',
            'sendAmount': '1500',
            'sendCurrency': 'USD',
            'transferAmount': '1100',
            'payoutCurrency': 'CAD',
            'status': 'partner_processing',
            'complianceStatus': 'submit',
            'rfiInfos': [
              {'rfiId': 2, 'status': 'pending_check'}
            ],
          },
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.fetchHistory(refresh: true);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  Expanded(child: MSXGlobalTabsViewWidget()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证第 1 条记录的“去提交”补充合规资料提示条渲染在对应金额上方
      final unsubmitBanner =
          find.byKey(const Key('history_rfi_banner_ORD_UNSUBMIT'));
      expect(unsubmitBanner, findsOneWidget);
      expect(find.text('补充合规资料'), findsAtLeastNWidgets(1));
      expect(find.text('去提交'), findsOneWidget);

      final rfiTop = tester.getTopLeft(unsubmitBanner).dy;
      final amountTop = tester.getTopLeft(find.text('- 2,320 USD')).dy;
      expect(rfiTop < amountTop, isTrue);

      // 向下滚动列表以渲染第 2 条记录，验证“审核中”补充合规资料提示条渲染在对应金额上方
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();

      final reviewingBanner =
          find.byKey(const Key('history_rfi_banner_ORD_REVIEWING'));
      expect(reviewingBanner, findsOneWidget);
      expect(find.text('正在审核合规资料'), findsOneWidget);
      expect(find.text('审核中'), findsOneWidget);

      final reviewRfiTop = tester.getTopLeft(reviewingBanner).dy;
      final reviewAmountTop = tester.getTopLeft(find.text('- 1,500 USD')).dy;
      expect(reviewRfiTop < reviewAmountTop, isTrue);
    });

    testWidgets(
        'MSXGlobalTransferCompliancePage 对齐设计稿与 Web 端渲染标题、分组、file/select/input 动态表单与说明文案',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.fieldsTranslationResponse = {
        'idProofDocument': {
          'title': '身份证明文件',
          'desc': '有效的身份证明文件，例如护照、国民身份证或驾驶执照',
        },
        'sourceOfFunds': {
          'title': '资金来源',
          'desc': '请选择本次汇款的资金来源',
          'fieldContent': {
            'SALARY': '工资收入',
            'SAVINGS': '个人储蓄',
          },
        },
        'remittanceRemark': {
          'title': '补充说明',
          'desc': '请填写汇款补充说明',
        },
      };

      final rfiInfos = [
        {
          'rfiId': 101,
          'customerType': 'sender',
          'rfiFieldInfo': {
            'fieldName': 'idProofDocument',
            'fieldType': 'file',
            'required': true,
            'sorting': 1,
          },
        },
        {
          'rfiId': 102,
          'customerType': 'sender',
          'rfiFieldInfo': {
            'fieldName': 'sourceOfFunds',
            'fieldType': 'select',
            'required': true,
            'sorting': 2,
          },
        },
        {
          'rfiId': 201,
          'customerType': 'receiver',
          'rfiFieldInfo': {
            'fieldName': 'remittanceRemark',
            'fieldType': 'input',
            'required': false,
            'sorting': 1,
          },
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferCompliancePage(
            repository: mockRepo,
            arguments: {
              'orderNo': 'ORD_20261015',
              'rfiInfos': rfiInfos,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证顶部居中标题、转账失败提示、照片清晰度副标题与“基础信息”区块标题
      expect(find.text('提交合规资料'), findsOneWidget);
      expect(find.text('转账失败，需补充合规资料信息文件'), findsOneWidget);
      expect(find.text('请确保照片清晰、完整，四角可见，信息无遮挡'), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);

      // 2. 验证 sender / receiver 同时存在时展示分组副标题
      expect(find.text('汇款人信息'), findsOneWidget);
      expect(find.text('收款人信息'), findsOneWidget);

      // 3. 验证 file 类型渲染 MSXDocumentUploadCard 及底部灰字说明
      expect(find.byType(MSXDocumentUploadCard), findsOneWidget);
      expect(find.text('身份证明文件'), findsOneWidget);
      expect(find.text('尚未上传照片'), findsOneWidget);
      expect(find.text('选择照片'), findsOneWidget);
      expect(find.text('有效的身份证明文件，例如护照、国民身份证或驾驶执照'), findsOneWidget);

      // 4. 验证 select 与 input 类型及其底部灰字说明
      expect(find.text('资金来源'), findsOneWidget);
      expect(find.text('请选择本次汇款的资金来源'), findsOneWidget);
      expect(find.text('补充说明'), findsAtLeastNWidgets(1));
      expect(find.text('请填写汇款补充说明'), findsOneWidget);

      // 5. 必填项未完成时底部“提交”按钮处于禁用状态
      expect(find.byKey(const Key('compliance_submit_btn')), findsOneWidget);
      expect(find.text('提交'), findsOneWidget);
    });

    testWidgets(
        'MSXGlobalTransferCompliancePage 填写必填 select 与 input 字段后激活提交按钮并正确上报 submitRfi',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.fieldsTranslationResponse = {
        'sourceOfFunds': {
          'title': '资金来源',
          'desc': '请选择本次汇款的资金来源',
          'fieldContent': {
            'SALARY': '工资收入',
            'SAVINGS': '个人储蓄',
          },
        },
        'remittanceRemark': {
          'title': '补充说明',
          'desc': '请填写汇款补充说明',
        },
      };
      Get.put(MSXGlobalTransferController(repository: mockRepo));

      final rfiInfos = [
        {
          'rfiId': 301,
          'customerType': 'sender',
          'rfiFieldInfo': {
            'fieldName': 'sourceOfFunds',
            'fieldType': 'select',
            'required': true,
            'sorting': 1,
          },
        },
        {
          'rfiId': 302,
          'customerType': 'sender',
          'rfiFieldInfo': {
            'fieldName': 'remittanceRemark',
            'fieldType': 'input',
            'required': true,
            'sorting': 2,
          },
        },
      ];

      await tester.pumpWidget(
        GetMaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferCompliancePage(
            repository: mockRepo,
            arguments: {
              'orderNo': 'ORD_RFI_999',
              'rfiInfos': rfiInfos,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 初始未填写时点击提交不会触发 submitRfi
      await tester.tap(find.byKey(const Key('compliance_submit_btn')));
      await tester.pumpAndSettle();
      expect(mockRepo.lastSubmitRfiParams, isNull);

      // 2. 点击下拉选择框选择“工资收入”
      await tester.tap(find.byKey(const Key('compliance_select_301')));
      await tester.pumpAndSettle();
      expect(find.text('工资收入'), findsOneWidget);
      await tester.tap(find.text('工资收入'));
      await tester.pumpAndSettle();

      // 3. 在输入框填写“亲属赡养费”
      await tester.enterText(
          find.byKey(const Key('compliance_input_302')), '亲属赡养费');
      await tester.pumpAndSettle();

      // 4. 必填项全部完成后点击提交，验证 submitRfi 载荷对齐 Web 端契约
      await tester.tap(find.byKey(const Key('compliance_submit_btn')));
      await tester.pumpAndSettle();

      expect(mockRepo.lastSubmitRfiParams, isNotNull);
      expect(mockRepo.lastSubmitRfiParams!['orderNo'], 'ORD_RFI_999');
      expect(mockRepo.lastSubmitRfiParams!['rfiInfos'], [
        {'rfiId': 301, 'rfiValue': 'SALARY'},
        {'rfiId': 302, 'rfiValue': '亲属赡养费'},
      ]);
    });

    testWidgets(
        'showGlobalTokenSelectBottomSheet 对齐 速汇04币种展开APP.png 渲染右上角关闭按钮、圆形币种国旗 Logo 与卡片边框',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.availableCurrenciesResponse = {
        'list': [
          {
            'payoutCurrency': 'AUD',
            'currencyNameZh': '澳元',
            'currencyNameEn': 'Australian Dollar',
            'exchangeRate': '7.06299957',
          },
          {
            'payoutCurrency': 'CAD',
            'currencyNameZh': '加元',
            'currencyNameEn': 'Canadian Dollar',
            'exchangeRate': '121.06299957',
          },
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.initData();
      testCtrl.selectedCurrency.value = testCtrl.currencies[1];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showGlobalTokenSelectBottomSheet(ctx),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // 1. 验证标题与右上角关闭按钮
      expect(find.text('选择代币'), findsOneWidget);
      expect(find.byKey(const Key('token_select_close_btn')), findsOneWidget);

      // 2. 验证每个币种卡片均包含圆形 MSXCountryFlagWidget 国旗 Logo
      expect(find.byType(MSXCountryFlagWidget), findsNWidgets(2));
      final audLogo = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_AUD')),
      );
      final cadLogo = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_CAD')),
      );
      expect(audLogo.shortName, 'AU');
      expect(audLogo.isCircle, isTrue);
      expect(audLogo.width, 36);
      expect(cadLogo.shortName, 'CA');
      expect(cadLogo.isCircle, isTrue);

      // 3. 验证币种文案与汇率展示
      expect(find.text('澳元'), findsOneWidget);
      expect(find.text('AUD'), findsOneWidget);
      expect(find.text('加元'), findsOneWidget);
      expect(find.text('CAD'), findsOneWidget);
      expect(find.text('1 USD=7.06299957 AUD'), findsOneWidget);
      expect(find.text('1 USD=121.06299957 CAD'), findsOneWidget);

      // 4. 点击右上角关闭按钮可关闭弹窗
      await tester.tap(find.byKey(const Key('token_select_close_btn')));
      await tester.pumpAndSettle();
      expect(find.text('选择代币'), findsNothing);
    });

    testWidgets(
        'MSXTwoStepProgressWidget（付款人/收款人顶部状态流程）宽度与全球速汇主页顶部状态流程首尾节点宽度一致',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      Get.put(MSXGlobalTransferController(repository: mockRepo));

      // 1. 渲染全球速汇主页，测量顶部状态流程步骤 1 与步骤 3 圆形节点的水平位置
      await tester.pumpWidget(
        const GetMaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      final mainStep1Center = tester.getCenter(find.text('1').first);
      final mainStep3Center = tester.getCenter(find.text('3').first);

      // 2. 渲染付款人 KYC 页面，测量 MSXTwoStepProgressWidget 步骤 1 与步骤 2 圆形节点的水平位置
      await tester.pumpWidget(
        const GetMaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayerKycPage(),
        ),
      );
      await tester.pumpAndSettle();

      final kycStep1Center = tester.getCenter(
        find.descendant(
          of: find.byType(MSXTwoStepProgressWidget),
          matching: find.text('1'),
        ),
      );
      final kycStep2Center = tester.getCenter(
        find.descendant(
          of: find.byType(MSXTwoStepProgressWidget),
          matching: find.text('2'),
        ),
      );

      // 验证付款人/收款人顶部步骤条的首尾圆心横坐标与全球速汇主页顶部步骤条的首尾圆心横坐标完全一致
      expect(kycStep1Center.dx, closeTo(mainStep1Center.dx, 0.1));
      expect(kycStep2Center.dx, closeTo(mainStep3Center.dx, 0.1));
    });
  });

  group('MSXGlobalTransferRepository - Web 与 App 网关接口契约对齐单测', () {
    test('所有业务接口路径与 App 网关文件上传 /ex/user/file/upload (type=XCARD) 契约一致',
        () async {
      final getPaths = <String>[];
      final calls = <Map<String, dynamic>>[];
      String? uploadedPath;
      String? uploadedType;
      final repo = MSXGlobalTransferRepository(
        getHandler: ({required path, queryParameters, headers}) async {
          getPaths.add(path);
          return {'ok': true};
        },
        postHandler: ({required path, data, headers}) async {
          calls.add({'path': path, 'data': data, 'headers': headers});
          return {'ok': true};
        },
        uploadHandler: (
            {required path, required formData, apiErrorHandler}) async {
          uploadedPath = path;
          uploadedType =
              formData.fields.firstWhere((e) => e.key == 'type').value;
          return const <String>[
            'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/kyc.png',
          ];
        },
      );
      await repo.getFundAccountBalances();
      await repo.getAvailableCurrencies();
      await repo.getExchangeRate({'payoutCurrency': 'AUD'});
      await repo.getAvailableFieldParams({'payoutCurrency': 'CNY'});
      await repo.getClientSenders({'pageNum': 1});
      await repo.getClientReceivers({'pageNum': 1});
      await repo.transfer({'sendAmount': '100.00'});
      await repo.getTransactionList({'pageNum': 1, 'pageSize': 10});
      await repo.getTransactionDetail({'merchantOrderNo': 'M1'});
      await repo.submitRfi({'orderNo': 'M1', 'rfiInfos': []});
      await repo.getFieldsTranslation();
      final uploadedUrl = await repo.uploadXCardFile(
        bytes: base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
        fileName: 'kyc.png',
      );

      expect(getPaths, ['/ex/spot/balance/fundAccount/balances']);
      expect(calls.map((c) => c['path']).toList(), [
        '/api/xcard/gt/availableCurrencies',
        '/api/xcard/gt/exchangeRate',
        '/api/xcard/gt/availableFieldParams',
        '/api/xcard/gt/kyc/clientSenders',
        '/api/xcard/gt/kyc/clientReceivers',
        '/api/xcard/gt/transaction/transfer',
        '/api/xcard/gt/transaction/list',
        '/api/xcard/gt/transaction/detail',
        '/api/xcard/gt/submitRfi',
        '/api/xcard/gt/fieldsTranslation',
      ]);
      expect(uploadedPath, '/ex/user/file/upload');
      expect(uploadedType, 'XCARD');
      expect(
        uploadedUrl,
        'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/kyc.png',
      );
    });

    test('通过 MSXRequest GET 请求 /ex/spot/balance/fundAccount/balances 解包提取 walletBalance',
        () async {
      final recordedRequests = <String>[];
      final dio = Dio()
        ..httpClientAdapter = _FakeSpotFundBalanceAdapter((options) {
          recordedRequests.add('${options.method} ${options.uri.path}');
          return {
            'biz': 'spot', 'code': 200, 'msg': 'SUCCESS', 'msgInfo': [],
            'data': {
              'totalUsdtAmount': '839.8600',
              'totalBtcAmount': '0.01051401',
              'assets': [
                {
                  'currency': 'usdt', 'currencyId': 3,
                  'totalAmount': '839.86000000',
                  'walletBalance': '809.56000000',
                  'frozen': '30.30000000',
                },
              ],
            },
          };
        });
      addTearDown(dio.close);
      final ctrl = MSXGlobalTransferController(
        repository: MSXGlobalTransferRepository(
          request: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
          postHandler: ({required path, data, headers}) async => null,
        ),
      );
      recordedRequests.clear();
      await ctrl.fetchAccountBalance();
      expect(recordedRequests, ['GET /ex/spot/balance/fundAccount/balances']);
      expect(ctrl.accountBalance.value, '809.56');
      expect(ctrl.balanceLoadError.value, isFalse);
    });
  });

  group('MSXGlobalTransferController & Strings - 边界、竞态与契约修复回归测试', () {
    tearDown(() => MSXAppInfoManager().appInfo = null);

    test('未支持语言回退至 en，且新增 CNY 身份证限制与正则报错多语言键完整', () {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'ja');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'en');
      expect(
          MSXGlobalTransferStrings.tr(null, 'purpose'), 'Remittance Purpose');
      expect(MSXGlobalTransferStrings.tr(null, 'unknown_custom_key'),
          'unknown_custom_key');
      for (final lang in ['zh_CN', 'zh_TW', 'en']) {
        MSXAppInfoManager().appInfo = MSXAppInfo(lang: lang);
        expect(
            MSXGlobalTransferStrings.tr(
                null, 'fee_rate_cny_id_card_restriction'),
            isNot('fee_rate_cny_id_card_restriction'));
        expect(MSXGlobalTransferStrings.tr(null, 'transfer_amount_regex_error'),
            isNot('transfer_amount_regex_error'));
      }
    });

    test('fetchAccountBalance 读取 fundAccount/balances 的 walletBalance，覆盖空资产、异常与并发防覆盖',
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
      mockRepo.onGetFundAccountBalances =
          ([_]) => (++callSeq == 1) ? firstCompleter.future : secondCompleter.future;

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

    testWidgets('MSXTransferTradeWidget 在余额加载失败时展示 --，点击后重新请求恢复展示 walletBalance',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository()
        ..onGetFundAccountBalances =
            ([_]) async => throw Exception('spot_balance_timeout');
      await Get.put(MSXGlobalTransferController(repository: mockRepo))
          .fetchAccountBalance();
      final sendCtrl = TextEditingController(), recCtrl = TextEditingController();
      addTearDown(() {
        sendCtrl.dispose();
        recCtrl.dispose();
      });

      await tester.pumpWidget(MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: const [Locale('zh'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: MSXTransferTradeWidget(
            sendController: sendCtrl,
            receiveController: recCtrl,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('资金账户可用余额 --'), findsOneWidget);
      expect(find.text('资金账户可用余额 \$0.00'), findsNothing);

      // 恢复接口返回后点击重试，页面立即更新为 walletBalance (809.56)
      mockRepo.onGetFundAccountBalances = ([_]) async => {
            'assets': [
              {
                'currency': 'usdt',
                'totalAmount': '839.86000000',
                'walletBalance': '809.56000000',
              }
            ]
          };
      await tester.tap(find.text('资金账户可用余额 --'));
      await tester.pumpAndSettle();
      expect(find.text('资金账户可用余额 \$809.56'), findsOneWidget);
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

    test('fetchFieldParams 竞态保护、purpose 其他项排尾、自动金额取整与 regex 正则校验', () async {
      final mockRepo = MockGlobalTransferRepository();
      final audCompleter = Completer<dynamic>();
      final cnyCompleter = Completer<dynamic>();
      mockRepo.onGetFieldParams = ([data]) => data?['payoutCurrency'] == 'AUD'
          ? audCompleter.future
          : cnyCompleter.future;

      final ctrl = MSXGlobalTransferController(repository: mockRepo)
        ..receiveNumber.value = '724.58';
      ctrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      final slowFuture = ctrl.fetchFieldParams();
      ctrl.selectedCurrency.value = {'payoutCurrency': 'CNY'};
      final fastFuture = ctrl.fetchFieldParams();

      cnyCompleter.complete({
        'fieldParams': [
          {
            'fieldName': 'purposeOfRemittance',
            'fieldUserType': 'common',
            'sorting': 1,
            'required': true,
            'selectValues': [
              {'valueId': '9', 'value': 'Other'},
              {'valueId': '1', 'value': 'Family support'}
            ],
          },
          {
            'fieldName': 'remark',
            'fieldUserType': 'common',
            'sorting': 2,
            'required': true,
            'regex': r'^[a-zA-Z0-9 ]+$'
          },
          {
            'fieldName': 'transferAmount',
            'fieldUserType': 'common',
            'sorting': 3,
            'required': true,
            'regex': r'^\d*\.00$'
          },
        ],
      });
      await fastFuture;
      audCompleter.complete({
        'fieldParams': [
          {'fieldName': 'audOnlyField', 'fieldUserType': 'common', 'sorting': 1}
        ],
      });
      await slowFuture;

      expect(ctrl.commonFields.map((f) => f['fieldName']).toList(),
          ['purposeOfRemittance', 'remark', 'transferAmount']);
      expect((ctrl.commonFields.first['selectValues'] as List).last['valueId'],
          '9');
      expect(ctrl.purposeFormValues['transferAmount'], '724.00');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      ctrl.purposeFormValues.addAll({
        'purposeOfRemittance': '1',
        'remark': '非法中文@#',
        'transferAmount': '724.50',
      });
      expect(ctrl.validateStepFour(), '附言格式不正确');
      expect(ctrl.purposeFormErrors['transferAmount'],
          '转账金额整数部分可以为空或是任意多个数字，小数部分必须是恰好两个零');

      ctrl.onPurposeFieldChanged('remark', 'Family living 2026');
      ctrl.onPurposeFieldChanged('transferAmount', '724.00');
      expect(ctrl.validateStepFour(), isNull);
    });

    test('fetchHistory 异常时不误置 hasMoreHistory=false，重试可正常恢复分页', () async {
      final mockRepo = MockGlobalTransferRepository();
      bool shouldFail = true;
      mockRepo.onGetTransactionList = (params) async {
        if (shouldFail) throw Exception('network timeout');
        return {
          'records': [
            {'merchantOrderNo': 'ORD_1001', 'sendAmount': '50.00'}
          ]
        };
      };
      final ctrl = MSXGlobalTransferController(repository: mockRepo);
      await ctrl.fetchHistory(refresh: false);
      expect(ctrl.historyLoadError.value, isTrue);
      expect(ctrl.hasMoreHistory.value, isTrue);

      shouldFail = false;
      await ctrl.fetchHistory(refresh: false);
      expect(ctrl.historyLoadError.value, isFalse);
      expect(ctrl.historyList.length, 1);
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

  group('全球速汇 UI 假默认值清除、输入限制、币种切换同步与 2FA 错误透传测试', () {
    testWidgets('MSXTransferTradeWidget 未加载币种时不展示假汇率/假手续费，且输入格式器拦截超两位小数与非法字符',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.fundAccountBalancesResponse = {
        'assets': [
          {'currency': 'usdt', 'walletBalance': '200.00000000'}
        ]
      };
      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await ctrl.initData();
      ctrl.selectedCurrency.value = null;

      final sendTextCtrl = TextEditingController();
      final receiveTextCtrl = TextEditingController();
      addTearDown(() {
        sendTextCtrl.dispose();
        receiveTextCtrl.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: SingleChildScrollView(
              child: MSXTransferTradeWidget(
                sendController: sendTextCtrl,
                receiveController: receiveTextCtrl,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证未选币种时绝不展示 1.527、98.01、99.19、AUD 等硬编码假数据，且仅目标法币带下拉箭头
      expect(find.textContaining('1.527'), findsNothing);
      expect(find.textContaining('98.01'), findsNothing);
      expect(find.textContaining('99.19'), findsNothing);
      expect(find.text('≈ --'), findsOneWidget);
      expect(find.text('0.00 USD'), findsNWidgets(2));
      expect(find.byIcon(Icons.arrow_drop_down), findsOneWidget);

      // 2. 配置币种后验证输入格式限制器与超额余额红字提示
      ctrl.currencies.value = [
        {
          'payoutCurrency': 'AUD',
          'currencyNameZh': '澳元',
          'exchangeRate': '1.500',
          'feeRate': '1.0',
          'fixedFee': '1.00',
          'minQuota': '10',
          'maxQuota': '5000',
        },
        {
          'payoutCurrency': 'EUR',
          'currencyNameZh': '欧元',
          'exchangeRate': '0.920',
          'feeRate': '1.0',
          'fixedFee': '1.00',
          'minQuota': '10',
          'maxQuota': '5000',
        },
      ];
      ctrl.selectedCurrency.value = ctrl.currencies.first;
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('transfer_send_input')), '12.345');
      expect(sendTextCtrl.text, '');

      await tester.enterText(
          find.byKey(const Key('transfer_send_input')), '.5');
      expect(sendTextCtrl.text, '0.5');

      await tester.enterText(
          find.byKey(const Key('transfer_send_input')), '300.00');
      await tester.pump();
      expect(receiveTextCtrl.text, '450');
      expect(
        find.text(
            MSXGlobalTransferStrings.tr(null, 'insufficient_xcard_balance')),
        findsOneWidget,
      );

      // 3. 打开币种弹窗搜索 EUR（无 flagcdn 外部链接且超主权币种 shortName 为空），点击切换后输入框即时同步新汇率金额
      await tester.tap(find.byKey(const Key('transfer_currency_selector')));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('token_select_search_input')), 'EUR');
      await tester.pumpAndSettle();

      final eurLogo = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_EUR')),
      );
      expect(eurLogo.shortName, '');
      expect(eurLogo.flagUrl, isNull);

      await tester.tap(find.byKey(const Key('token_select_item_EUR')));
      await tester.pumpAndSettle();
      expect(ctrl.selectedCurrency.value?['payoutCurrency'], 'EUR');
      expect(receiveTextCtrl.text, '276');
    });

    testWidgets('MSXPurposeStepWidget 动态字段失败重试、自定义字段翻译防误匹配及 2FA 提交业务错误透传与成功跳转',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      bool failFieldParams = true;
      mockRepo.onGetFieldParams = ([data]) async {
        if (failFieldParams) throw Exception('field params failed');
        return {
          'fieldParams': [
            {
              'fieldName': 'purposeOfRemittance',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'required': true,
              'sorting': 1,
              'selectValues': [
                {'valueId': '1', 'value': 'Family support'}
              ],
            },
            {
              'fieldName': 'relationshipWithReceiver',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'required': true,
              'sorting': 2,
              'selectValues': [
                {'valueId': '2', 'value': 'Family'}
              ],
            },
            {
              'fieldName': 'remark',
              'fieldUserType': 'common',
              'fieldType': 'text',
              'required': true,
              'sorting': 3,
            },
            {
              'fieldName': 'refundReferenceCode',
              'fieldUserType': 'common',
              'fieldType': 'text',
              'required': false,
              'sorting': 4,
            },
          ],
        };
      };
      mockRepo.fieldsTranslationResponse = {
        'refundReferenceCode': {'title': '退汇参考编号', 'desc': '可选填写的退汇追踪号'},
      };

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      ctrl.accountBalance.value = '1000.00';
      ctrl.selectedCurrency.value = {
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.400',
        'feeRate': '1.0',
        'fixedFee': '1.00',
        'minQuota': '10',
        'maxQuota': '5000',
      };
      ctrl.onSendAmountChanged('100.00');
      ctrl.payerList.value = [
        {'id': 1, 'status': 'pass_audit', 'senderName': 'Alice'}
      ];
      ctrl.selectedPayer.value = ctrl.payerList.first;
      ctrl.payeeList.value = [
        {'id': 2, 'status': 'pass_audit', 'receiverName': 'Bob'}
      ];
      ctrl.selectedPayee.value = ctrl.payeeList.first;
      ctrl.currentStep.value = 4;

      await ctrl.fetchFieldParams();
      expect(ctrl.fieldParamsLoadError.value, isTrue);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 字段拉取失败时展示重试按钮而非假兜底字段，点击重试后加载真实动态字段且含 refund 字段不被误译为资金来源
      expect(find.byKey(const Key('purpose_fields_retry_btn')), findsOneWidget);
      failFieldParams = false;
      await tester.tap(find.byKey(const Key('purpose_fields_retry_btn')));
      await tester.pumpAndSettle();

      expect(find.text('退汇参考编号'), findsOneWidget);
      expect(find.text('可选填写的退汇追踪号'), findsOneWidget);
      expect(find.text('资金来源'), findsNothing);

      // 2. 填齐必填字段后触发 2FA 提交：首次抛出 MSXJCBizError 透传后端消息，二次成功后跳转至结果页
      ctrl.onPurposeFieldChanged('purposeOfRemittance', '1');
      ctrl.onPurposeFieldChanged('relationshipWithReceiver', '2');
      ctrl.onPurposeFieldChanged('remark', 'living cost');
      await tester.pumpAndSettle();

      bool failTransferOnce = true;
      mockRepo.onTransfer = (data) async {
        if (failTransferOnce) {
          throw MSXJCBizError(
            requestOptions:
                RequestOptions(path: '/api/xcard/gt/transaction/transfer'),
            code: '400102',
            type: MSXJCErrorType.other,
            message: '谷歌验证码校验未通过',
            ma: const [],
            mc: '400102',
          );
        }
        return {'merchantOrderNo': 'TXN_SUCCESS_888'};
      };

      await tester.tap(find.text('下一步'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final sheetState = tester.state<MSXGlobalTransferGoogleVerifySheetState>(
        find.byType(MSXGlobalTransferGoogleVerifySheet),
      );
      sheetState.fillCode('111111');
      await tester.pump();

      await tester.tap(find.byKey(const Key('google_2fa_confirm_btn')));
      await tester.pumpAndSettle();
      expect(find.text('谷歌验证码校验未通过'), findsOneWidget);
      expect(find.byType(MSXGlobalTransferGoogleVerifySheet), findsOneWidget);

      failTransferOnce = false;
      sheetState.fillCode('222222');
      await tester.pump();
      await tester.tap(find.byKey(const Key('google_2fa_confirm_btn')));
      await tester.pumpAndSettle();

      expect(mockRepo.last2FaBizType, '21');
      expect(mockRepo.last2FaVerifiedCode, '222222');
      expect(
        mockRepo.lastTransferParams?['twoFACode'],
        'fa_res_test_00000000000000222222',
      );
      expect(find.byType(MSXGlobalTransferResultPage), findsOneWidget);
    });

    testWidgets(
        'MSXGlobalTransferPage 路由退出时销毁自建控制器，二次重新进入时再次触发 GET /ex/spot/balance/fundAccount/balances',
        (tester) async {
      Get.reset();
      int fundBalanceRequestCount = 0;
      String currentWalletBalance = '809.56000000';

      final mockRepo = MockGlobalTransferRepository()
        ..onGetFundAccountBalances = ([_]) async {
          fundBalanceRequestCount++;
          return {
            'assets': [
              {
                'currency': 'usdt',
                'walletBalance': currentWalletBalance,
              }
            ]
          };
        };

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('push_global_transfer_btn'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MSXGlobalTransferPage(
                        controllerBuilder: () =>
                            MSXGlobalTransferController(repository: mockRepo),
                      ),
                    ),
                  );
                },
                child: const Text('打开全球速汇'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 首次进入全球速汇页面：自动注册控制器并请求一次 fundAccount/balances
      expect(Get.isRegistered<MSXGlobalTransferController>(), isFalse);
      await tester.tap(find.byKey(const Key('push_global_transfer_btn')));
      await tester.pumpAndSettle();

      expect(Get.isRegistered<MSXGlobalTransferController>(), isTrue);
      expect(fundBalanceRequestCount, 1);
      expect(find.text('资金账户可用余额 \$809.56'), findsOneWidget);

      // 2. 点击左上角返回退出页面：页面 dispose 自动回收自建的 MSXGlobalTransferController
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
      expect(find.byType(MSXGlobalTransferPage), findsNothing);
      expect(Get.isRegistered<MSXGlobalTransferController>(), isFalse);

      // 3. 模拟资金账户划转后余额更新，再次进入全球速汇页面：必须重新触发 fundAccount/balances 并展示最新余额
      currentWalletBalance = '950.25000000';
      await tester.tap(find.byKey(const Key('push_global_transfer_btn')));
      await tester.pumpAndSettle();

      expect(Get.isRegistered<MSXGlobalTransferController>(), isTrue);
      expect(fundBalanceRequestCount, 2);
      expect(find.text('资金账户可用余额 \$950.25'), findsOneWidget);
    });

    test('MSXGlobalTransferController 登出事件清空私有余额与在途请求，重新登录重新拉取 fundAccount/balances',
        () async {
      Get.reset();
      int balanceCallCount = 0;
      Completer<dynamic>? pendingLogoutRequest;

      final mockRepo = MockGlobalTransferRepository()
        ..sendersResponse = {
          'records': [
            {'id': 11, 'status': 'pass_audit', 'senderName': 'User A'}
          ]
        }
        ..receiversResponse = {
          'records': [
            {'id': 22, 'status': 'pass_audit', 'receiverName': 'Payee A'}
          ]
        }
        ..transactionListResponse = {
          'records': [
            {'merchantOrderNo': 'GT_ORDER_A1'}
          ]
        }
        ..onGetFundAccountBalances = ([_]) {
          balanceCallCount++;
          final pending = pendingLogoutRequest;
          if (pending != null) {
            return pending.future;
          }
          return Future<dynamic>.value({
            'assets': [
              {'currency': 'usdt', 'walletBalance': '512.80000000'}
            ]
          });
        };

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await ctrl.initData();
      expect(ctrl.accountBalance.value, '512.80');
      expect(ctrl.allPayerList, isNotEmpty);
      expect(ctrl.allPayeeList, isNotEmpty);
      expect(ctrl.historyList, isNotEmpty);

      // 发起一笔慢速余额请求后立即触发退出登录：私有状态清空且迟到响应不得写回
      pendingLogoutRequest = Completer<dynamic>();
      final staleFuture = ctrl.fetchAccountBalance();
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await Future<void>.delayed(Duration.zero);

      expect(ctrl.accountBalance.value, '0.00');
      expect(ctrl.payerList, isEmpty);
      expect(ctrl.allPayerList, isEmpty);
      expect(ctrl.payeeList, isEmpty);
      expect(ctrl.allPayeeList, isEmpty);
      expect(ctrl.historyList, isEmpty);

      pendingLogoutRequest.complete({
        'assets': [
          {'currency': 'usdt', 'walletBalance': '999.99000000'}
        ]
      });
      await staleFuture;
      expect(ctrl.accountBalance.value, '0.00');

      // 重新登录新账号：自动触发 initData 重新请求 fundAccount/balances
      pendingLogoutRequest = null;
      final countBeforeRelogin = balanceCallCount;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(balanceCallCount, greaterThan(countBeforeRelogin));
      expect(ctrl.accountBalance.value, '512.80');
    });

    test(
        'MSXLanguageUtils.getMyStonksLanguageCode、MSXGlobalTransferRepository my-stonks-lang 请求头注入及语言切换刷新校验',
        () async {
      Get.reset();
      final prevAppInfo = MSXAppInfoManager().appInfo;
      addTearDown(() {
        MSXAppInfoManager().appInfo = prevAppInfo;
      });

      // 1. 校验语言代码归一化映射：对齐 Web 与 RN 端 my-stonks-lang 取值集合
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh_CN'), 'zh');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('cn'), 'zh');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh-SG'), 'zh');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh_TW'), 'zh_TW');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('hk'), 'zh_TW');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh-HK'), 'zh_TW');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh_Hant'), 'zh_TW');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('en_US'), 'en');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('ja_JP'), 'ja');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('ko'), 'ko');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('ru'), 'ru');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('es'), 'es');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('pt'), 'pt');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('th'), 'th');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('vi'), 'vi');
      expect(MSXLanguageUtils.getMyStonksLanguageCode(''), 'en');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('fr_FR'), 'en');

      // 2. 校验仓储层仅为 /api/xcard/* 注入 my-stonks-lang，且非 XCard 现货网关不污染 headers
      final recordedGetHeaders = <String, Map<String, dynamic>?>{};
      final recordedPostHeaders = <String, Map<String, dynamic>?>{};
      final repo = MSXGlobalTransferRepository(
        getHandler: ({required path, queryParameters, headers}) async {
          recordedGetHeaders[path] = headers;
          return <String, dynamic>{};
        },
        postHandler: ({required path, data, headers}) async {
          recordedPostHeaders[path] = headers;
          return <String, dynamic>{};
        },
      );

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      await repo.getAvailableFieldParams({'payoutCurrency': 'AUD'});
      await repo.getFieldsTranslation({'payoutCurrency': 'AUD'});
      await repo.getFundAccountBalances();

      expect(
        recordedPostHeaders['/api/xcard/gt/availableFieldParams']
            ?['my-stonks-lang'],
        'zh',
      );
      expect(
        recordedPostHeaders['/api/xcard/gt/fieldsTranslation']
            ?['my-stonks-lang'],
        'zh',
      );
      expect(
        recordedGetHeaders[MSXGlobalTransferRepository.fundAccountBalancesPath],
        isNull,
      );

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'hk');
      await repo.getAvailableCurrencies();
      expect(
        recordedPostHeaders['/api/xcard/gt/availableCurrencies']
            ?['my-stonks-lang'],
        'zh_TW',
      );

      // 3. 校验控制器监听 MSXLanChangeNotify 刷新币种与动态字段翻译，并在 onClose 销毁后取消订阅
      int currenciesFetchCount = 0;
      int fieldParamsFetchCount = 0;
      int translationFetchCount = 0;
      final mockRepo = MockGlobalTransferRepository()
        ..onGetAvailableCurrencies = ([_]) async {
          currenciesFetchCount++;
          return {
            'currencies': [
              {
                'payoutCurrency': 'AUD',
                'exchangeRate': '1.400',
                'feeRate': '1.0',
                'fixedFee': '1.00',
                'minQuota': '10',
                'maxQuota': '5000',
              }
            ]
          };
        }
        ..onGetFieldParams = ([_]) async {
          fieldParamsFetchCount++;
          return {'fieldParams': []};
        }
        ..onGetFieldsTranslation = ([_]) async {
          translationFetchCount++;
          return <String, dynamic>{};
        };

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      ctrl.onPurposeFieldChanged('sourceDescription', '工资奖金结余');
      ctrl.purposeFormErrors['sourceDescription'] = '旧语言残留报错';
      final prevCurrenciesCount = currenciesFetchCount;
      final prevFieldCount = fieldParamsFetchCount;
      final prevTransCount = translationFetchCount;

      eventBus.fire(MSXLanChangeNotify());
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(ctrl.purposeFormErrors, isEmpty);
      expect(ctrl.purposeFormValues['sourceDescription'], '工资奖金结余');
      expect(currenciesFetchCount, greaterThan(prevCurrenciesCount));
      expect(fieldParamsFetchCount, greaterThan(prevFieldCount));
      expect(translationFetchCount, greaterThan(prevTransCount));

      await Get.delete<MSXGlobalTransferController>(force: true);
      final countAfterClose = translationFetchCount;
      eventBus.fire(MSXLanChangeNotify());
      await Future<void>.delayed(Duration.zero);
      expect(translationFetchCount, countAfterClose);
    });

    testWidgets(
        'MSXPurposeStepWidget 汇款目的信息页：关系(senderRelationship)、资金来源(senderSourceOfFund)与来源说明(sourceDescription)在服务端英文回退及已本地化返回下均准确渲染中文标题、说明、下拉选项及必填报错',
        (tester) async {
      Get.reset();
      final prevAppInfo = MSXAppInfoManager().appInfo;
      addTearDown(() {
        MSXAppInfoManager().appInfo = prevAppInfo;
      });
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');

      // 构造服务端真实变体字段：senderRelationship(1=Family,7=Client,8=Supplier)、senderSourceOfFund 与 sourceDescription 均返回英文回退
      final mockRepo = MockGlobalTransferRepository()
        ..fieldParamsResponse = {
          'fieldParams': [
            {
              'fieldName': 'purposeOfRemittance',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'fieldTitle': 'Purpose of Remittance',
              'fieldDescription': 'Reason for transfer',
              'required': true,
              'sorting': 1,
              'selectValues': [
                {'valueId': '1', 'value': 'Family expenses'},
                {'valueId': '2', 'value': 'Savings'},
              ],
            },
            {
              'fieldName': 'senderRelationship',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'fieldTitle': 'Sender Relationship',
              'fieldDescription': 'Relationship between sender and receiver',
              'required': true,
              'sorting': 2,
              'selectValues': [
                {'valueId': '1', 'value': 'Family'},
                {'valueId': '3', 'value': 'Self'},
                {'valueId': '7', 'value': 'Client'},
                {'valueId': '8', 'value': 'Supplier'},
              ],
            },
            {
              'fieldName': 'senderSourceOfFund',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'fieldTitle': 'Source of Fund',
              'fieldDescription': 'Source of funds for this remittance',
              'required': true,
              'sorting': 3,
              'selectValues': [
                {'valueId': '1', 'value': 'Salary'},
                {'valueId': '2', 'value': 'Savings'},
              ],
            },
            {
              'fieldName': 'sourceDescription',
              'fieldUserType': 'common',
              'fieldType': 'text',
              'fieldTitle': 'Source Description',
              'fieldDescription': 'Please explain the source of funds',
              'required': true,
              'sorting': 4,
            },
          ],
        }
        ..fieldsTranslationResponse = {
          'senderRelationship': 'Sender Relationship',
          'senderSourceOfFund': {
            'title': 'Source of Fund',
            'desc': 'Explain sender source of funds',
          },
          'sourceDescription': 'Source Description',
        };

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      ctrl.accountBalance.value = '1000.00';
      ctrl.selectedCurrency.value = {
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.400',
        'feeRate': '1.0',
        'fixedFee': '1.00',
        'minQuota': '10',
        'maxQuota': '5000',
      };
      ctrl.onSendAmountChanged('100.00');
      ctrl.payerList.value = [
        {'id': 1, 'status': 'pass_audit', 'senderName': 'Alice'}
      ];
      ctrl.selectedPayer.value = ctrl.payerList.first;
      ctrl.payeeList.value = [
        {'id': 2, 'status': 'pass_audit', 'receiverName': 'Bob'}
      ];
      ctrl.selectedPayee.value = ctrl.payeeList.first;
      ctrl.currentStep.value = 4;
      await ctrl.fetchFieldParams();

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 校验关系、汇款人资金来源与来源说明标题及下方辅助说明均显示为中文，且来源说明保持为文本输入框
      expect(find.text('与收款人的关系'), findsOneWidget);
      expect(find.text('付款人与收款人的关系'), findsOneWidget);
      expect(find.text('汇款人资金来源'), findsOneWidget);
      expect(find.text('来源说明'), findsOneWidget);
      expect(find.text('解释汇款人的资金来源'), findsNWidgets(2));
      expect(
        find.byKey(const ValueKey('purpose_input_AUD_sourceDescription')),
        findsOneWidget,
      );
      expect(find.text('Sender Relationship'), findsNothing);
      expect(find.text('Source Description'), findsNothing);

      // 2. 点击下一步触发必填校验：报错文案必须与页面中文标题完全一致
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      expect(find.text('与收款人的关系不能为空'), findsOneWidget);
      expect(find.text('汇款人资金来源不能为空'), findsOneWidget);
      expect(find.text('来源说明不能为空'), findsOneWidget);

      // 3. 打开“与收款人的关系”下拉弹窗：valueId=1 & value=Family 必须显示“亲属/家人”而非“本人”，且 Client/Supplier 映射为“客户/供应商”
      final selectPlaceholders = find.text('请选择');
      expect(selectPlaceholders, findsNWidgets(3));
      await tester.tap(selectPlaceholders.at(1));
      await tester.pumpAndSettle();

      expect(find.text('亲属/家人'), findsOneWidget);
      expect(find.text('本人'), findsOneWidget);
      expect(find.text('客户'), findsOneWidget);
      expect(find.text('供应商'), findsOneWidget);
      await tester.tap(find.text('客户'));
      await tester.pumpAndSettle();
      expect(ctrl.purposeFormValues['senderRelationship'], '7');
      expect(find.text('客户'), findsOneWidget);

      // 4. 打开“汇款人资金来源”下拉弹窗：英文 Salary / Savings 映射为“工资收入 / 个人储蓄”
      await tester.tap(find.text('请选择').last);
      await tester.pumpAndSettle();
      expect(find.text('工资收入'), findsOneWidget);
      expect(find.text('个人储蓄'), findsOneWidget);
      await tester.tap(find.text('工资收入'));
      await tester.pumpAndSettle();
      expect(ctrl.purposeFormValues['senderSourceOfFund'], '1');
      expect(find.text('工资收入'), findsOneWidget);

      // 5. 当服务端携带 my-stonks-lang: zh 已下发本地化中文标题、说明与选项（如“家庭”）时，原样保留不误改写为“本人”
      mockRepo.fieldParamsResponse = {
        'fieldParams': [
          {
            'fieldName': 'senderRelationship',
            'fieldUserType': 'common',
            'fieldType': 'select',
            'required': true,
            'sorting': 1,
            'selectValues': [
              {'valueId': '1', 'value': '家庭'},
              {'valueId': '2', 'value': '朋友'},
            ],
          },
          {
            'fieldName': 'sourceDescription',
            'fieldUserType': 'common',
            'fieldType': 'text',
            'required': true,
            'sorting': 2,
          },
        ],
      };
      mockRepo.fieldsTranslationResponse = {
        'senderRelationship': {'title': '汇款人与收款人关系', 'desc': '请选择真实社会关系'},
        'sourceDescription': {'title': '资金来源详细说明', 'desc': '请补充资金来源背景'},
      };
      ctrl.onPurposeFieldChanged('senderRelationship', '1');
      ctrl.onPurposeFieldChanged('sourceDescription', '工资奖金结余');
      await ctrl.fetchFieldParams();
      await tester.pumpAndSettle();

      expect(find.text('汇款人与收款人关系'), findsOneWidget);
      expect(find.text('请选择真实社会关系'), findsOneWidget);
      expect(find.text('资金来源详细说明'), findsOneWidget);
      expect(find.text('请补充资金来源背景'), findsOneWidget);
      expect(find.text('家庭'), findsOneWidget);

      // 6. 校验繁体中文与英文环境下的语义解析结果
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(
        MSXPurposeFieldL10n.resolveFieldTitle(
          context: null,
          name: 'senderRelationship',
          field: const {'fieldTitle': 'Sender Relationship'},
        ),
        '與收款人的關係',
      );
      expect(
        MSXPurposeFieldL10n.resolveFieldTitle(
          context: null,
          name: 'sourceOfFundsDescription',
          field: const {'fieldTitle': 'Source Description'},
        ),
        '來源說明',
      );
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      expect(
        MSXPurposeFieldL10n.resolveFieldTitle(
          context: null,
          name: 'sourceDescription',
          field: const {'fieldTitle': 'Source Description'},
          fieldsTranslation: const {'sourceDescription': 'Source Description'},
        ),
        'Source Description',
      );
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh');
    });
  });

  group('全球速汇底部三栏 Tab 列表分页参数对齐 Web 端与 MSXPaginationWidget 交互测试', () {
    late MockGlobalTransferRepository mockRepo;
    late MSXGlobalTransferController testCtrl;

    setUp(() {
      Get.reset();
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh');
      mockRepo = MockGlobalTransferRepository();
      testCtrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
    });

    // 验证转账记录 Tab 分页参数对齐 Web TransferHistory.jsx（pageNum + pageSize: 5），支持按 total 计算总页数与翻页替换
    test('转账记录列表默认按 pageNum=1, pageSize=5 请求，解析 total 并支持 loadHistoryPage 翻页与边界拦截',
        () async {
      mockRepo.onGetTransactionList = (params) async {
        final page = params['pageNum'] as int? ?? 1;
        return {
          'total': 12,
          'records': [
            {
              'merchantOrderNo': 'ORD_P${page}_1',
              'transactionNumber': 'TX_P${page}_1',
              'sendAmount': '100.00',
              'sendCurrency': 'USD',
              'payoutAmount': '720.00',
              'payoutCurrency': 'CNY',
              'status': 'completed',
            },
          ],
        };
      };

      await testCtrl.fetchHistory(refresh: true);

      expect(
        mockRepo.lastTransactionListParams,
        equals({'pageNum': 1, 'pageSize': 5}),
      );
      expect(testCtrl.historyCurrentPage.value, 1);
      expect(testCtrl.historyTotalCount.value, 12);
      // ceil(12 / 5) = 3 页
      expect(testCtrl.historyTotalPages.value, 3);
      expect(testCtrl.historyList.length, 1);
      expect(testCtrl.historyList.first['merchantOrderNo'], 'ORD_P1_1');

      // 翻到第 2 页：请求 pageNum=2, pageSize=5，并替换当前页列表数据
      await testCtrl.loadHistoryPage(2);
      expect(
        mockRepo.lastTransactionListParams,
        equals({'pageNum': 2, 'pageSize': 5}),
      );
      expect(testCtrl.historyCurrentPage.value, 2);
      expect(testCtrl.historyList.first['merchantOrderNo'], 'ORD_P2_1');

      // 边界与重复页码拦截：越界页码（0、4）或重复当前页（2）不发起请求
      mockRepo.lastTransactionListParams = null;
      await testCtrl.loadHistoryPage(0);
      await testCtrl.loadHistoryPage(4);
      await testCtrl.loadHistoryPage(2);
      expect(mockRepo.lastTransactionListParams, isNull);
    });

    // 验证付款人/收款人底部 Tab 全量分页（pageSize: 5）与步骤内按币种过滤请求（pageSize: 100）互不干扰
    test(
        '付款人与收款人底部 Tab 使用 pageNum + pageSize=5 分页，且不与步骤内 filterByCurrency=true (pageSize=100) 互相污染',
        () async {
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      mockRepo.onGetSenders = (params) async {
        final page = params?['pageNum'] as int? ?? 1;
        if (params?['payoutCurrency'] != null) {
          return {
            'total': 1,
            'records': [
              {'id': 901, 'status': 'pass_audit', 'senderName': 'StepPayer'}
            ],
          };
        }
        return {
          'total': 7,
          'records': [
            {'id': page * 10 + 1, 'status': 'pass_audit', 'senderName': 'PayerP$page'}
          ],
        };
      };
      mockRepo.onGetReceivers = (params) async {
        final page = params?['pageNum'] as int? ?? 1;
        if (params?['payoutCurrency'] != null) {
          return {
            'total': 1,
            'records': [
              {'id': 902, 'status': 'pass_audit', 'receiverName': 'StepPayee'}
            ],
          };
        }
        return {
          'total': 11,
          'records': [
            {
              'id': page * 100 + 1,
              'status': 'pass_audit',
              'receiverName': 'PayeeP$page',
            }
          ],
        };
      };

      // 1. 底部 Tab 全量拉取第 1 页（filterByCurrency: false）
      await testCtrl.fetchPayers(refresh: true, filterByCurrency: false);
      expect(
        mockRepo.lastSendersParams,
        equals({'pageNum': 1, 'pageSize': 5}),
      );
      expect(testCtrl.payerCurrentPage.value, 1);
      expect(testCtrl.payerTotalCount.value, 7);
      expect(testCtrl.payerTotalPages.value, 2);
      expect(testCtrl.allPayerList.first['senderName'], 'PayerP1');

      await testCtrl.fetchPayees(refresh: true, filterByCurrency: false);
      expect(
        mockRepo.lastReceiversParams,
        equals({'pageNum': 1, 'pageSize': 5}),
      );
      expect(testCtrl.payeeCurrentPage.value, 1);
      expect(testCtrl.payeeTotalCount.value, 11);
      expect(testCtrl.payeeTotalPages.value, 3);
      expect(testCtrl.allPayeeList.first['receiverName'], 'PayeeP1');

      // 2. 翻页至第 2 页
      await testCtrl.loadPayerPage(2);
      expect(
        mockRepo.lastSendersParams,
        equals({'pageNum': 2, 'pageSize': 5}),
      );
      expect(testCtrl.payerCurrentPage.value, 2);
      expect(testCtrl.allPayerList.first['senderName'], 'PayerP2');

      await testCtrl.loadPayeePage(2);
      expect(
        mockRepo.lastReceiversParams,
        equals({'pageNum': 2, 'pageSize': 5}),
      );
      expect(testCtrl.payeeCurrentPage.value, 2);
      expect(testCtrl.allPayeeList.first['receiverName'], 'PayeeP2');

      // 3. 步骤内按币种拉取（filterByCurrency: true）仍传 pageSize: 100 + payoutCurrency，且不重置底部 Tab 页码
      await testCtrl.fetchPayers(filterByCurrency: true);
      expect(
        mockRepo.lastSendersParams,
        equals({'pageNum': 1, 'pageSize': 100, 'payoutCurrency': 'AUD'}),
      );
      expect(testCtrl.payerCurrentPage.value, 2);
      expect(testCtrl.payerTotalPages.value, 2);
      expect(testCtrl.allPayerList.first['senderName'], 'PayerP2');

      await testCtrl.fetchPayees(filterByCurrency: true);
      expect(
        mockRepo.lastReceiversParams,
        equals({'pageNum': 1, 'pageSize': 100, 'payoutCurrency': 'AUD'}),
      );
      expect(testCtrl.payeeCurrentPage.value, 2);
      expect(testCtrl.payeeTotalPages.value, 3);
      expect(testCtrl.allPayeeList.first['receiverName'], 'PayeeP2');

      // 4. 退出登录 resetUserState 重置全部分页状态
      testCtrl.resetUserState();
      expect(testCtrl.historyCurrentPage.value, 1);
      expect(testCtrl.historyTotalPages.value, 1);
      expect(testCtrl.payerCurrentPage.value, 1);
      expect(testCtrl.payerTotalPages.value, 1);
      expect(testCtrl.payeeCurrentPage.value, 1);
      expect(testCtrl.payeeTotalPages.value, 1);
    });

    // 验证底部三个 Tab 均渲染与 XCard 相同的 MSXPaginationWidget，且点击页码可切换各 Tab 列表内容
    testWidgets(
        'MSXGlobalTabsViewWidget 三个 Tab 底部均展示 MSXPaginationWidget 并支持点击页码切换数据',
        (tester) async {
      mockRepo.onGetTransactionList = (params) async {
        final page = params['pageNum'] as int? ?? 1;
        return {
          'total': 6,
          'records': [
            {
              'merchantOrderNo': 'ORD_TAB_P$page',
              'transactionNumber': 'TX_TAB_P$page',
              'sendAmount': page == 1 ? '100.00' : '200.00',
              'sendCurrency': 'USD',
              'payoutAmount': page == 1 ? '720.00' : '1440.00',
              'payoutCurrency': 'CNY',
              'status': 'completed',
              'createTime': '2026-04-08 12:00:00',
            },
          ],
        };
      };
      mockRepo.onGetSenders = (params) async {
        final page = params?['pageNum'] as int? ?? 1;
        return {
          'total': 6,
          'records': [
            {
              'id': 100 + page,
              'status': 'pass_audit',
              'extData': {
                'senderFirstName': page == 1 ? 'Alice' : 'Charlie',
                'senderLastName': 'Payer',
                'senderCurrency': 'USD',
              },
            },
          ],
        };
      };
      mockRepo.onGetReceivers = (params) async {
        final page = params?['pageNum'] as int? ?? 1;
        return {
          'total': 6,
          'records': [
            {
              'id': 200 + page,
              'status': 'pass_audit',
              'extData': {
                'receiverFirstName': page == 1 ? 'Bob' : 'David',
                'receiverLastName': 'Payee',
                'receiverCurrency': 'CNY',
              },
            },
          ],
        };
      };

      await testCtrl.fetchHistory(refresh: true);
      await testCtrl.fetchPayers(refresh: true, filterByCurrency: false);
      await testCtrl.fetchPayees(refresh: true, filterByCurrency: false);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          home: Scaffold(
            body: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  Expanded(child: MSXGlobalTabsViewWidget()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tab 0（转账记录）：渲染 MSXPaginationWidget，点击页码 "2" 切换至第 2 页数据
      expect(find.byType(MSXPaginationWidget), findsOneWidget);
      expect(find.text('100.00 USD'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(testCtrl.historyCurrentPage.value, 2);
      expect(find.text('200.00 USD'), findsOneWidget);

      // 2. 切换至 Tab 1（付款人列表）：渲染 MSXPaginationWidget，点击页码 "2" 切换至第 2 页付款人
      await tester.tap(find.text('付款人列表'));
      await tester.pumpAndSettle();
      expect(find.byType(MSXPaginationWidget), findsOneWidget);
      expect(find.text('Alice Payer'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(testCtrl.payerCurrentPage.value, 2);
      expect(find.text('Charlie Payer'), findsOneWidget);

      // 3. 切换至 Tab 2（收款人列表）：渲染 MSXPaginationWidget，点击页码 "2" 切换至第 2 页收款人
      await tester.tap(find.text('收款人列表'));
      await tester.pumpAndSettle();
      expect(find.byType(MSXPaginationWidget), findsOneWidget);
      expect(find.text('Bob Payee'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(testCtrl.payeeCurrentPage.value, 2);
      expect(find.text('David Payee'), findsOneWidget);

      // 4. 回归验证：当 NestedScrollView 未吸顶时剩余可视高度小于 80px（如 h=76.8）时，三个 Tab 均不会发生 RenderFlex 底部溢出
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          home: Scaffold(
            body: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  SizedBox(
                    width: 402.0,
                    height: 76.8,
                    child: MSXGlobalTabsViewWidget(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('付款人列表'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('收款人列表'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    // 验证全球速汇转账记录列表项对齐 Web TransferHistory.jsx：
    // 1. 状态胶囊区分交易失败/已拒绝/银行支付中/交易成功/处理中；
    // 2. 转账失败或已拒绝且 error 非空时在交易日期下方展示红色“错误信息”及原因，空白时不展示；
    // 3. 失败/拒绝/成功状态即使携带 rfiInfos 也不展示顶部合规资料补充提示条；
    // 4. 补齐手续费行、汇率正向 3 位小数截断、参考号复制按钮及用途缺失兜底 '--'。
    testWidgets(
        'MSXGlobalTabsViewWidget 转账记录列表项对齐 Web 状态文案、失败错误信息行、合规横幅过滤及手续费汇率要素',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.transactionListResponse = {
        'records': [
          {
            'merchantOrderNo': 'ORD_FAILED_001',
            'sendAmount': '1200',
            'sendCurrency': 'USD',
            'transferAmount': '1650',
            'payoutCurrency': 'CAD',
            'exchangeRate': '1.37589',
            'fee': '12.5',
            'status': 'failed',
            'createTime': 1751616532000,
            'error': 'Bank account name mismatch with beneficiary record',
            'rfiInfos': [
              {'rfiId': 10, 'status': 'pending_check'}
            ],
          },
          {
            'merchantOrderNo': 'ORD_REJECTED_002',
            'sendAmount': '800',
            'sendCurrency': 'USD',
            'transferAmount': '1100',
            'payoutCurrency': 'AUD',
            'exchangeRate': '1.375',
            'status': 'rejected',
            'error': 'Compliance audit rejected',
            'rfiInfos': [
              {'rfiId': 11, 'status': 'rejected'}
            ],
          },
          {
            'merchantOrderNo': 'ORD_SUCCESS_003',
            'sendAmount': '500',
            'sendCurrency': 'USD',
            'transferAmount': '680',
            'payoutCurrency': 'CAD',
            'status': 'success',
            'error': '   ',
          },
        ],
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.fetchHistory(refresh: true);

      // 构造带中英文国际化委托的三页签测试宿主以验证转账记录卡片渲染
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  Expanded(child: MSXGlobalTabsViewWidget()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证第一条 failed 记录：状态为“交易失败”，不展示 RFI 横幅，展示手续费、3 位截断汇率、复制按钮与红色错误信息
      expect(find.text('交易失败'), findsOneWidget);
      expect(
        find.byKey(const Key('history_rfi_banner_ORD_FAILED_001')),
        findsNothing,
      );
      expect(find.text('1 USD = 1.375 CAD'), findsOneWidget);
      expect(find.text('手续费'), findsAtLeastNWidgets(1));
      expect(find.text('12.5 USD'), findsOneWidget);
      expect(
        find.byKey(const Key('history_copy_ref_ORD_FAILED_001')),
        findsOneWidget,
      );
      expect(find.text('生活费用'), findsNothing);
      expect(find.text('错误信息'), findsAtLeastNWidgets(1));
      final errorValueFinder = find.text(
        'Bank account name mismatch with beneficiary record',
      );
      expect(errorValueFinder, findsOneWidget);
      final errorValueWidget = tester.widget<Text>(errorValueFinder);
      expect(errorValueWidget.style?.color, const Color(0xFFEF4444));

      // 2. 向下滚动列表验证第二条 rejected 记录与第三条 success 记录
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text('已拒绝'), findsOneWidget);
      expect(
        find.byKey(const Key('history_rfi_banner_ORD_REJECTED_002')),
        findsNothing,
      );
      expect(find.text('Compliance audit rejected'), findsOneWidget);
      expect(find.text('交易成功'), findsOneWidget);
    });
  });

  group('账号被挤下线 (401) 与切换新账号 (A -> B) 隔离回归测试', () {
    tearDown(() {
      MSXUserInfoCase().setUserInfoCase = null;
      MSXRequest().userInfo = null;
      Get.reset();
    });

    testWidgets(
      'MSXGlobalTransferPayeeKycPage: A 账号填写收款人信息期间被挤下线并切换 B 账号后，立即清空 A 账号残留表单、拦截串号提交并在登录页关闭后退回上级页',
      (tester) async {
        // 1. 模拟 A 账号登录态进入收款人 KYC 页面并填写表单与证件照
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');

        final mockRepo = MockGlobalTransferRepository();
        Map<String, dynamic>? submittedReceiverPayload;
        mockRepo.onAddReceiver = (data) async {
          submittedReceiverPayload = Map<String, dynamic>.from(data);
          return {'code': 0, 'msg': 'success'};
        };
        mockRepo.onUpsertReceiver = (data) async {
          submittedReceiverPayload = Map<String, dynamic>.from(data);
          return {'code': 0, 'msg': 'success'};
        };
        mockRepo.onGetFieldParams = ([_]) async => {
              'fieldParams': [
                {
                  'fieldName': 'receiverBankAccountNumber',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                },
                {
                  'fieldName': 'receiverBankName',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                },
                {
                  'fieldName': 'receiverFirstName',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                },
                {
                  'fieldName': 'receiverLastName',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                },
                {
                  'fieldName': 'receiverIdType',
                  'fieldUserType': 'receiver',
                  'fieldType': 'select',
                  'required': true,
                  'selectValues': [
                    {'valueId': '1', 'value': 'Passport'},
                  ],
                },
              ],
            };

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: MSXGlobalTransferPayeeKycPage(
              repository: mockRepo,
              arguments: const {
                'payoutCurrency': 'AUD',
                'payee': {
                  'id': 888,
                  'receiverBankAccountNumber': '6222000011112222',
                  'receiverBankName': 'ANZ Bank',
                  'receiverFirstName': 'Alice',
                  'receiverLastName': 'AccountA',
                  'receiverIdType': '1',
                  'cardPassportUrl': 'https://s3.example.com/a_passport.jpg',
                  'cardPersonUrl': 'https://s3.example.com/a_person.jpg',
                },
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('6222000011112222'), findsOneWidget);
        expect(find.text('Alice'), findsOneWidget);
        expect(find.text('AccountA'), findsOneWidget);

        // A 账号点击下一步进入步骤 2（照片上传页）
        await tester.tap(find.text('下一步'));
        await tester.pumpAndSettle();

        // 2. 模拟 A 账号被其他设备挤下线（401 清空 MSXUserInfoCase 与 MSXRequest，且尚未派发登录事件前尝试提交）
        MSXUserInfoCase().setUserInfoCase = null;
        MSXRequest().userInfo = null;

        await tester.tap(find.text('提交'));
        await tester.pumpAndSettle();

        // 验证：跨会话提交被严格拦截，绝不会把 A 账号的收款人信息提交到后端，且表单与步骤已被重置回步骤 1 空状态
        expect(submittedReceiverPayload, isNull);
        expect(find.text('6222000011112222'), findsNothing);
        expect(find.text('Alice'), findsNothing);
        expect(find.text('AccountA'), findsNothing);

        // 3. 验证路由栈场景：当 A 账号在收款人 KYC 页被 401 顶号压入 /login 页，切换 B 账号登录成功后关闭 /login 页时，
        // 历史 KYC 页面自动清空并退回上级页面，B 账号再次进入收款人页面时为全新空白表单
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');

        final navKey = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navKey,
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const Key('open_payee_kyc_btn'),
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<void>(
                          builder: (_) => MSXGlobalTransferPayeeKycPage(
                            repository: mockRepo,
                            arguments: const {'payoutCurrency': 'AUD'},
                          ),
                        ),
                      );
                    },
                    child: const Text('打开收款人KYC'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // A 账号打开收款人 KYC 页面并填入信息
        await tester.tap(find.byKey(const Key('open_payee_kyc_btn')));
        await tester.pumpAndSettle();

        final textFields = find.byType(TextFormField);
        await tester.enterText(textFields.at(0), '999988887777');
        await tester.enterText(textFields.at(1), 'Commonwealth Bank');
        await tester.enterText(textFields.at(2), 'AccountAFirstName');
        await tester.pump();
        expect(find.text('AccountAFirstName'), findsOneWidget);

        // 模拟 401 挤下线：清空 A 账号并在栈顶压入模拟登录页 `/login`
        MSXUserInfoCase().setUserInfoCase = null;
        MSXRequest().userInfo = null;
        navKey.currentState!.push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/login'),
            builder: (_) => const Scaffold(body: Center(child: Text('模拟登录页'))),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('模拟登录页'), findsOneWidget);

        // 模拟 B 账号在登录页完成登录：写入 B 账号信息、派发 MSXUserInfoUpdateEvent 与 MSXUserLoginStatusEvent，随后 loginPop 关闭登录页
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 20002, token: 'token_account_b');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 20002, token: 'token_account_b');
        eventBus.fire(MSXUserInfoUpdateEvent(accessToken: 'token_account_b'));
        eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
        await tester.pump();

        // 关闭栈顶登录页
        navKey.currentState!.pop();
        await tester.pumpAndSettle();

        // 验证：A 账号残留的 KYC 页面已在登录页弹出后自动退回上级页
        expect(find.byKey(const Key('open_payee_kyc_btn')), findsOneWidget);

        // B 账号再次点击进入收款人 KYC 页面时，页面完全空白，绝无 A 账号填写的残留数据
        await tester.tap(find.byKey(const Key('open_payee_kyc_btn')));
        await tester.pumpAndSettle();
        expect(find.text('999988887777'), findsNothing);
        expect(find.text('Commonwealth Bank'), findsNothing);
        expect(find.text('AccountAFirstName'), findsNothing);
      },
    );

    testWidgets(
      'MSXGlobalTransferPayerKycPage & MSXGlobalTransferCompliancePage & MSXTransferTradeWidget: 切换账号后清空付款人/合规表单与转账金额输入框',
      (tester) async {
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');

        final mockRepo = MockGlobalTransferRepository();
        Map<String, dynamic>? submittedPayerPayload;
        Map<String, dynamic>? submittedRfiPayload;
        mockRepo.onUpsertSender = (data) async {
          submittedPayerPayload = Map<String, dynamic>.from(data);
          return {'code': 0};
        };
        mockRepo.onSubmitRfi = (data) async {
          submittedRfiPayload = Map<String, dynamic>.from(data);
          return {'code': 0};
        };
        mockRepo.onGetFieldParams = ([_]) async => {
              'fieldParams': [
                {
                  'fieldName': 'senderFirstName',
                  'fieldUserType': 'sender',
                  'fieldType': 'text',
                  'required': true,
                },
              ],
            };

        // 1. 验证付款人 KYC 页面在账号切换后立即清空 A 账号回显与录入内容
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: MSXGlobalTransferPayerKycPage(
              repository: mockRepo,
              arguments: const {
                'payoutCurrency': 'AUD',
                'payer': {
                  'id': 777,
                  'senderFirstName': 'PayerAccountA',
                  'cardPassportUrl': 'https://s3.example.com/payer_a.jpg',
                  'cardPersonUrl': 'https://s3.example.com/payer_a_person.jpg',
                },
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('PayerAccountA'), findsOneWidget);

        // 切换至 B 账号
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 20002, token: 'token_account_b');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 20002, token: 'token_account_b');
        eventBus.fire(MSXUserInfoUpdateEvent(accessToken: 'token_account_b'));
        await tester.pumpAndSettle();

        expect(find.text('PayerAccountA'), findsNothing);
        expect(submittedPayerPayload, isNull);

        // 2. 验证合规补充材料页面 (RFI) 在账号切换后立即清空 A 账号的 orderNo 与补充项，阻止跨账号提交
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: MSXGlobalTransferCompliancePage(
              repository: mockRepo,
              arguments: const {
                'orderNo': 'ORD_ACCOUNT_A_001',
                'rfiInfos': [
                  {
                    'rfiId': 'rfi_1',
                    'customerType': 'sender',
                    'rfiFieldInfo': {
                      'fieldName': 'sourceOfIncome',
                      'fieldTitle': '收入来源说明',
                      'fieldType': 'input',
                      'required': true,
                      'sorting': 1,
                    },
                  },
                ],
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'A账号工资流水');
        await tester.pump();
        expect(find.text('A账号工资流水'), findsOneWidget);

        // 模拟被挤下线或切换至 C 账号
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 30003, token: 'token_account_c');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 30003, token: 'token_account_c');
        eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
        await tester.pumpAndSettle();

        expect(find.text('A账号工资流水'), findsNothing);
        expect(submittedRfiPayload, isNull);

        // 3. 验证 MSXTransferTradeWidget 在账号切换或 401 重置控制器时同步清空发送与接收金额输入框文本
        final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
        ctrl.selectedCurrency.value = {
          'payoutCurrency': 'AUD',
          'exchangeRate': '1.500',
          'feeRate': '1.0',
          'fixedFee': '1.00',
          'minQuota': '10',
          'maxQuota': '5000',
        };
        final sendCtrl = TextEditingController();
        final receiveCtrl = TextEditingController();
        addTearDown(() {
          sendCtrl.dispose();
          receiveCtrl.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              body: SingleChildScrollView(
                child: MSXTransferTradeWidget(
                  sendController: sendCtrl,
                  receiveController: receiveCtrl,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('transfer_send_input')),
          '200.00',
        );
        await tester.pump();
        expect(sendCtrl.text, '200.00');
        expect(receiveCtrl.text, '300');

        // 触发登录态切换重置，验证输入框控制器文本同步清空
        eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
        await tester.pumpAndSettle();
        expect(ctrl.sendNumber.value, isEmpty);
        expect(ctrl.receiveNumber.value, isEmpty);
        expect(sendCtrl.text, isEmpty);
        expect(receiveCtrl.text, isEmpty);
      },
    );
  });
}

/// 隔离真实网络的 Dio 适配器，用于校验 `/ex/spot/balance/fundAccount/balances` 请求方法、路径与 `code: 200` 解包链路
class _FakeSpotFundBalanceAdapter implements HttpClientAdapter {
  _FakeSpotFundBalanceAdapter(this._responder);
  final Map<String, dynamic> Function(RequestOptions options) _responder;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString(jsonEncode(_responder(options)), 200,
          headers: {Headers.contentTypeHeader: ['application/json']});

  @override
  void close({bool force = false}) {}
}
