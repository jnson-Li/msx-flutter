import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_export_task.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';

/// 我的表现数据源：线上使用接口实现，单测使用示例数据。
abstract class MSXConsolePerformanceDataSource {
  /// 合伙人直客页「所属合伙人」的下拉选项
  Future<List<MSXPartnerOption>> fetchPartnerOptions();

  Future<MSXConsolePage<MSXDirectClientRow>> fetchDirectClients(
    MSXConsoleKeywordFilter filter,
    MSXConsolePageRequest request,
  );

  Future<MSXConsolePage<MSXPartnerRow>> fetchPartners(
    MSXPartnerFilter filter,
    MSXConsolePageRequest request,
  );

  Future<MSXConsolePage<MSXPartnerClientRow>> fetchPartnerClients(
    MSXPartnerClientFilter filter,
    MSXConsolePageRequest request,
  );

  Future<MSXConsolePage<MSXPromotionPerformanceRow>> fetchInviteCodePerformance(
    MSXConsolePageRequest request,
  );

  Future<MSXConsolePage<MSXPromotionPerformanceRow>> fetchShortLinkPerformance(
    MSXConsolePageRequest request,
  );

  /// 创建直属直客 / 合伙人 / 合伙人直客数据导出任务，由服务端异步生成文件
  Future<MSXConsoleExportCreateResult> createExportTask(
    MSXConsoleExportBiz biz,
    MSXConsoleDateRange range,
  );

  /// 当前用户该类型的导出任务列表
  Future<List<MSXConsoleExportTask>> fetchExportTasks(MSXConsoleExportBiz biz);

  /// 查看余额：下级用户的资产汇总
  Future<MSXUserBalance> fetchUserBalance(String uid);

  /// 升级 / 修改合伙人时可分配的返佣比例上限
  Future<MSXCommissionLimit> fetchCommissionLimit();

  /// 直客升级为合伙人
  Future<void> upgradeToPartner(MSXPartnerRateDraft draft);

  /// 修改下级合伙人名称和返佣比例
  Future<void> updatePartner(MSXPartnerRateDraft draft);

  /// 修改直客 / 合伙人备注
  Future<void> updateRemark(String uid, String remark);
}

