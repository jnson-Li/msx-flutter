import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/risk_rule/msx_console_risk_rule_view.dart';

import 'msx_console_fake_request.dart';

const _base = '/ex/invite';

void main() {
  group('数据看板接口', () {
    late FakeConsoleRequest request;
    late MSXConsoleDashboardRemoteDataSource source;

    setUp(() {
      request = FakeConsoleRequest();
      source = MSXConsoleDashboardRemoteDataSource(
        repository: fakeConsoleRepository(request),
        inviteLink: (code) =>
            'https://www.msx.com/zh-CN/accounts/register?ref=$code',
      );
      request.responses['$_base/partner/data-board/overview'] = {
        'commission': '12486.32',
        'selfCommissionAmountU': 986.54,
        'fee': '27747.38',
        'directSubUser': 548,
        'directSubTradeAmount': '1248632',
        'indirectSubTradeAmount': '482150',
        'directSubDirectUser': 486,
        'directSubPartnerUser': 62,
        'currFutureCommissionRate': '0.5',
        'currSpotCommissionRate': '0.5',
        'partnerFutureSelfCommissionRate': '0.115',
        'partnerFutureInviteeCommissionRate': '0.385',
        'partnerSpotSelfCommissionRate': 0.1,
        'partnerSpotInviteeCommissionRate': '0.4',
      };
      request.responses['$_base/partner/common/inviteCode'] = {
        'inviteCode': 'JW1SDU',
      };
      request.responses['$_base/partner/data-board/recent-register'] = {
        'hasNext': false,
        'items': [
          {
            'id': 1,
            'userId': 10023861,
            'role': 'DIRECTOR',
            'registerTime': '1761443520000',
            'isFutureTrade': 1,
            'isSpotTrade': 0,
          },
          {
            'id': 2,
            'userId': 10023794,
            'role': 'PARTNER',
            'registerTime': 1761387360000,
            'isFutureTrade': 0,
            'isSpotTrade': 1,
          },
        ],
      };
    });

    test('汇总：概览按 UTC 自然日查询，字段与 Web 一致，邀请链接用邀请码拼接', () async {
      final range = MSXConsoleDateRange.custom(
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 30),
      );
      final summary = await source.fetchSummary(range);

      expect(request.lastCall('$_base/partner/data-board/overview').query, {
        'startTime': DateTime.utc(2026, 10, 1).millisecondsSinceEpoch,
        'endTime': DateTime.utc(2026, 10, 31).millisecondsSinceEpoch - 1,
      });
      expect(
        request.lastCall('$_base/partner/data-board/recent-register').query,
        {'days': 30, 'limit': 3, 'direction': 'NEXT'},
      );
      // 我的与好友分别取各自字段，不再复用总返佣率 currFutureCommissionRate
      expect(summary.rebate.contractSelf, '0.115');
      expect(summary.rebate.contractFriend, '0.385');
      expect(summary.rebate.spotSelf, '0.1');
      expect(summary.rebate.spotFriend, '0.4');
      expect(summary.overview.commission, '12486.32');
      expect(summary.overview.selfCommission, '986.54');
      expect(summary.overview.directUsers, '548');
      expect(summary.overview.subPartners, '62');
      expect(summary.invite.code, 'JW1SDU');
      expect(summary.invite.link, endsWith('ref=JW1SDU'));
      expect(summary.registrations.length, 2);
      expect(
          summary.registrations[0].role, MSXDashboardInviteeRole.directClient);
      expect(summary.registrations[0].contractTraded, isTrue);
      expect(summary.registrations[0].spotTraded, isFalse);
      expect(summary.registrations[1].role, MSXDashboardInviteeRole.partner);
    });

    test('最近注册失败只清空这一块，概览失败整体失败', () async {
      request.failures['$_base/partner/data-board/recent-register'] =
          StateError('network');
      final summary =
          await source.fetchSummary(const MSXConsoleDateRange.all());
      expect(summary.registrations, isEmpty);
      expect(summary.overview.commission, '12486.32');
      expect(
        request.lastCall('$_base/partner/data-board/overview').query,
        isEmpty,
      );

      request.failures['$_base/partner/data-board/overview'] =
          StateError('network');
      expect(
        () => source.fetchSummary(const MSXConsoleDateRange.all()),
        throwsStateError,
      );
    });

    test('趋势图：按类型取对应字段，新增用户取第一、三条曲线，其余三条', () async {
      request.responses['$_base/partner/data-board/daily-data'] = (query) {
        final type = (query as Map)['types'];
        final key = const {
          0: 'newUserData',
          1: 'tradeData',
          2: 'tradeFeeData',
          3: 'commissionData',
        }[type]!;
        return {
          key: {
            'firstSum': '30',
            'secondSum': '20',
            'thirdSum': '10',
            'dateInfos': [
              {'date': '2026-10-25', 'firstValue': 1, 'secondValue': '2'},
              {'date': '10-26', 'firstValue': '3.5', 'thirdValue': 4},
            ],
          },
        };
      };
      final now = DateTime(2026, 10, 26, 9);

      final users = await source.fetchTrend(
        MSXDashboardTrendKind.newUsers,
        7,
        now: now,
      );
      expect(request.lastCall('$_base/partner/data-board/daily-data').query,
          {'days': 7, 'types': 0});
      // 与 Web 一致：新增用户取 first（注册人数）和 third（首次交易人数），不取 second
      expect(users.totals, ['30', '10']);
      expect(users.values, [
        ['1', '3.5'],
        ['0', '4'],
      ]);
      expect(users.dates, [DateTime(2026, 10, 25), DateTime(2026, 10, 26)]);

      final fee = await source.fetchTrend(
        MSXDashboardTrendKind.fee,
        30,
        now: now,
      );
      expect(request.lastCall('$_base/partner/data-board/daily-data').query,
          {'days': 30, 'types': 2});
      expect(fee.totals, ['30', '20', '10']);
      expect(fee.values[2], ['0', '4']);
    });

    test('CHANNEL 归为合伙人；缺 registerTime 丢弃；空邀请码链接为空', () async {
      request.responses['$_base/partner/common/inviteCode'] = {
        'inviteCode': '',
      };
      request.responses['$_base/partner/data-board/recent-register'] = {
        'hasNext': false,
        'items': [
          {
            'userId': 1001,
            'role': 'CHANNEL',
            'registerTime': '1761443520000',
            'isFutureTrade': 1,
            'isSpotTrade': 0,
          },
          {
            'userId': 1002,
            'role': 'DIRECTOR',
            'isFutureTrade': 0,
            'isSpotTrade': 0,
          },
        ],
      };

      final summary =
          await source.fetchSummary(const MSXConsoleDateRange.all());
      expect(summary.invite.code, '');
      expect(summary.invite.link, '');
      expect(summary.registrations, hasLength(1));
      expect(summary.registrations.single.uid, '1001');
      expect(
        summary.registrations.single.role,
        MSXDashboardInviteeRole.partner,
      );
    });

    test('趋势日期支持毫秒时间戳与跨年 MM-dd', () async {
      final localDay = DateTime(2025, 6, 15);
      final millis = localDay.millisecondsSinceEpoch.toString();
      request.responses['$_base/partner/data-board/daily-data'] = {
        'tradeFeeData': {
          'firstSum': '1',
          'secondSum': '0',
          'thirdSum': '0',
          'dateInfos': [
            {'date': millis, 'firstValue': '1'},
            {'date': '12-31', 'firstValue': '2'},
            {'date': '', 'firstValue': '3'},
          ],
        },
      };

      final trend = await source.fetchTrend(
        MSXDashboardTrendKind.fee,
        7,
        now: DateTime(2026, 1, 5, 9),
      );
      expect(trend.dates, [
        DateTime(2025, 6, 15),
        DateTime(2025, 12, 31),
        // 非法日期按点位回退到 today - (len-1-i)
        DateTime(2026, 1, 5),
      ]);
      expect(trend.values.first, ['1', '2', '3']);
    });
  });

  test('风控规则直接使用接口返回的 HTML', () async {
    final request = FakeConsoleRequest()
      ..responses['$_base/partner/user/risk-rule'] = '<p>rule</p>';
    final source = MSXConsoleRiskRuleRemoteDataSource(
      repository: fakeConsoleRepository(request),
    );
    expect(await source.fetchRules(), '<p>rule</p>');
  });

  group('佣金接口', () {
    late FakeConsoleRequest request;
    late MSXConsoleCommissionRemoteDataSource source;

    setUp(() {
      request = FakeConsoleRequest();
      source = MSXConsoleCommissionRemoteDataSource(
        repository: fakeConsoleRepository(request),
      );
    });

    test('概览：合约 bizType=2、现货 bizType=1，来源类型映射，渠道归入合伙人', () async {
      request.responses['$_base/partner/commission/overview'] = [
        {
          'sourceType': 'DIRECTOR',
          'teamCommissionU': '42.4',
          'predictCommissionU': 21.2,
          'tradeAmountU': '42400',
        },
        {'sourceType': 'SELF_COMMISSION'},
        {'sourceType': 'CHANNEL'},
      ];
      final rows = await source.fetchOverview(MSXCommissionMarket.contract);
      expect(request.lastCall('$_base/partner/commission/overview').query,
          {'bizType': 2, 'limit': 10, 'direction': 'NEXT'});
      expect(rows.map((r) => r.source), [
        MSXCommissionSource.directClient,
        MSXCommissionSource.selfRebate,
        MSXCommissionSource.partner,
      ]);
      expect(rows.first.teamTotal, '42.4');
      expect(rows.first.total, '21.2');
      expect(rows.first.volume, '42400');
      expect(rows[1].total, '0');

      await source.fetchOverview(MSXCommissionMarket.spot);
      expect(
        request
            .lastCall('$_base/partner/commission/overview')
            .query?['bizType'],
        1,
      );
    });

    test('明细：UID、时间和游标参数，自返佣与发放状态映射', () async {
      request.responses['$_base/partner/commission'] = {
        'hasNext': true,
        'items': [
          {
            'id': 88,
            'userId': '10000001',
            'time': 1761459600000,
            'type': 'SELF_COMMISSION',
            'commissionU': '12.80000001',
            'tradeAmountU': '25600',
            'feeU': '25.6',
            'status': 1,
          },
        ],
      };
      final range = MSXConsoleDateRange.custom(
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 2),
      );
      final page = await source.fetchRecords(
        MSXCommissionMarket.spot,
        MSXConsoleKeywordFilter(keyword: '10000001', range: range),
        const MSXConsolePageRequest(page: 2, pageSize: 20, cursor: '77'),
      );
      expect(request.lastCall('$_base/partner/commission').query, {
        'uid': '10000001',
        'startTime': DateTime(2026, 10, 1).millisecondsSinceEpoch,
        'endTime': DateTime(2026, 10, 3).millisecondsSinceEpoch - 1,
        'bizType': 1,
        'limit': 20,
        'direction': 'NEXT',
        'fromId': '77',
      });
      final record = page.items.single;
      expect(record.type, MSXRebateType.spotSelfRebate);
      expect(record.myCommission, '12.80000001');
      expect(record.status, MSXCommissionStatus.paid);
      expect(page.hasMore, isTrue);
      expect(page.nextCursor, '88');
    });

    test('发放记录：类型筛选转为 commissionType，秒级日期，币种大写', () async {
      request.responses['$_base/partner/commission/record'] = {
        'hasNext': false,
        'items': [
          {
            'id': 5,
            'userId': '20000001',
            'date': 1761436800,
            'bizType': 2,
            'cashBack': true,
            'coin': 'usdt',
            'realAmount': '3.25',
          },
        ],
      };
      final page = await source.fetchPayouts(
        const MSXPayoutFilter(type: MSXRebateType.contractSelfRebate),
        const MSXConsolePageRequest.first(20),
      );
      expect(request.lastCall('$_base/partner/commission/record').query, {
        'bizType': 1,
        'commissionType': 'FUTURES_SELF_COMMISSION',
        'limit': 20,
        'direction': 'NEXT',
      });
      final record = page.items.single;
      expect(record.type, MSXRebateType.contractSelfRebate);
      expect(record.time, DateTime.fromMillisecondsSinceEpoch(1761436800000));
      expect(record.coin, 'USDT');
      expect(record.amount, '3.25');
      expect(page.hasMore, isFalse);
    });

    test('导出佣金明细：与 Web 一致沿用列表条件下载 xlsx，原样返回文件内容', () async {
      const xlsx = [0x50, 0x4b, 0x03, 0x04];
      request.responses['$_base/partner/commission/export'] = xlsx;
      final range = MSXConsoleDateRange.custom(
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 1),
      );

      final bytes = await source.exportRecords(
        MSXCommissionMarket.contract,
        MSXConsoleKeywordFilter(keyword: '11', range: range),
      );

      expect(bytes, xlsx);
      final call = request.lastCall('$_base/partner/commission/export');
      expect(call.method, 'GET_BYTES');
      expect(call.query, {
        'uid': '11',
        'startTime': DateTime(2026, 10, 1).millisecondsSinceEpoch,
        'endTime': DateTime(2026, 10, 2).millisecondsSinceEpoch - 1,
        'bizType': 2,
        'limit': 10,
        'direction': 'NEXT',
      });
      expect(call.errorHandler, isNotNull);
    });
  });
}
