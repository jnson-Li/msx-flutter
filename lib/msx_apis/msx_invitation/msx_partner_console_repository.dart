import 'dart:typed_data';

import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 合伙人后台（代理中心）接口，与 Web 合伙人后台 `ssr-cosmos-web` 使用同一套 `/ex/invite` 接口。
///
/// 只负责路径和参数，返回接口解包后的原始 JSON，由各模块的 Remote 数据源解析。
/// 业务错误由页面展示错误状态或提示，不再弹全局 Toast；登录失效仍交给全局处理。
class MSXPartnerConsoleRepository {
  MSXPartnerConsoleRepository([MSXRequest? request])
      : _request = request ?? MSXRequest();

  final MSXRequest _request;

  static const _base = '/ex/invite';

  static bool _handleError(MSXJCBizError error) =>
      error.type != MSXJCErrorType.unauthorized;

  /// 与 Web 端 flatQuerys 一致：空字符串和空值不作为查询参数发送。
  static Map<String, dynamic> _compact(Map<String, dynamic> query) => {
        for (final entry in query.entries)
          if (entry.value != null && entry.value.toString().isNotEmpty)
            entry.key: entry.value,
      };

  Future<dynamic> _get(String path, [Map<String, dynamic> query = const {}]) =>
      _request.get(
        path: '$_base$path',
        queryParameters: _compact(query),
        apiErrorHandler: _handleError,
      );

