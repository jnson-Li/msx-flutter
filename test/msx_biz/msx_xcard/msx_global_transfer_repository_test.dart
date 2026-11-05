import 'dart:convert';
import 'package:dio/dio.dart' show Dio;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'support/msx_global_transfer_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.put(
      MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
    );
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

    test(
        '通过 MSXRequest GET 请求 /ex/spot/balance/fundAccount/balances 解包提取 walletBalance',
        () async {
      final recordedRequests = <String>[];
      final dio = Dio()
        ..httpClientAdapter = FakeSpotFundBalanceAdapter((options) {
          recordedRequests.add('${options.method} ${options.uri.path}');
          return {
            'biz': 'spot',
            'code': 200,
            'msg': 'SUCCESS',
            'msgInfo': [],
            'data': {
              'totalUsdtAmount': '839.8600',
              'totalBtcAmount': '0.01051401',
              'assets': [
                {
                  'currency': 'usdt',
                  'currencyId': 3,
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
}