/// 示例数据，取自设计稿「我的表现」各页，支持筛选和分页。
class MSXConsolePerformanceMockDataSource
    implements MSXConsolePerformanceDataSource {
  MSXConsolePerformanceMockDataSource({
    this.scenario = MSXConsoleMockScenario.normal,
    DateTime? now,
  }) : _now = now ?? DateTime(2026, 10, 26, 14, 30);

  final MSXConsoleMockScenario scenario;
  final DateTime _now;

  Future<MSXConsolePage<T>> _page<T>(
    List<T> Function() matched,
    MSXConsolePageRequest request,
  ) {
    return MSXConsoleMock.respond(
      () => MSXConsoleMock.paginate(
        matched(),
        page: request.page,
        pageSize: request.pageSize,
        scenario: scenario,
      ),
      scenario: scenario,
    );
  }

  static bool _match(String value, String keyword) =>
      keyword.isEmpty || value.toLowerCase().contains(keyword.toLowerCase());

  /// 示例合伙人，合伙人直客筛选也从这里取选项
  List<MSXPartnerRow> get partners => [
        for (var i = 0; i < 24; i++)
          MSXPartnerRow(
            uid: '${10000001 + i}',
            name: i == 0 ? '示例合伙人' : 'Partner ${i + 1}',
            level: i % 5 + 1,
            myCommission: '${i * 3}.5',
            teamSpotVolume: '${20000 + i * 1000}',
            teamFuturesVolume: '${100000 + i * 4000}',
            clientCount: '${8 + i}',
            joinedAt: _now.subtract(Duration(days: i * 7)),
            fatherName: i % 5 == 0 ? '' : 'Upline Partner',
            country: 'Singapore',
            kycLevel: i % 4,
            invitedFuturesRate: '0.3',
            invitedSpotRate: '0.2',
            depositCount: '${i + 1}',
            depositAmount: '${i * 100}',
            remark: _remarks['${10000001 + i}'] ?? '',
          ),
      ];

  /// 备注修改后在本次 Mock 实例内保留，便于预览编辑效果
  final Map<String, String> _remarks = {};

  @override
  Future<MSXUserBalance> fetchUserBalance(String uid) => MSXConsoleMock.respond(
        () => const MSXUserBalance(
          total: '1250.36',
          spot: '500.16',
          futures: '750.2',
        ),
        scenario: scenario,
      );

  @override
  Future<MSXCommissionLimit> fetchCommissionLimit() => MSXConsoleMock.respond(
        () => const MSXCommissionLimit(
          spot: '0.4',
          futures: '0.45',
          platformSpot: '0.88',
          platformFutures: '0.88',
        ),
        scenario: scenario,
      );

  @override
  Future<void> upgradeToPartner(MSXPartnerRateDraft draft) =>
      MSXConsoleMock.respond(() {}, scenario: scenario);

  @override
  Future<void> updatePartner(MSXPartnerRateDraft draft) =>
      MSXConsoleMock.respond(() {}, scenario: scenario);

  @override
  Future<void> updateRemark(String uid, String remark) =>
      MSXConsoleMock.respond(
        () => _remarks[uid] = remark,
        scenario: scenario,
      );

  @override
  Future<List<MSXPartnerOption>> fetchPartnerOptions() =>
      MSXConsoleMock.respond(
        () => [
          for (final p in partners) MSXPartnerOption(uid: p.uid, name: p.name),
        ],
        scenario: scenario,
      );

  @override
  Future<MSXConsolePage<MSXDirectClientRow>> fetchDirectClients(
    MSXConsoleKeywordFilter filter,
    MSXConsolePageRequest request,
  ) {
    return _page(() {
      final all = [
        for (var i = 0; i < 26; i++)
          MSXDirectClientRow(
            uid: i == 0 ? '329648558131' : '${329648558131 + i * 17}',
            myCommission: i == 0 ? '0' : '${i * 2}.4',
            inviteeSelfRebate: i == 0 ? '0' : '$i.2',
            volume: '${i * 1500}',
            fee: '$i.5',
            registeredAt: _now.subtract(Duration(days: i * 3)),
            role: i == 2
                ? MSXDirectClientRole.channel
                : MSXDirectClientRole.director,
            inviteCode: 'JW1SDU',
            depositAmount: '${i * 100}',
            futuresRate: '0.45',
            spotRate: '0.4',
            invitedFuturesRate: '0.12',
            invitedSpotRate: '0.1',
            remark: _remarks[
                    i == 0 ? '329648558131' : '${329648558131 + i * 17}'] ??
                '',
          ),
      ];
      return all
          .where((r) => _match(r.uid, filter.keyword))
          .where((r) => consoleRangeContains(filter.range, r.registeredAt))
          .toList();
    }, request);
  }

  @override
  Future<MSXConsolePage<MSXPartnerRow>> fetchPartners(
    MSXPartnerFilter filter,
    MSXConsolePageRequest request,
  ) {
    return _page(() {
      return partners
          .where((r) =>
              _match(r.uid, filter.keyword) || _match(r.name, filter.keyword))
          .where((r) => _match(r.name, filter.name))
          .where((r) => _match(r.uid, filter.uid))
          .where((r) => filter.level == null || r.level == filter.level)
          .where((r) => consoleRangeContains(filter.range, r.joinedAt))
          .toList();
    }, request);
  }

  @override
  Future<MSXConsolePage<MSXPartnerClientRow>> fetchPartnerClients(
    MSXPartnerClientFilter filter,
    MSXConsolePageRequest request,
  ) {
    return _page(() {
      final source = partners.take(3).toList();
      final all = [
        for (var i = 0; i < 30; i++)
          MSXPartnerClientRow(
            uid: '${30000001 + i}',
            myCommission: '$i.6',
            partnerName: source[i % 3].name,
            partnerUid: source[i % 3].uid,
            volume: '${i * 800}',
            registeredAt: _now.subtract(Duration(days: i * 2)),
            depositAmount: '${i * 50}',
            fee: '0.$i',
          ),
      ];
      return all
          .where((r) => _match(r.uid, filter.keyword))
          .where((r) =>
              filter.partnerUid == null || r.partnerUid == filter.partnerUid)
          .where((r) => consoleRangeContains(filter.range, r.registeredAt))
          .toList();
    }, request);
  }

  @override
  Future<MSXConsolePage<MSXPromotionPerformanceRow>> fetchInviteCodePerformance(
    MSXConsolePageRequest request,
  ) {
    return _page(
      () => const [
        MSXPromotionPerformanceRow(
          title: 'JW1SDU',
          estimatedCommission: '0',
          myCommission: '0',
          registerCount: '0',
          traderCount: '0',
        ),
      ],
      request,
    );
  }

  @override
  Future<MSXConsolePage<MSXPromotionPerformanceRow>> fetchShortLinkPerformance(
    MSXConsolePageRequest request,
  ) {
    return _page(
      () => const [
        MSXPromotionPerformanceRow(
          title: '活动邀请',
          subtitle: 'https://test.msxzcun.click/pro/msx2026',
          estimatedCommission: '0',
          myCommission: '0',
          registerCount: '0',
          traderCount: '0',
          clickCount: '0',
          remark: '国庆活动',
        ),
      ],
      request,
    );
  }

  /// 示例导出任务，创建后直接视为已生成
  final List<MSXConsoleExportTask> _exportTasks = [];

  @override
  Future<MSXConsoleExportCreateResult> createExportTask(
    MSXConsoleExportBiz biz,
    MSXConsoleDateRange range,
  ) {
    return MSXConsoleMock.respond(() {
      _exportTasks.insert(
        0,
        MSXConsoleExportTask(
          id: '${_exportTasks.length + 1}',
          status: MSXConsoleExportTaskStatus.success,
          biz: biz,
          start: range.start,
          end: range.end,
          appliedAt: _now,
          downloadUrl: 'https://example.com/export/${_exportTasks.length + 1}',
        ),
      );
      return MSXConsoleExportCreateResult.created;
    }, scenario: scenario);
  }

  @override
  Future<List<MSXConsoleExportTask>> fetchExportTasks(
    MSXConsoleExportBiz biz,
  ) {
    return MSXConsoleMock.respond(
      () => _exportTasks.where((task) => task.biz == biz).toList(),
      scenario: scenario,
    );
  }
}
