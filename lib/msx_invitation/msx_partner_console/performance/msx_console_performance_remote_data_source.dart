import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:msx/msx_apis/msx_invitation/msx_partner_console_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_json.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_time.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_export_task.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';

/// 我的表现接口实现，参数与字段与 Web 合伙人后台一致。
class MSXConsolePerformanceRemoteDataSource
    implements MSXConsolePerformanceDataSource {
  MSXConsolePerformanceRemoteDataSource({
    MSXPartnerConsoleRepository? repository,
  }) : _repository = repository ?? MSXPartnerConsoleRepository();

  final MSXPartnerConsoleRepository _repository;

  static final RegExp _digits = RegExp(r'^\d+$');

  static Map<String, dynamic> _cursor(MSXConsolePageRequest request) => {
        'limit': request.pageSize,
        'direction': 'NEXT',
        'fromId': request.cursor,
      };

  static DateTime _time(dynamic raw) =>
      MSXConsoleJson.time(raw) ?? DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<List<MSXPartnerOption>> fetchPartnerOptions() async {
    final json = await _repository.performancePartnerList();
    return [
      for (final item in MSXConsoleJson.list(json))
        MSXPartnerOption(
          uid: MSXConsoleJson.string(item['userId']),
          name: MSXConsoleJson.string(item['partnerNickName']),
        ),
    ];
  }

  @override
  Future<MSXConsolePage<MSXDirectClientRow>> fetchDirectClients(
    MSXConsoleKeywordFilter filter,
    MSXConsolePageRequest request,
  ) async {
    final time = MSXConsoleTimeRange.localDays(filter.range);
    final json = await _repository.performanceDirector({
      'uid': filter.keyword,
      'startTime': time.start,
      'endTime': time.end,
      ..._cursor(request),
    });
    return MSXConsoleJson.cursorPage(
      json,
      (item) => MSXDirectClientRow(
        uid: MSXConsoleJson.string(item['userId']),
        myCommission: MSXConsoleJson.decimal(item['commissionAmountU']),
        inviteeSelfRebate:
            MSXConsoleJson.decimal(item['invitedCommissionAmountU']),
        volume: MSXConsoleJson.decimal(item['tradeAmountU']),
        fee: MSXConsoleJson.decimal(item['feeU']),
        registeredAt: _time(item['regTime']),
        role: _role(item['role']),
        inviteCode: MSXConsoleJson.string(item['inviteCode']),
        depositAmount: MSXConsoleJson.decimal(item['depositAmountU']),
        withdrawAmount: MSXConsoleJson.decimal(item['withdrawAmountU']),
        firstFuturesTradeAt: MSXConsoleJson.time(item['firstFuturesTradeTime']),
        firstSpotTradeAt: MSXConsoleJson.time(item['firstSpotTradeTime']),
        futuresRate: MSXConsoleJson.decimal(
          item['futuresCommissionRate'],
          fallback: '',
        ),
        spotRate: MSXConsoleJson.decimal(
          item['spotCommissionRate'],
          fallback: '',
        ),
        invitedFuturesRate: MSXConsoleJson.decimal(
          item['invitedFuturesCommissionRate'],
          fallback: '',
        ),
        invitedSpotRate: MSXConsoleJson.decimal(
          item['invitedSpotCommissionRate'],
          fallback: '',
        ),
        breakdown: _breakdown(item),
        remark: MSXConsoleJson.string(item['remark']),
      ),
    );
  }

  static MSXDirectClientRole _role(dynamic raw) {
    switch (MSXConsoleJson.string(raw)) {
      case 'DIRECTOR':
        return MSXDirectClientRole.director;
      case 'CHANNEL':
        return MSXDirectClientRole.channel;
      case 'SELF_COMMISSION':
        return MSXDirectClientRole.selfCommission;
      default:
        return MSXDirectClientRole.other;
    }
  }

  static MSXMarketBreakdown _breakdown(Map<String, dynamic> item) =>
      MSXMarketBreakdown(
        spotVolume: MSXConsoleJson.decimal(item['spotTradeAmount']),
        futuresVolume: MSXConsoleJson.decimal(item['futuresTradeAmount']),
        spotCommission: MSXConsoleJson.decimal(item['spotCommissionAmountU']),
        futuresCommission:
            MSXConsoleJson.decimal(item['futuresCommissionAmountU']),
      );

  /// 筛选条关键词同时匹配名称和 UID：纯数字按 UID 查询，否则按合伙人名称查询；
  /// 筛选面板里单独填写的名称和 UID 优先。
  @override
  Future<MSXConsolePage<MSXPartnerRow>> fetchPartners(
    MSXPartnerFilter filter,
    MSXConsolePageRequest request,
  ) async {
    final keyword = filter.keyword.trim();
    final keywordIsUid = _digits.hasMatch(keyword);
    final time = MSXConsoleTimeRange.localDays(filter.range);
    final json = await _repository.performancePartner({
      'partnerName': filter.name.isNotEmpty
          ? filter.name
          : (keywordIsUid ? null : keyword),
      'uid':
          filter.uid.isNotEmpty ? filter.uid : (keywordIsUid ? keyword : null),
      'level': filter.level,
      'startTime': time.start,
      'endTime': time.end,
      ..._cursor(request),
    });
    return MSXConsoleJson.cursorPage(
      json,
      (item) => MSXPartnerRow(
        uid: MSXConsoleJson.string(item['userId']),
        name: MSXConsoleJson.string(item['partnerName']),
        level: MSXConsoleJson.integer(item['level']) ?? 0,
        myCommission: MSXConsoleJson.decimal(item['commissionAmountU']),
        teamSpotVolume: MSXConsoleJson.decimal(item['teamSpotTradeAmountU']),
        teamFuturesVolume:
            MSXConsoleJson.decimal(item['teamFuturesTradeAmount']),
        clientCount: MSXConsoleJson.decimal(item['directorNum']),
        joinedAt: _time(item['regTime']),
        fatherName: MSXConsoleJson.string(item['fatherPartnerNickName']),
        country: MSXConsoleJson.string(item['countryName']),
        kycLevel: MSXConsoleJson.integer(item['kycLevel']),
        invitedFuturesRate: MSXConsoleJson.decimal(
          item['invitedFuturesCommissionRate'],
          fallback: '',
        ),
        invitedSpotRate: MSXConsoleJson.decimal(
          item['invitedSpotCommissionRate'],
          fallback: '',
        ),
        depositCount: MSXConsoleJson.decimal(item['depositNum']),
        depositAmount: MSXConsoleJson.decimal(item['depositAmountU']),
        withdrawAmount: MSXConsoleJson.decimal(item['withdrawAmountU']),
        directSpotVolume: MSXConsoleJson.decimal(item['spotTradeAmount']),
        directFuturesVolume: MSXConsoleJson.decimal(item['futuresTradeAmount']),
        subPartnerCount: MSXConsoleJson.decimal(item['partnerNum']),
        subPartnerClientCount:
            MSXConsoleJson.decimal(item['partnerDirectorNum']),
        remark: MSXConsoleJson.string(item['remark']),
      ),
    );
  }

  /// Web 端合伙人直客只按所属合伙人筛选（参数 uid 为合伙人 UID）。
  @override
  Future<MSXConsolePage<MSXPartnerClientRow>> fetchPartnerClients(
    MSXPartnerClientFilter filter,
    MSXConsolePageRequest request,
  ) async {
    final time = MSXConsoleTimeRange.localDays(filter.range);
    final json = await _repository.performancePartnerDirector({
      'uid': filter.partnerUid,
      'startTime': time.start,
      'endTime': time.end,
      ..._cursor(request),
    });
    return MSXConsoleJson.cursorPage(
      json,
      (item) => MSXPartnerClientRow(
        uid: MSXConsoleJson.string(item['userId']),
        myCommission: MSXConsoleJson.decimal(item['commissionAmountU']),
        partnerName: MSXConsoleJson.string(item['fatherPartnerNickName']),
        partnerUid: MSXConsoleJson.string(item['fatherId']),
        volume: MSXConsoleJson.decimal(item['tradeAmountU']),
        registeredAt: _time(item['regTime']),
        depositAmount: MSXConsoleJson.decimal(item['depositAmountU']),
        fee: MSXConsoleJson.decimal(item['feeU']),
        firstFuturesTradeAt: MSXConsoleJson.time(item['firstFuturesTradeTime']),
        firstSpotTradeAt: MSXConsoleJson.time(item['firstSpotTradeTime']),
        breakdown: _breakdown(item),
      ),
    );
  }

  @override
  Future<MSXConsolePage<MSXPromotionPerformanceRow>> fetchInviteCodePerformance(
    MSXConsolePageRequest request,
  ) async {
    final json = await _repository.inviteCodeStats(_cursor(request));
    return MSXConsoleJson.cursorPage(
      json,
      (item) => _promotionRow(
        item,
        MSXConsoleJson.string(item['inviteCode']),
        time: MSXConsoleJson.time(item['createdTime']),
      ),
    );
  }

  @override
  Future<MSXConsolePage<MSXPromotionPerformanceRow>> fetchShortLinkPerformance(
    MSXConsolePageRequest request,
  ) async {
    final json = await _repository.shortLinkStats(_cursor(request));
    return MSXConsoleJson.cursorPage(
      json,
      (item) => _promotionRow(
        item,
        MSXConsoleJson.string(item['shortUrlName']),
        subtitle: MSXConsoleJson.string(item['shortUrl']),
        time: MSXConsoleJson.time(item['updatedTime']),
        remark: MSXConsoleJson.string(item['remark']),
      ),
    );
  }

  /// 入金人数取 Web 端 depositUserNum。
  static MSXPromotionPerformanceRow _promotionRow(
    Map<String, dynamic> item,
    String title, {
    String subtitle = '',
    DateTime? time,
    String remark = '',
  }) {
    return MSXPromotionPerformanceRow(
      title: title,
      subtitle: subtitle,
      estimatedCommission:
          MSXConsoleJson.decimal(item['totalCommissionAmountU']),
      myCommission: MSXConsoleJson.decimal(item['userCommissionAmountU']),
      registerCount: MSXConsoleJson.decimal(item['regUserNum']),
      traderCount: MSXConsoleJson.decimal(item['depositUserNum']),
      clickCount: MSXConsoleJson.decimal(item['clickCount']),
      inviteeCommission:
          MSXConsoleJson.decimal(item['downPartnerCommissionAmountU']),
      time: time,
      remark: remark,
    );
  }

  /// 合约资产 = U 本位 + 币本位合约，与 Web 一致用十进制相加
  @override
  Future<MSXUserBalance> fetchUserBalance(String uid) async {
    final body = MSXConsoleJson.map(await _repository.userBalance(uid));
    final assets = MSXConsoleJson.map(body['assets']);
    String usdt(String key) => MSXConsoleJson.decimal(
          MSXConsoleJson.map(assets[key])['totalUsdtAmount'],
        );
    return MSXUserBalance(
      total: MSXConsoleJson.decimal(body['totalUsdtAmount']),
      spot: usdt('SPOT'),
      futures:
          (Decimal.parse(usdt('FUTURES_U')) + Decimal.parse(usdt('FUTURES_C')))
              .toString(),
    );
  }

  /// 可分配上限缺失时按 0 处理；平台上限缺失时与 Web 一致默认 0.88
  @override
  Future<MSXCommissionLimit> fetchCommissionLimit() async {
    final results = await Future.wait([
      _repository.commissionLimit(),
      _repository.commissionRateLimit(),
    ]);
    final limit = MSXConsoleJson.map(results[0]);
    final platform = MSXConsoleJson.map(results[1]);
    return MSXCommissionLimit(
      spot: MSXConsoleJson.decimal(limit['spotMaxCommissionRate']),
      futures: MSXConsoleJson.decimal(limit['futureMaxCommissionRate']),
      platformSpot: MSXConsoleJson.decimal(
        platform['maxSpotCommissionRate'],
        fallback: '0.88',
      ),
      platformFutures: MSXConsoleJson.decimal(
        platform['maxFutureCommissionRate'],
        fallback: '0.88',
      ),
    );
  }

  /// 比例在提交边界由精确的百分数换算为小数，再按接口要求以 JSON 数字提交
  static num _rate(String percent) =>
      num.parse(MSXPartnerRateRules.rateOf(percent).toString());

  @override
  Future<void> upgradeToPartner(MSXPartnerRateDraft draft) async {
    await _repository.upgradeToPartner(
      uid: draft.uid,
      name: draft.name.trim(),
      futureRate: _rate(draft.futuresPercent),
      spotRate: _rate(draft.spotPercent),
      remark: draft.remark.trim(),
    );
  }

  @override
  Future<void> updatePartner(MSXPartnerRateDraft draft) async {
    await _repository.updateDownPartner(
      uid: draft.uid,
      name: draft.name.trim(),
      futureRate: _rate(draft.futuresPercent),
      spotRate: _rate(draft.spotPercent),
    );
  }

  @override
  Future<void> updateRemark(String uid, String remark) async {
    await _repository.updateUserRemark(uid, remark.trim());
  }

  /// 与 Web 导出弹窗一致：按当地日期的起止毫秒时间创建任务；当日次数用尽时接口成功返回 COSMOS_1045
  @override
  Future<MSXConsoleExportCreateResult> createExportTask(
    MSXConsoleExportBiz biz,
    MSXConsoleDateRange range,
  ) async {
    final time = MSXConsoleTimeRange.localDays(range);
    if (time.start == null || time.end == null) {
      throw ArgumentError('partner console export requires a date range');
    }
    final result = await _repository.createExportTask(
      bizType: biz.apiName,
      startTime: time.start!,
      endTime: time.end!,
    );
    return MSXConsoleJson.string(result) == limitReachedCode
        ? MSXConsoleExportCreateResult.limitReached
        : MSXConsoleExportCreateResult.created;
  }

  /// 当日导出次数用尽时接口返回的业务码
  static const limitReachedCode = 'COSMOS_1045';

  @override
  Future<List<MSXConsoleExportTask>> fetchExportTasks(
    MSXConsoleExportBiz biz,
  ) async {
    final json = await _repository.exportTasks(biz.apiName);
    return [
      for (final item in MSXConsoleJson.list(json)) _exportTask(item),
    ];
  }

  /// 任务的查询时间记录在 queryParam（JSON 字符串）里，解析失败时按无时间范围展示
  static MSXConsoleExportTask _exportTask(Map<String, dynamic> item) {
    Map<String, dynamic> params = const {};
    final rawParams = MSXConsoleJson.string(item['queryParam']);
    if (rawParams.isNotEmpty) {
      try {
        params = MSXConsoleJson.map(jsonDecode(rawParams));
      } on FormatException catch (error) {
        logger.e('partner console export task queryParam invalid: '
            'errorType=${error.runtimeType}');
      }
    }
    final status = MSXConsoleJson.string(item['status']);
    return MSXConsoleExportTask(
      id: MSXConsoleJson.string(item['id'] ?? item['taskId']),
      status: status == 'PENDING'
          ? MSXConsoleExportTaskStatus.pending
          : status == 'SUCCESS'
              ? MSXConsoleExportTaskStatus.success
              : status == 'FAILED'
                  ? MSXConsoleExportTaskStatus.failed
                  : MSXConsoleExportTaskStatus.unknown,
      biz: MSXConsoleExportBizX.fromApi(MSXConsoleJson.string(item['bizType'])),
      start: MSXConsoleJson.time(params['startTime']),
      end: MSXConsoleJson.time(params['endTime']),
      appliedAt: MSXConsoleJson.time(item['updatedTime']),
      downloadUrl: MSXConsoleJson.string(item['downloadUrl']),
    );
  }
}
