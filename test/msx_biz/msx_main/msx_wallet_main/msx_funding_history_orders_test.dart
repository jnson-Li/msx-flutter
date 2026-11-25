import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 仓储契约测试用内存适配器：拦截请求路径与查询参数，按预期返回模拟网关响应。
class _FakeWalletHttpAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  Map<String, dynamic> responsePayload = const <String, dynamic>{
    'code': 0,
    'data': <String, dynamic>{},
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return ResponseBody.fromString(
      jsonEncode(responsePayload),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('MSXFundingHistoryTab 业务场景映射与去重', () {
    test('10 个业务 Tab 顺序及 fund/records bizScene 映射符合接口契约', () {
      expect(MSXFundingHistoryTab.values, const [
        MSXFundingHistoryTab.overview,
        MSXFundingHistoryTab.deposit,
        MSXFundingHistoryTab.withdraw,
        MSXFundingHistoryTab.transfer,
        MSXFundingHistoryTab.xcard,
        MSXFundingHistoryTab.preIpo,
        MSXFundingHistoryTab.activityReward,
        MSXFundingHistoryTab.rebate,
        MSXFundingHistoryTab.airdrop,
        MSXFundingHistoryTab.corporateAction,
      ]);

      expect(MSXFundingHistoryTab.overview.usesFundRecordsEndpoint, isTrue);
      expect(MSXFundingHistoryTab.overview.fundRecordsBizScene, isNull);
      expect(MSXFundingHistoryTab.xcard.fundRecordsBizScene, 'XCARD');
      expect(MSXFundingHistoryTab.preIpo.fundRecordsBizScene, 'IPO');
      expect(
          MSXFundingHistoryTab.activityReward.fundRecordsBizScene, 'WELFARE');
      expect(MSXFundingHistoryTab.rebate.fundRecordsBizScene, 'REBATE');

      expect(MSXFundingHistoryTab.deposit.usesFundRecordsEndpoint, isFalse);
      expect(MSXFundingHistoryTab.withdraw.usesFundRecordsEndpoint, isFalse);
      expect(MSXFundingHistoryTab.transfer.usesFundRecordsEndpoint, isFalse);
      expect(MSXFundingHistoryTab.airdrop.usesFundRecordsEndpoint, isFalse);

      expect(MSXFundingHistoryTab.visibleTabs, const [
        MSXFundingHistoryTab.overview,
        MSXFundingHistoryTab.deposit,
        MSXFundingHistoryTab.withdraw,
        MSXFundingHistoryTab.transfer,
        MSXFundingHistoryTab.xcard,
        MSXFundingHistoryTab.preIpo,
        MSXFundingHistoryTab.activityReward,
        MSXFundingHistoryTab.rebate,
        // 公司行动必须在可见列表里，否则顶部 Tab 和内容页都不会出现
        MSXFundingHistoryTab.corporateAction,
      ]);
      expect(
        MSXFundingHistoryTab.airdrop.visibleOrDefault,
        MSXFundingHistoryTab.overview,
      );
      expect(
        MSXFundingHistoryTab.corporateAction.visibleOrDefault,
        MSXFundingHistoryTab.corporateAction,
      );
      expect(
          MSXFundingHistoryTab.corporateAction.usesFundRecordsEndpoint, isFalse);
      expect(MSXFundingHistoryTab.corporateAction.fundRecordsBizScene, isNull);
    });

    test('fromQuery 校验查询参数缺失、大小写、别名、已隐藏 Tab 与非法值并安全回退 overview', () {
      for (final tab in MSXFundingHistoryTab.visibleTabs) {
        expect(MSXFundingHistoryTab.fromQuery(tab.queryName), tab);
        expect(
            MSXFundingHistoryTab.fromQuery(' ${tab.queryName.toUpperCase()} '),
            tab);
      }
      expect(MSXFundingHistoryTab.fromQuery('airdrop'),
          MSXFundingHistoryTab.overview);
      // 公司行动在可见列表里，查询参数两种写法都能定位到它
      expect(MSXFundingHistoryTab.fromQuery('corporateAction'),
          MSXFundingHistoryTab.corporateAction);
      expect(MSXFundingHistoryTab.fromQuery('corporate_action'),
          MSXFundingHistoryTab.corporateAction);
      expect(MSXFundingHistoryTab.fromQuery('pre_ipo'),
          MSXFundingHistoryTab.preIpo);
      expect(
          MSXFundingHistoryTab.fromQuery('IPO'), MSXFundingHistoryTab.preIpo);
      expect(MSXFundingHistoryTab.fromQuery('activity_reward'),
          MSXFundingHistoryTab.activityReward);
      expect(
          MSXFundingHistoryTab.fromQuery(null), MSXFundingHistoryTab.overview);
      expect(MSXFundingHistoryTab.fromQuery(''), MSXFundingHistoryTab.overview);
      expect(
          MSXFundingHistoryTab.fromQuery('  '), MSXFundingHistoryTab.overview);
      expect(MSXFundingHistoryTab.fromQuery('invalid_tab'),
          MSXFundingHistoryTab.overview);
    });

    test('excludeLoadedFundingItems 过滤已存在或同页重复 id，保留空 id 项', () {
      const loaded = [
        MSXFundingHistoryDepositItem(
          MSXFundingDepositRecord(
            id: 'dep-1',
            type: 0,
            currency: 'USDT',
            amount: '10.00',
            status: 3,
            createdTimes: 1000,
          ),
        ),
      ];
      const incoming = [
        MSXFundingHistoryDepositItem(
          MSXFundingDepositRecord(
            id: 'dep-1',
            type: 0,
            currency: 'USDT',
            amount: '10.00',
            status: 3,
            createdTimes: 1000,
          ),
        ),
        MSXFundingHistoryDepositItem(
          MSXFundingDepositRecord(
            id: 'dep-2',
            type: 1,
            currency: 'USDT',
            amount: '20.00',
            status: 3,
            createdTimes: 2000,
          ),
        ),
        MSXFundingHistoryDepositItem(
          MSXFundingDepositRecord(
            id: 'dep-2',
            type: 1,
            currency: 'USDT',
            amount: '20.00',
            status: 3,
            createdTimes: 2000,
          ),
        ),
        MSXFundingHistoryDepositItem(
          MSXFundingDepositRecord(
            id: null,
            type: 0,
            currency: 'USDC',
            amount: '5.00',
            status: 2,
            createdTimes: 3000,
          ),
        ),
      ];

      final deduped = excludeLoadedFundingItems(loaded, incoming);
      expect(deduped.map((e) => e.itemId).toList(), ['dep-2', null]);
      expect(deduped.first.record.isInternalTransfer, isTrue);
    });
  });

  group('充提与划转分页解析及精确金额字符串保留', () {
    test('充提分页按 totalCount 判定 hasNext，保留十进制原始字符串且不混淆 pageCount', () {
      final depositPage = MSXFundingDepositPage.tryParse(
        {
          'totalCount': 25,
          'pageCount': 20,
          'items': [
            {
              'id': '1001',
              'type': 0,
              'currency': 'USDT',
              'amount': '0.00000001',
              'status': 3,
              'createdTimes': 1700000000000,
            },
          ],
        },
        page: 1,
        pageSize: 20,
      );
      expect(depositPage, isNotNull);
      expect(depositPage!.hasNext, isTrue);
      expect(depositPage.items.single.amount, '0.00000001');

      final withdrawLastPage = MSXFundingWithdrawPage.tryParse(
        {
          'totalCount': 25,
          'pageCount': 5,
          'items': [
            {
              'id': '2001',
              'type': 1,
              'currency': 'BTC',
              'amount': '12.34567890',
              'status': 6,
              'createdTimes': 1700000001000,
            },
          ],
        },
        page: 2,
        pageSize: 20,
      );
      expect(withdrawLastPage, isNotNull);
      expect(withdrawLastPage!.hasNext, isFalse);
      expect(withdrawLastPage.items.single.isInternalTransfer, isTrue);
      expect(withdrawLastPage.items.single.amount, '12.34567890');
      expect(MSXFundingDepositPage.tryParse('invalid'), isNull);
      expect(MSXFundingWithdrawPage.tryParse(null), isNull);
    });

    test('划转记录按资金账户视角计算正负号，异常方向兜底为减号，空 items 停止翻页', () {
      final page = MSXFundingTransferPage.tryParse({
        'hasNext': true,
        'items': [
          {
            'id': 'tr-1',
            'currency': 'USDT',
            'amount': '500.25',
            'bizType': 'SPOT',
            'toBizType': 'FUND',
            'state': 1,
            'createdTime': 1700000002000,
          },
          {
            'id': 'tr-2',
            'currency': 'USDT',
            'amount': '100.00',
            'bizType': 'FUND',
            'toBizType': 'FUTURES_U',
            'state': 1,
            'createdTime': 1700000003000,
          },
          {
            'id': 'tr-3',
            'currency': 'USDT',
            'amount': '50.00',
            'bizType': 'SPOT',
            'toBizType': 'FUTURES_U',
            'state': 0,
            'createdTime': 1700000004000,
          },
        ],
      });
      expect(page, isNotNull);
      expect(page!.hasNext, isTrue);
      expect(page.items[0].amountSign, MSXFundingAmountSign.plus);
      expect(page.items[1].amountSign, MSXFundingAmountSign.minus);
      expect(page.items[2].amountSign, MSXFundingAmountSign.minus);

      final emptyCursorPage = MSXFundingTransferPage.tryParse({
        'hasNext': true,
        'items': const <Object>[],
      });
      expect(emptyCursorPage!.hasNext, isFalse);
    });
  });

  group('MSXWalletRepository 充提与划转网关请求契约', () {
    test('充提默认携带 bizType=15、划转默认携带 baseBizType=FUND 发起 GET 请求', () async {
      final adapter = _FakeWalletHttpAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(dio.close);
      final repository = MSXWalletRepository(
        balanceRequest: MSXRequest.forTesting(dio, host: 'qa.msxzcun.click'),
      );

      adapter.responsePayload = {
        'code': 0,
        'data': {
          'totalCount': 1,
          'items': [
            {
              'id': 'd-1',
              'type': 0,
              'currency': 'USDT',
              'amount': '88.00',
              'status': 3,
              'createdTimes': 1700000000000,
            },
          ],
        },
      };
      final depositRes = await repository.getFundingDepositOrders(
        const MSXFundingWalletOrderQuery(
          page: 1,
          size: 20,
          startTime: 100,
          endTime: 200,
        ),
      );
      expect(adapter.lastOptions?.uri.path, '/ex/spot/wallet/deposit/history');
      expect(adapter.lastOptions?.uri.queryParameters, {
        'page': '1',
        'size': '20',
        'bizType': '15',
        'startTime': '100',
        'endTime': '200',
      });
      expect(depositRes?.items.single.id, 'd-1');

      await repository.getFundingWithdrawOrders(
        const MSXFundingWalletOrderQuery(page: 2, size: 20),
      );
      expect(adapter.lastOptions?.uri.path, '/ex/spot/wallet/withdraw/history');
      expect(adapter.lastOptions?.uri.queryParameters, {
        'page': '2',
        'size': '20',
        'bizType': '15',
      });

      adapter.responsePayload = {
        'code': 0,
        'data': {
          'hasNext': false,
          'items': [
            {
              'id': 't-9',
              'currency': 'USDT',
              'amount': '12.50',
              'bizType': 'FUND',
              'toBizType': 'SPOT',
              'state': 1,
              'createdTime': 1700000005000,
            },
          ],
        },
      };
      // startTime 单独出现时不传时间参数，必须成对传入才附带。
      final transferRes = await repository.getFundingTransferRecords(
        const MSXFundingTransferQuery(
          fromId: 'cursor-8',
          startTime: 100,
        ),
      );
      expect(
        adapter.lastOptions?.uri.path,
        '/ex/spot/balance/fund/transfer-record',
      );
      expect(adapter.lastOptions?.uri.queryParameters, {
        'direction': 'NEXT',
        'limit': '20',
        'baseBizType': 'FUND',
        'fromId': 'cursor-8',
      });
      expect(transferRes?.items.single.id, 't-9');
    });
  });
}
