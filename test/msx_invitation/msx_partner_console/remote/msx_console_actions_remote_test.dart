import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_remote_data_source.dart';

import 'msx_console_fake_request.dart';

const _base = '/ex/invite';
const _first = MSXConsolePageRequest.first(20);

void main() {
  group('我的表现：新增列与操作接口', () {
    late FakeConsoleRequest request;
    late MSXConsolePerformanceRemoteDataSource source;

    setUp(() {
      request = FakeConsoleRequest();
      source = MSXConsolePerformanceRemoteDataSource(
        repository: fakeConsoleRepository(request),
      );
    });

    test('直属直客解析类型、来源、充提、首次交易、返佣比例、现货 / 合约拆分和备注', () async {
      request.responses['$_base/partner/performance/director'] = {
        'hasNext': false,
        'items': [
          {
            'id': 1,
            'userId': '11',
            'role': 'CHANNEL',
            'inviteCode': 'JW1SDU',
            'regTime': 1761459600000,
            'depositAmountU': '100.5',
            'withdrawAmountU': 20,
            'firstFuturesTradeTime': '1761459600000',
            'firstSpotTradeTime': null,
            'futuresCommissionRate': '0.45',
            'spotCommissionRate': 0.4,
            'invitedFuturesCommissionRate': '0.12',
            'invitedSpotCommissionRate': '0.1',
            'spotTradeAmount': '10.12345',
            'futuresTradeAmount': '20',
            'spotCommissionAmountU': '0.000000019',
            'futuresCommissionAmountU': '3',
            'remark': 'VIP',
          },
        ],
      };
      final row = (await source.fetchDirectClients(
        const MSXConsoleKeywordFilter(),
        _first,
      ))
          .items
          .single;
      expect(row.role, MSXDirectClientRole.channel);
      expect(row.canUpgrade, isFalse);
      expect(row.inviteCode, 'JW1SDU');
      expect(row.depositAmount, '100.5');
      expect(row.withdrawAmount, '20');
      expect(row.firstFuturesTradeAt,
          DateTime.fromMillisecondsSinceEpoch(1761459600000));
      expect(row.firstSpotTradeAt, isNull);
      expect(row.futuresRate, '0.45');
      expect(row.spotRate, '0.4');
      expect(row.invitedFuturesRate, '0.12');
      expect(row.breakdown.spotVolume, '10.12345');
      expect(row.breakdown.spotCommission, '0.000000019');
      expect(row.breakdown.futuresCommission, '3');
      expect(row.remark, 'VIP');
    });

    test('合伙人直客解析充值、手续费、首次交易时间和现货 / 合约拆分', () async {
      request.responses['$_base/partner/performance/partner/director'] = {
        'hasNext': false,
        'items': [
          {
            'id': 1,
            'userId': '30000001',
            'regTime': 1761459600000,
            'depositAmountU': '50',
            'feeU': '0.12345678',
            'firstSpotTradeTime': 1761459600000,
            'futuresTradeAmount': '800',
          },
        ],
      };
      final row = (await source.fetchPartnerClients(
        const MSXPartnerClientFilter(),
        _first,
      ))
          .items
          .single;
      expect(row.depositAmount, '50');
      expect(row.fee, '0.12345678');
      expect(row.firstSpotTradeAt,
          DateTime.fromMillisecondsSinceEpoch(1761459600000));
      expect(row.firstFuturesTradeAt, isNull);
      expect(row.breakdown.futuresVolume, '800');
    });

    test('查看余额：合约资产为 U 本位与币本位之和（Decimal 精确相加）', () async {
      request.responses['$_base/partner/performance/balance/total/11'] = {
        'totalUsdtAmount': '1250.36',
        'assets': {
          'SPOT': {'totalUsdtAmount': '500.16'},
          'FUTURES_U': {'totalUsdtAmount': '0.1'},
          'FUTURES_C': {'totalUsdtAmount': 0.2},
        },
      };
      final balance = await source.fetchUserBalance('11');
      expect(
          request.lastCall('$_base/partner/performance/balance/total/11').query,
          {'uid': '11'});
      expect(balance.total, '1250.36');
      expect(balance.spot, '500.16');
      expect(balance.futures, '0.3');
    });

    test('返佣上限：可分配上限缺失按 0，平台上限缺失默认 0.88', () async {
      request.responses['$_base/partner/common/commission-limit'] = {
        'spotMaxCommissionRate': '0.4',
      };
      request.responses['$_base/partner/user/commission-rate/limit'] = {};
      final limit = await source.fetchCommissionLimit();
      expect(limit.spot, '0.4');
      expect(limit.futures, '0');
      expect(limit.platformSpot, '0.88');
      expect(limit.platformFutures, '0.88');
    });

    test('升级为合伙人：比例由百分数精确换算，字段名与 Web 一致', () async {
      await source.upgradeToPartner(const MSXPartnerRateDraft(
        uid: '11',
        name: ' 新合伙人 ',
        spotPercent: '30',
        futuresPercent: '12.5',
        remark: ' 备注 ',
      ));
      final call = request.lastCall('$_base/partner/user/upgrade');
      expect(call.method, 'PUT');
      expect(call.data, {
        'uid': '11',
        'name': '新合伙人',
        'futureComissionRate': 0.125,
        'spotCommisionRate': 0.3,
        'remark': '备注',
      });
    });

    test('修改合伙人与修改备注的路径和参数', () async {
      await source.updatePartner(const MSXPartnerRateDraft(
        uid: '10000001',
        name: 'Partner',
        spotPercent: '20',
        futuresPercent: '30',
      ));
      final edit = request.lastCall('$_base/partner/partner/down-partner');
      expect(edit.method, 'PUT');
      expect(edit.data, {
        'uid': '10000001',
        'partnerName': 'Partner',
        'futureCommissionRate': 0.3,
        'spotCommissionRate': 0.2,
      });

      await source.updateRemark('11', '');
      final remark = request.lastCall('$_base/partner/user/remark');
      expect(remark.method, 'PUT');
      // 备注可以清空，空字符串也要提交
      expect(remark.query, {'uid': '11', 'remark': ''});
    });

    test('推广表现解析受邀人佣金、时间和短链备注', () async {
      final row = {
        'id': 1,
        'downPartnerCommissionAmountU': '1.5',
        'createdTime': 1761459600000,
        'updatedTime': 1761463200000,
        'remark': '活动',
      };
      request.responses['$_base/invite-code/stats'] = {
        'hasNext': false,
        'items': [row],
      };
      request.responses['$_base/short/website/stats'] = {
        'hasNext': false,
        'items': [row],
      };
      final code =
          (await source.fetchInviteCodePerformance(_first)).items.single;
      expect(code.inviteeCommission, '1.5');
      expect(code.time, DateTime.fromMillisecondsSinceEpoch(1761459600000));
      final link =
          (await source.fetchShortLinkPerformance(_first)).items.single;
      expect(link.time, DateTime.fromMillisecondsSinceEpoch(1761463200000));
      expect(link.remark, '活动');
    });
  });

  group('推广工具：设为默认、删除、编辑短链', () {
    late FakeConsoleRequest request;
    late MSXConsolePromotionRemoteDataSource source;

    setUp(() {
      request = FakeConsoleRequest();
      source = MSXConsolePromotionRemoteDataSource(
        repository: fakeConsoleRepository(request),
        inviteLink: (code) => 'https://a.b/ref=$code',
        shortLinkDomain: () => 'https://a.b/pro/',
      );
    });

    test('邀请码默认标记，设为默认和删除的路径', () async {
      request.responses['$_base/invite-code/list'] = {
        'items': [
          {'id': 1, 'inviteCode': 'A', 'isDefault': true},
          {'id': 2, 'inviteCode': 'B', 'isDefault': 0},
        ],
      };
      final codes = await source.fetchInviteCodes();
      expect(codes.map((c) => c.isDefault), [true, false]);

      await source.setDefaultInviteCode('2');
      expect(request.lastCall('$_base/invite-code/default/2').method, 'PUT');
      await source.deleteInviteCode('2');
      expect(request.lastCall('$_base/invite-code/2').method, 'DELETE');
    });

    test('编辑短链只改名称和备注，其余字段原样回传；删除走 DELETE', () async {
      final item = MSXShortLinkItem(
        id: '9',
        name: '旧名称',
        shortUrl: 'https://a.b/pro/MSX',
        targetUrl: 'https://a.b/act',
        inviteCode: 'A',
        createdAt: DateTime(2026),
      );
      await source.updateShortLink(item, name: ' 新名称 ', remark: ' 新备注 ');
      final call = request.lastCall('$_base/short/website/9');
      expect(call.method, 'PUT');
      expect(call.data, {
        'id': '9',
        'inviteCode': 'A',
        'shortUrlName': '新名称',
        'shortUrl': 'https://a.b/pro/MSX',
        'targetUrl': 'https://a.b/act',
        'remark': '新备注',
      });

      await source.deleteShortLink('9');
      expect(request.callsTo('$_base/short/website/9').last.method, 'DELETE');
    });
  });

  group('数据查询：新增列', () {
    late FakeConsoleRequest request;
    late MSXConsoleQueryRemoteDataSource source;

    setUp(() {
      request = FakeConsoleRequest();
      source = MSXConsoleQueryRemoteDataSource(
        repository: fakeConsoleRepository(request),
      );
    });

    test('持仓：可平量 = 持仓量 - 平仓委托量（张），全仓 / 逐仓与各项价格', () async {
      request.responses['$_base/partner/future-position/11'] = {
        'page': 1,
        'ps': 20,
        'total': 1,
        'items': [
          {
            'positionType': 1,
            'positionSize': '1000.5',
            'closeOrderSize': '200.25',
            'value': '67480.1',
            'isolatedMargin': '3374.005',
            'tradeTotalAmount': '1200',
            'liquidationPrice': '64100.2',
            'bankruptcyPrice': '63900.8',
            'realizedProfit': '-2.1',
            'profitAndLoss': '34.3',
            'updatedTime': 1761459600000,
          },
          {'positionType': 2},
        ],
      };
      final rows = (await source.fetchPositions('11', _first)).items;
      final row = rows.first;
      expect(row.isCross, isTrue);
      expect(row.closable, '800.25');
      expect(row.value, '67480.1');
      expect(row.margin, '3374.005');
      expect(row.totalPosition, '1200');
      expect(row.liquidationPrice, '64100.2');
      expect(row.bankruptcyPrice, '63900.8');
      expect(row.realizedPnl, '-2.1');
      expect(row.pnl, '34.3');
      expect(row.updatedAt, DateTime.fromMillisecondsSinceEpoch(1761459600000));
      expect(rows.last.isCross, isFalse);
    });

    test('充提：用户类型、7 种操作类型和「类型」列与 Web 一致', () async {
      request.responses['$_base/partner/user/cash'] = {
        'page': {
          'hasNext': false,
          'items': [
            for (var op = 0; op < 7; op++)
              {'id': op, 'opType': op, 'roleDesc': '直客', 'num': '1'},
          ],
        },
      };
      final rows =
          (await source.fetchTransfers(const MSXTransferFilter(), _first))
              .items;
      expect(rows.map((r) => r.opType), [0, 1, 2, 3, 4, 5, 6]);
      expect(rows.first.userType, '直客');
    });

    test('资产理财账户、用户类型描述；订单手续费、返佣和风控标记', () async {
      request.responses['$_base/partner/asset/page'] = {
        'hasNext': false,
        'items': [
          {
            'id': 1,
            'wealthManagementAccountU': '10.5',
            'roleLevelDesc': '一级合伙人',
          },
        ],
      };
      final asset = (await source.fetchAssets(const MSXAssetFilter(), _first))
          .items
          .single;
      expect(asset.wealth, '10.5');
      expect(asset.userTypeLabel, '一级合伙人');

      request.responses['$_base/partner/user/trade/future'] = {
        'hasNext': false,
        'items': [
          {
            'id': 1,
            'feeCoin': 'usdt',
            'fee': '0.00012345',
            'commissionAmountU': '0.5',
            'isRisk': true,
          },
        ],
      };
      final order = (await source.fetchOrders(
        MSXOrderMarket.contract,
        const MSXOrderFilter(keyword: '11'),
        _first,
      ))
          .items
          .single;
      expect(order.feeCoin, 'USDT');
      expect(order.fee, '0.00012345');
      expect(order.rebate, '0.5');
      expect(order.isRisk, isTrue);
    });
  });
}