  Future<dynamic> _put(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
  }) =>
      _request.put(
        path: '$_base$path',
        data: data,
        // 写接口的查询参数原样提交，备注可以清空为空字符串
        queryParameters: query,
        apiErrorHandler: _handleError,
      );

  Future<dynamic> _delete(String path) => _request.delete(
        path: '$_base$path',
        apiErrorHandler: _handleError,
      );

  /// 下载导出文件（xlsx）原始字节，查询参数与列表一致按 [_compact] 处理
  Future<Uint8List> _getFile(String path, Map<String, dynamic> query) =>
      _request.getBytes(
        path: '$_base$path',
        queryParameters: _compact(query),
        apiErrorHandler: _handleError,
      );

  // ---------- 数据看板 ----------

  Future<dynamic> dataBoardOverview({int? startTime, int? endTime}) =>
      _get('/partner/data-board/overview', {
        'startTime': startTime,
        'endTime': endTime,
      });

  /// [types]：0 新增用户、1 交易量、2 手续费、3 佣金
  Future<dynamic> dataBoardDailyData({required int days, required int type}) =>
      _get('/partner/data-board/daily-data', {'days': days, 'types': type});

  Future<dynamic> dataBoardRecentRegister({required int limit}) =>
      _get('/partner/data-board/recent-register', {
        'days': 30,
        'limit': limit,
        'direction': 'NEXT',
      });

  Future<dynamic> partnerInviteCode() => _get('/partner/common/inviteCode');

  // ---------- 风控规则 ----------

  Future<dynamic> riskRule() => _get('/partner/user/risk-rule');

  // ---------- 佣金明细 ----------

  /// [bizType]：1 现货、2 合约
  Future<dynamic> commissionOverview({required int bizType}) =>
      _get('/partner/commission/overview', {
        'bizType': bizType,
        'limit': 10,
        'direction': 'NEXT',
      });

  Future<dynamic> commissionDetail(Map<String, dynamic> query) =>
      _get('/partner/commission', query);

  Future<dynamic> commissionRecord(Map<String, dynamic> query) =>
      _get('/partner/commission/record', query);

  /// 佣金明细导出（xlsx），参数与 [commissionDetail] 一致
  Future<Uint8List> exportCommissionDetail(Map<String, dynamic> query) =>
      _getFile('/partner/commission/export', query);

  // ---------- 推广工具 ----------

  Future<dynamic> inviteCodeList() =>
      _get('/invite-code/list', {'pageSize': 20});

  Future<dynamic> profileInfo() => _get('/profile/info');

  /// 创建自定义邀请码：与 Web 一致使用四字段协议，合约和现货各提交
  /// 总返佣率（可分配上限）与我的返佣率，好友返佣率由后端按差值计算。
  /// 比例均为小数字符串，不经 double 转换。
  Future<dynamic> createCustomInviteCode({
    required String inviteCode,
    required String remark,
    required String futureCommissionRate,
    required String futureSelfCommissionRate,
    required String spotCommissionRate,
    required String spotSelfCommissionRate,
  }) =>
      _request.post(
        path: '$_base/invite-code/custom',
        data: {
          'inviteCode': inviteCode,
          'remark': remark,
          'partnerFutureCommissionRate': futureCommissionRate,
          'partnerFutureSelfCommissionRate': futureSelfCommissionRate,
          'partnerSpotCommissionRate': spotCommissionRate,
          'partnerSpotSelfCommissionRate': spotSelfCommissionRate,
        },
        apiErrorHandler: _handleError,
      );

  Future<dynamic> updateInviteCodeRemark(String id, String remark) =>
      _put('/invite-code/remark/$id', data: {'remark': remark});

  Future<dynamic> setDefaultInviteCode(String id) =>
      _put('/invite-code/default/$id');

  Future<dynamic> deleteInviteCode(String id) => _delete('/invite-code/$id');

  /// 编辑短链接：Web 端只允许修改名称和备注，其余字段原样回传
  Future<dynamic> updateShortLink(
    String id, {
    required String inviteCode,
    required String shortUrlName,
    required String shortUrl,
    required String targetUrl,
    required String remark,
  }) =>
      _put('/short/website/$id', data: {
        'id': id,
        'inviteCode': inviteCode,
        'shortUrlName': shortUrlName,
        'shortUrl': shortUrl,
        'targetUrl': targetUrl,
        'remark': remark,
      });

  Future<dynamic> deleteShortLink(String id) => _delete('/short/website/$id');

  Future<dynamic> shortLinks({required int limit, String? fromId}) =>
      _get('/short/website', {
        'limit': limit,
        'direction': 'NEXT',
        'fromId': fromId,
      });

  Future<dynamic> createShortLink({
    required String inviteCode,
    required String shortUrlName,
    required String shortUrl,
    required String targetUrl,
    required String remark,
  }) =>
      _request.post(
        path: '$_base/short/website',
        data: {
          'inviteCode': inviteCode,
          'shortUrlName': shortUrlName,
          'shortUrl': shortUrl,
          'targetUrl': targetUrl,
          'remark': remark,
        },
        apiErrorHandler: _handleError,
      );

  // ---------- 我的表现 ----------

  Future<dynamic> performanceDirector(Map<String, dynamic> query) =>
      _get('/partner/performance/director', query);

  Future<dynamic> performancePartner(Map<String, dynamic> query) =>
      _get('/partner/performance/partner', query);

  Future<dynamic> performancePartnerDirector(Map<String, dynamic> query) =>
      _get('/partner/performance/partner/director', query);

  /// 合伙人直客页「所属合伙人」下拉选项
  Future<dynamic> performancePartnerList() =>
      _get('/partner/performance/partner/list');

  Future<dynamic> inviteCodeStats(Map<String, dynamic> query) =>
      _get('/invite-code/stats', query);

  Future<dynamic> shortLinkStats(Map<String, dynamic> query) =>
      _get('/short/website/stats', query);

  /// 下级用户资产汇总：总资产、现货、U 本位 / 币本位合约（均为 USDT 折算）
  Future<dynamic> userBalance(String uid) =>
      _get('/partner/performance/balance/total/$uid', {'uid': uid});

  /// 当前用户可分配给下级的返佣比例上限
  Future<dynamic> commissionLimit() => _get('/partner/common/commission-limit');

  /// 平台全局返佣比例上限
  Future<dynamic> commissionRateLimit() =>
      _get('/partner/user/commission-rate/limit');

  /// 直客升级为合伙人；字段名与 Web 端一致（futureComissionRate / spotCommisionRate）
  Future<dynamic> upgradeToPartner({
    required String uid,
    required String name,
    required num futureRate,
    required num spotRate,
    required String remark,
  }) =>
      _put('/partner/user/upgrade', data: {
        'uid': uid,
        'name': name,
        'futureComissionRate': futureRate,
        'spotCommisionRate': spotRate,
        'remark': remark,
      });

  /// 修改下级合伙人名称和返佣比例
  Future<dynamic> updateDownPartner({
    required String uid,
    required String name,
    required num futureRate,
    required num spotRate,
  }) =>
      _put('/partner/partner/down-partner', data: {
        'uid': uid,
        'partnerName': name,
        'futureCommissionRate': futureRate,
        'spotCommissionRate': spotRate,
      });

  /// 我的表现数据导出：创建异步生成任务。[bizType] 为 DIRECTOR / PARTNER / DPARTNER，
  /// 与 Web 一致三类各用独立路径，直客导出额外在查询参数带 bizType。
  /// 当日次数用尽时接口成功返回字符串 COSMOS_1045。
  Future<dynamic> createExportTask({
    required String bizType,
    required int startTime,
    required int endTime,
  }) {
    const paths = {
      'PARTNER': '/partner/performance/partner/excel/export',
      'DPARTNER': '/partner/performance/directorofpartner/excel/export',
    };
    final path = paths[bizType] ?? '/partner/performance/director/excel/export';
    return _request.post(
      path: '$_base$path',
      queryParameters: bizType == 'DIRECTOR' ? {'bizType': bizType} : null,
      data: {'bizType': bizType, 'startTime': startTime, 'endTime': endTime},
      apiErrorHandler: _handleError,
    );
  }

  /// 我的表现数据导出：当前用户该类型的生成任务列表
  Future<dynamic> exportTasks(String bizType) => _get(
        '/partner/performance/director/excel/export/getTaskByUID',
        {'bizType': bizType},
      );

  /// 修改直客 / 合伙人备注；与 Web 端一致通过查询参数提交
  Future<dynamic> updateUserRemark(String uid, String remark) =>
      _put('/partner/user/remark', query: {'uid': uid, 'remark': remark});

  // ---------- 数据查询 ----------

  /// 下级用户树；[bizType] 为 FUTURES / SPOT，为空时返回全部用户
  Future<dynamic> userTree({String? bizType}) =>
      _get('/partner/user/trade/user-tree', {'bizType': bizType});

  /// 合约持仓按页码分页
  Future<dynamic> futurePosition(
    String uid, {
    required int page,
    required int size,
  }) =>
      _get('/partner/future-position/$uid', {'page': page, 'size': size});

  Future<dynamic> userCash(Map<String, dynamic> query) =>
      _get('/partner/user/cash', query);

  Future<dynamic> assetPage(Map<String, dynamic> query) =>
      _get('/partner/asset/page', query);

  Future<dynamic> futureTrades(Map<String, dynamic> query) =>
      _get('/partner/user/trade/future', query);

  Future<dynamic> spotTrades(Map<String, dynamic> query) =>
      _get('/partner/user/trade/spot', query);

  /// 资产查询导出（xlsx），参数与 [assetPage] 一致
  Future<Uint8List> exportAssets(Map<String, dynamic> query) =>
      _getFile('/partner/asset/export', query);

  /// 合约 / 现货成交导出（xlsx），参数与 [futureTrades] / [spotTrades] 一致
  Future<Uint8List> exportTrades(
    Map<String, dynamic> query, {
    required bool futures,
  }) =>
      _getFile(
        futures
            ? '/partner/user/trade/future-export'
            : '/partner/user/trade/spot-export',
        query,
      );

  /// 交易对选项；[type] 为 FUTURES / SPOT
  Future<dynamic> symbolOptions(String type) =>
      _get('/partner/common/symbol-options', {'type': type});
}
