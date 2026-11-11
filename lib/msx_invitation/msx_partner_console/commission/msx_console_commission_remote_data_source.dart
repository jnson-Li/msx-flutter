import 'dart:typed_data';

import 'package:msx/msx_apis/msx_invitation/msx_partner_console_repository.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_json.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_time.dart';

/// 佣金明细、发放记录接口实现，参数与字段与 Web 合伙人后台一致。
class MSXConsoleCommissionRemoteDataSource
    implements MSXConsoleCommissionDataSource {
  MSXConsoleCommissionRemoteDataSource({
    MSXPartnerConsoleRepository? repository,
  }) : _repository = repository ?? MSXPartnerConsoleRepository();

  final MSXPartnerConsoleRepository _repository;

  /// 接口的 bizType：1 现货、2 合约
  static int bizTypeOf(MSXCommissionMarket market) =>
      market == MSXCommissionMarket.spot ? 1 : 2;

  /// 发放记录类型筛选对应的 commissionType
  static const commissionTypes = {
    MSXRebateType.spotRebate: 'SPOT_COMMISSION',
    MSXRebateType.spotSelfRebate: 'SPOT_SELF_COMMISSION',
    MSXRebateType.contractRebate: 'FUTURES_COMMISSION',
    MSXRebateType.contractSelfRebate: 'FUTURES_SELF_COMMISSION',
  };

  @override
  Future<List<MSXCommissionOverviewRow>> fetchOverview(
    MSXCommissionMarket market,
  ) async {
    final json = await _repository.commissionOverview(
      bizType: bizTypeOf(market),
    );
    return [
      for (final item in MSXConsoleJson.list(json))
        MSXCommissionOverviewRow(
          source: _source(item['sourceType']),
          teamTotal: MSXConsoleJson.decimal(item['teamCommissionU']),
          total: MSXConsoleJson.decimal(item['predictCommissionU']),
          volume: MSXConsoleJson.decimal(item['tradeAmountU']),
        ),
    ];
  }

  @override
  Future<MSXConsolePage<MSXCommissionRecord>> fetchRecords(
    MSXCommissionMarket market,
    MSXConsoleKeywordFilter filter,
    MSXConsolePageRequest request,
  ) async {
    final time = MSXConsoleTimeRange.localDays(filter.range);
    final json = await _repository.commissionDetail({
      'uid': filter.keyword,
      'startTime': time.start,
      'endTime': time.end,
      'bizType': bizTypeOf(market),
      'limit': request.pageSize,
      'direction': 'NEXT',
      'fromId': request.cursor,
    });
    return MSXConsoleJson.cursorPage(json, (item) {
      final self = MSXConsoleJson.string(item['type']) == 'SELF_COMMISSION';
      return MSXCommissionRecord(
        uid: MSXConsoleJson.string(item['userId']),
        time: MSXConsoleJson.time(item['time']) ?? DateTime(1970),
        type: market == MSXCommissionMarket.spot
            ? (self ? MSXRebateType.spotSelfRebate : MSXRebateType.spotRebate)
            : (self
                ? MSXRebateType.contractSelfRebate
                : MSXRebateType.contractRebate),
        myCommission: MSXConsoleJson.decimal(item['commissionU']),
        volume: MSXConsoleJson.decimal(item['tradeAmountU']),
        fee: MSXConsoleJson.decimal(item['feeU']),
        status: MSXConsoleJson.integer(item['status']) == 1
            ? MSXCommissionStatus.paid
            : MSXCommissionStatus.pending,
      );
    });
  }

  /// 与 Web 一致导出时沿用列表查询参数（首页 10 条的分页参数也一并提交），返回 xlsx 文件内容
  @override
  Future<Uint8List> exportRecords(
    MSXCommissionMarket market,
    MSXConsoleKeywordFilter filter,
  ) {
    final time = MSXConsoleTimeRange.localDays(filter.range);
    return _repository.exportCommissionDetail({
      'uid': filter.keyword,
      'startTime': time.start,
      'endTime': time.end,
      'bizType': bizTypeOf(market),
      'limit': 10,
      'direction': 'NEXT',
    });
  }

  @override
  Future<MSXConsolePage<MSXPayoutRecord>> fetchPayouts(
    MSXPayoutFilter filter,
    MSXConsolePageRequest request,
  ) async {
    final time = MSXConsoleTimeRange.localDays(filter.range);
    final json = await _repository.commissionRecord({
      'startTime': time.start,
      'endTime': time.end,
      // Web 端固定传 1，实际类型由 commissionType 区分
      'bizType': 1,
      'commissionType':
          filter.type == null ? null : commissionTypes[filter.type],
      'limit': request.pageSize,
      'direction': 'NEXT',
      'fromId': request.cursor,
    });
    return MSXConsoleJson.cursorPage(json, (item) {
      final spot = MSXConsoleJson.integer(item['bizType']) == 1;
      final self = MSXConsoleJson.flag(item['cashBack']);
      // 发放日期为秒级时间戳
      final seconds = MSXConsoleJson.integer(item['date']) ?? 0;
      return MSXPayoutRecord(
        uid: MSXConsoleJson.string(item['userId']),
        time: DateTime.fromMillisecondsSinceEpoch(seconds * 1000),
        type: spot
            ? (self ? MSXRebateType.spotSelfRebate : MSXRebateType.spotRebate)
            : (self
                ? MSXRebateType.contractSelfRebate
                : MSXRebateType.contractRebate),
        coin: MSXConsoleJson.string(item['coin']).toUpperCase(),
        amount: MSXConsoleJson.decimal(item['realAmount']),
      );
    });
  }

  /// 概览来源：渠道归入合伙人一行展示
  static MSXCommissionSource _source(dynamic raw) {
    switch (MSXConsoleJson.string(raw)) {
      case 'DIRECTOR':
        return MSXCommissionSource.directClient;
      case 'SELF_COMMISSION':
        return MSXCommissionSource.selfRebate;
      default:
        return MSXCommissionSource.partner;
    }
  }
}
