import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_export_task.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_remote_data_source.dart';

import 'msx_console_fake_request.dart';

const _base = '/ex/invite';
const _first = MSXConsolePageRequest.first(20);

final _split30 = MSXInviteCodeSplit(
  contract: MSXRebateShare('0.45', 30),
  spot: MSXRebateShare('0.45', 30),
);

MSXJCBizError _bizError(String msg) => MSXJCBizError.jc3(
      requestOptions: RequestOptions(path: '/'),
      code: '500',
      ma: const [],
      reason: msg,
    );

void main() {
  tearDown(Get.reset);

  group('推广工具接口', () {
    late FakeConsoleRequest request;
    late MSXConsolePromotionRemoteDataSource source;

    setUp(() {
      request = FakeConsoleRequest();
      source = MSXConsolePromotionRemoteDataSource(
        repository: fakeConsoleRepository(request),
        inviteLink: (code) =>
            'https://www.msx.com/zh-CN/accounts/register?ref=$code',
        shortLinkDomain: () => 'https://www.msx.com/pro/',
      );
      request.responses['$_base/invite-code/list'] = {
        'items': [
          {
            'id': 9,
            'inviteCode': 'JW1SDU',
            'selfCommissionRate': 0.3,
            'inviteeCommissionRate': '0.7',
            'remark': '渠道 A',
          },
        ],
      };
    });

    test('邀请码列表：比例保留原始小数，链接以邀请码结尾', () async {
      final codes = await source.fetchInviteCodes();
      expect(
          request.lastCall('$_base/invite-code/list').query, {'pageSize': 20});
      final item = codes.single;
      expect(item.id, '9');
      expect(item.myRate, '0.3');
      expect(item.friendRate, '0.7');
      expect(item.link, endsWith('ref=JW1SDU'));
      expect(item.remark, '渠道 A');
    });

    test('邀请码列表：合约、现货拆分比例分别解析，保留原始小数', () async {
      request.responses['$_base/invite-code/list'] = {
        'items': [
          {
            'id': 1,
            'inviteCode': 'SPLIT',
            'selfCommissionRate': '0.5',
            'inviteeCommissionRate': '0.5',
            'partnerFutureSelfCommissionRate': '0.58',
            'partnerSpotSelfCommissionRate': 0.3,
            'partnerFutureInviteeCommissionRate': '0.1',
            'partnerSpotInviteeCommissionRate': '0.25',
          },
        ],
      };
      final item = (await source.fetchInviteCodes()).single;
      expect(item.myFutureRate, '0.58');
      expect(item.mySpotRate, '0.3');
      expect(item.friendFutureRate, '0.1');
      expect(item.friendSpotRate, '0.25');
      // 总比例不被拆分字段覆盖
      expect(item.myRate, '0.5');
      expect(item.friendRate, '0.5');
    });

    test('邀请码列表：拆分比例为 null、空串、非法或缺失时回退到总比例，真实 0 不回退', () async {
      request.responses['$_base/invite-code/list'] = {
        'items': [
          {
            'id': 1,
            'inviteCode': 'FALLBK',
            'selfCommissionRate': '0.4',
            'inviteeCommissionRate': '0.6',
            'partnerFutureSelfCommissionRate': null,
            'partnerSpotSelfCommissionRate': '',
            'partnerFutureInviteeCommissionRate': 'abc',
          },
          {
            'id': 2,
            'inviteCode': 'ZERO',
            'selfCommissionRate': '0.4',
            'inviteeCommissionRate': '0.6',
            'partnerFutureSelfCommissionRate': 0,
            'partnerSpotSelfCommissionRate': '0',
            'partnerFutureInviteeCommissionRate': '0.0',
            'partnerSpotInviteeCommissionRate': 0,
          },
        ],
      };
      final codes = await source.fetchInviteCodes();
      final fallback = codes.first;
      expect(fallback.myFutureRate, '0.4');
      expect(fallback.mySpotRate, '0.4');
      expect(fallback.friendFutureRate, '0.6');
      expect(fallback.friendSpotRate, '0.6');

      final zero = codes.last;
      expect(zero.myFutureRate, '0');
      expect(zero.mySpotRate, '0');
      expect(zero.friendFutureRate, '0.0');
      expect(zero.friendSpotRate, '0');
    });

    test('返佣上限取 commission-limit：合约、现货各自独立，缺失按 0', () async {
      request.responses['$_base/partner/common/commission-limit'] = {
        'futureMaxCommissionRate': '0.45',
        'spotMaxCommissionRate': 0.4,
      };
      final allowance = await source.fetchRebateAllowance();
      expect(allowance.contract, '0.45');
      expect(allowance.spot, '0.4');

      request.responses['$_base/partner/common/commission-limit'] = {
        'spotMaxCommissionRate': '0.3',
      };
      final partial = await source.fetchRebateAllowance();
      expect(partial.contract, '0');
      expect(partial.spot, '0.3');
    });

    test('创建邀请码：邀请码大写，按 Web 的四字段提交合约和现货比例，之后重新拉取列表', () async {
      final controller = MSXConsoleInviteCodeController(dataSource: source);
      final result = await controller.createInviteCode(
        code: ' msx2026 ',
        remark: ' 活动 ',
        split: MSXInviteCodeSplit(
          contract: MSXRebateShare('0.45', 18),
          spot: MSXRebateShare('0.3', 0),
        ),
      );
      expect(result, MSXConsoleSubmitResult.success);
      final call = request.lastCall('$_base/invite-code/custom');
      expect(call.method, 'POST');
      expect(call.data, {
        'inviteCode': 'MSX2026',
        'remark': '活动',
        'partnerFutureCommissionRate': '0.45',
        'partnerFutureSelfCommissionRate': '0.081',
        'partnerSpotCommissionRate': '0.3',
        'partnerSpotSelfCommissionRate': '0',
      });
      expect(request.callsTo('$_base/invite-code/list').length, 1);
      expect(controller.codes.single.code, 'JW1SDU');
    });

    test('邀请码重复（COSMOS_1031）返回重复结果，其他错误为失败', () async {
      final controller = MSXConsoleInviteCodeController(dataSource: source);
      request.failures['$_base/invite-code/custom'] = _bizError('COSMOS_1031');
      expect(
        await controller.createInviteCode(
          code: 'MSX2026',
          remark: '',
          split: _split30,
        ),
        MSXConsoleSubmitResult.duplicated,
      );

      request.failures['$_base/invite-code/custom'] = _bizError('COSMOS_9999');
      expect(
        await controller.createInviteCode(
          code: 'MSX2026',
          remark: '',
          split: _split30,
        ),
        MSXConsoleSubmitResult.failed,
      );
    });

    test('修改备注走 PUT，路径带邀请码 id', () async {
      await source.updateRemark('9', ' 渠道 B ');
      final call = request.lastCall('$_base/invite-code/remark/9');
      expect(call.method, 'PUT');
      expect(call.data, {'remark': '渠道 B'});
    });

    test('短链接：按游标连续拉取全部页，创建时后缀大写拼在前缀后', () async {
      request.responses['$_base/short/website'] = (query) {
        final fromId = (query as Map)['fromId'];
        return fromId == null
            ? {
                'hasNext': true,
                'items': [
                  {
                    'id': 2,
                    'shortUrlName': '活动 A',
                    'shortUrl': 'https://www.msx.com/pro/AAAA',
                    'targetUrl': 'https://www.msx.com/a',
                    'inviteCode': 'JW1SDU',
                    'createdTime': 1761459600000,
                  },
                ],
              }
            : {
                'hasNext': false,
                'items': [
                  {'id': 1, 'shortUrlName': '活动 B'},
                ],
              };
      };
      final links = await source.fetchShortLinks();
      expect(links.map((l) => l.name), ['活动 A', '活动 B']);
      final calls = request.callsTo('$_base/short/website');
      expect(calls.first.query, {'limit': 20, 'direction': 'NEXT'});
      expect(calls.last.query?['fromId'], '2');
      expect(
          await source.fetchShortLinkDomains(), ['https://www.msx.com/pro/']);

      await source.createShortLink(const MSXShortLinkDraft(
        inviteCode: 'JW1SDU',
        name: ' 活动 C ',
        domain: 'https://www.msx.com/pro/',
        suffix: 'msx2026',
        targetUrl: 'https://www.msx.com/act',
      ));
      final created = request.calls.lastWhere(
          (c) => c.method == 'POST' && c.path == '$_base/short/website');
      expect(created.data, {
        'inviteCode': 'JW1SDU',
        'shortUrlName': '活动 C',
        'shortUrl': 'https://www.msx.com/pro/MSX2026',
        'targetUrl': 'https://www.msx.com/act',
        'remark': '',
      });
    });
  });

  group('我的表现接口', () {
    late FakeConsoleRequest request;
    late MSXConsolePerformanceRemoteDataSource source;

    setUp(() {
      request = FakeConsoleRequest();
      source = MSXConsolePerformanceRemoteDataSource(
        repository: fakeConsoleRepository(request),
      );
    });

    test('直属直客：UID、时间、游标参数与字段映射', () async {
      request.responses['$_base/partner/performance/director'] = {
        'hasNext': false,
        'items': [
          {
            'id': 3,
            'userId': 329648558131,
            'commissionAmountU': '2.4',
            'invitedCommissionAmountU': '1.2',
            'tradeAmountU': '1500',
            'feeU': '1.5',
            'regTime': '1761459600000',
          },
        ],
      };
      final range = MSXConsoleDateRange.custom(
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 1),
      );
      final page = await source.fetchDirectClients(
        MSXConsoleKeywordFilter(keyword: '329648558131', range: range),
        const MSXConsolePageRequest(page: 2, pageSize: 20, cursor: '9'),
      );
      expect(request.lastCall('$_base/partner/performance/director').query, {
        'uid': '329648558131',
        'startTime': DateTime(2026, 10, 1).millisecondsSinceEpoch,
        'endTime': DateTime(2026, 10, 2).millisecondsSinceEpoch - 1,
        'limit': 20,
        'direction': 'NEXT',
        'fromId': '9',
      });
      final row = page.items.single;
      expect(row.uid, '329648558131');
      expect(row.inviteeSelfRebate, '1.2');
      expect(
          row.registeredAt, DateTime.fromMillisecondsSinceEpoch(1761459600000));
    });

    test('合伙人：数字关键词按 UID、其余按名称查询，字段与 Web 表头一致', () async {
      request.responses['$_base/partner/performance/partner'] = {
        'hasNext': false,
        'items': [
          {
            'id': 1,
            'userId': '10000001',
            'partnerName': '示例合伙人',
            'level': 2,
            'commissionAmountU': '3.5',
            'teamSpotTradeAmountU': '0.1',
            'teamFuturesTradeAmount': 0.2,
            'directorNum': 8,
            'regTime': 1761459600000,
            'fatherPartnerNickName': 'Top',
            'countryName': 'Singapore',
            'kycLevel': 2,
            'invitedFuturesCommissionRate': '0.3',
            'invitedSpotCommissionRate': 0.2,
            'depositNum': 3,
            'depositAmountU': '100.5',
            'withdrawAmountU': '20',
            'spotTradeAmount': '10',
            'futuresTradeAmount': '30',
            'partnerNum': 4,
            'partnerDirectorNum': 9,
            'remark': 'VIP',
          },
        ],
      };
      final page = await source.fetchPartners(
        const MSXPartnerFilter(keyword: '10000001', level: 2),
        _first,
      );
      expect(request.lastCall('$_base/partner/performance/partner').query, {
        'uid': '10000001',
        'level': 2,
        'limit': 20,
        'direction': 'NEXT',
      });
      final row = page.items.single;
      // 与 Web 一致拆为团队现货 / 合约交易量两列
      expect(row.teamSpotVolume, '0.1');
      expect(row.teamFuturesVolume, '0.2');
      expect(row.level, 2);
      expect(row.clientCount, '8');
      expect(row.fatherName, 'Top');
      expect(row.country, 'Singapore');
      expect(row.kycLevel, 2);
      expect(row.invitedFuturesRate, '0.3');
      expect(row.invitedSpotRate, '0.2');
      expect(row.depositCount, '3');
      expect(row.depositAmount, '100.5');
      expect(row.withdrawAmount, '20');
      expect(row.directSpotVolume, '10');
      expect(row.directFuturesVolume, '30');
      expect(row.subPartnerCount, '4');
      expect(row.subPartnerClientCount, '9');
      expect(row.remark, 'VIP');
      expect(row.canEdit, isFalse);

      await source.fetchPartners(
        const MSXPartnerFilter(keyword: 'Alice'),
        _first,
      );
      expect(
        request.lastCall('$_base/partner/performance/partner').query,
        {'partnerName': 'Alice', 'limit': 20, 'direction': 'NEXT'},
      );
    });

    test('合伙人直客按所属合伙人 UID 查询，下拉选项取合伙人列表', () async {
      request.responses['$_base/partner/performance/partner/director'] = {
        'hasNext': false,
        'items': [
          {
            'id': 1,
            'userId': '30000001',
            'commissionAmountU': '0.6',
            'fatherPartnerNickName': 'Partner',
            'fatherId': '10000001',
            'tradeAmountU': '800',
            'regTime': 1761459600000,
          },
        ],
      };
      request.responses['$_base/partner/performance/partner/list'] = [
        {'userId': 10000001, 'partnerNickName': 'Partner'},
      ];
      final page = await source.fetchPartnerClients(
        const MSXPartnerClientFilter(partnerUid: '10000001'),
        _first,
      );
      expect(
        request.lastCall('$_base/partner/performance/partner/director').query,
        {'uid': '10000001', 'limit': 20, 'direction': 'NEXT'},
      );
      expect(page.items.single.partnerUid, '10000001');
      final options = await source.fetchPartnerOptions();
      expect(options.single.uid, '10000001');
      expect(options.single.name, 'Partner');
    });

    test('邀请码 / 短链接表现字段映射，交易人数取入金人数', () async {
      final row = {
        'id': 1,
        'inviteCode': 'JW1SDU',
        'shortUrlName': '活动',
        'shortUrl': 'https://www.msx.com/pro/MSX',
        'totalCommissionAmountU': '10.5',
        'userCommissionAmountU': '6.3',
        'regUserNum': 12,
        'depositUserNum': 5,
        'clickCount': 99,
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
      expect(code.title, 'JW1SDU');
      expect(code.estimatedCommission, '10.5');
      expect(code.myCommission, '6.3');
      expect(code.registerCount, '12');
      expect(code.traderCount, '5');
      expect(code.clickCount, '99');

      final link =
          (await source.fetchShortLinkPerformance(_first)).items.single;
      expect(link.title, '活动');
      expect(link.subtitle, 'https://www.msx.com/pro/MSX');
    });

    test('数据导出：三类各用 Web 对应路径创建任务，按当地日期提交起止时间', () async {
      final range = MSXConsoleDateRange.custom(
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 7),
      );
      final start = DateTime(2026, 10, 1).millisecondsSinceEpoch;
      final end = DateTime(2026, 10, 8).millisecondsSinceEpoch - 1;
      const paths = {
        MSXConsoleExportBiz.director:
            '$_base/partner/performance/director/excel/export',
        MSXConsoleExportBiz.partner:
            '$_base/partner/performance/partner/excel/export',
        MSXConsoleExportBiz.partnerClient:
            '$_base/partner/performance/directorofpartner/excel/export',
      };
      for (final entry in paths.entries) {
        request.responses[entry.value] = null;
        final result = await source.createExportTask(entry.key, range);
        expect(result, MSXConsoleExportCreateResult.created);
        final call = request.lastCall(entry.value);
        expect(call.method, 'POST');
        expect(call.data, {
          'bizType': entry.key.apiName,
          'startTime': start,
          'endTime': end,
        });
        // 与 Web 一致只有直客导出在查询参数里额外带 bizType
        expect(
          call.query,
          entry.key == MSXConsoleExportBiz.director
              ? {'bizType': 'DIRECTOR'}
              : null,
        );
      }
    });

    test('数据导出：接口返回 COSMOS_1045 表示当日次数用尽', () async {
      request.responses['$_base/partner/performance/partner/excel/export'] =
          'COSMOS_1045';
      final result = await source.createExportTask(
        MSXConsoleExportBiz.partner,
        MSXConsoleDateRange.custom(
            DateTime(2026, 10, 1), DateTime(2026, 10, 1)),
      );
      expect(result, MSXConsoleExportCreateResult.limitReached);
    });

    test('数据导出：任务列表解析时间范围、状态和下载链接，异常 queryParam 不影响其他字段', () async {
      const tasksPath =
          '$_base/partner/performance/director/excel/export/getTaskByUID';
      final start = DateTime(2026, 10, 1).millisecondsSinceEpoch;
      final end = DateTime(2026, 10, 8).millisecondsSinceEpoch - 1;
      request.responses[tasksPath] = [
        {
          'id': 1,
          'bizType': 'DPARTNER',
          'queryParam': '{"startTime":$start,"endTime":$end}',
          'updatedTime': 1761459600000,
          'status': 'SUCCESS',
          'downloadUrl': 'https://cdn.example.com/a.xlsx',
        },
        {'id': 2, 'bizType': 'DPARTNER', 'status': 'PENDING'},
        {
          'id': 3,
          'bizType': 'DPARTNER',
          'queryParam': 'not json',
          'status': 'FAILED',
        },
        {'id': 4, 'status': 'SUCCESS', 'downloadUrl': 'javascript:alert(1)'},
      ];

      final tasks =
          await source.fetchExportTasks(MSXConsoleExportBiz.partnerClient);

      expect(request.lastCall(tasksPath).query, {'bizType': 'DPARTNER'});
      expect(tasks.map((t) => t.status), [
        MSXConsoleExportTaskStatus.success,
        MSXConsoleExportTaskStatus.pending,
        MSXConsoleExportTaskStatus.failed,
        MSXConsoleExportTaskStatus.success,
      ]);
      final first = tasks.first;
      expect(first.id, '1');
      expect(first.biz, MSXConsoleExportBiz.partnerClient);
      expect(first.start, DateTime(2026, 10, 1));
      expect(first.end, DateTime.fromMillisecondsSinceEpoch(end));
      expect(
          first.appliedAt, DateTime.fromMillisecondsSinceEpoch(1761459600000));
      expect(first.canDownload, isTrue);
      expect(tasks[1].canDownload, isFalse);
      expect(tasks[2].start, isNull);
      expect(tasks[2].biz, MSXConsoleExportBiz.partnerClient);
      // 非 http(s) 链接即使已生成也不允许打开
      expect(tasks[3].canDownload, isFalse);
    });
  });
}
