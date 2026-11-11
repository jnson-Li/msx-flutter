import 'dart:typed_data';

import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';

/// 佣金明细数据源：线上使用接口实现，单测使用示例数据。
abstract class MSXConsoleCommissionDataSource {
  Future<List<MSXCommissionOverviewRow>> fetchOverview(
    MSXCommissionMarket market,
  );

  Future<MSXConsolePage<MSXCommissionRecord>> fetchRecords(
    MSXCommissionMarket market,
    MSXConsoleKeywordFilter filter,
    MSXConsolePageRequest request,
  );

  /// 导出当前筛选条件下的佣金明细，返回 xlsx 文件内容
  Future<Uint8List> exportRecords(
    MSXCommissionMarket market,
    MSXConsoleKeywordFilter filter,
  );

  Future<MSXConsolePage<MSXPayoutRecord>> fetchPayouts(
    MSXPayoutFilter filter,
    MSXConsolePageRequest request,
  );
}

/// 判断时间是否落在范围内（按当地日期，包含首尾两天）；全部时间始终为 true。
bool consoleRangeContains(MSXConsoleDateRange range, DateTime time) {
  if (range.isAll) {
    return true;
  }
  final day = MSXConsoleDateRange.dateOnly(time);
  return !day.isBefore(range.start!) && !day.isAfter(range.end!);
}

/// 示例数据：合约 / 现货各 45 条佣金记录、30 条发放记录，支持关键词、时间和类型筛选。
class MSXConsoleCommissionMockDataSource
    implements MSXConsoleCommissionDataSource {
  MSXConsoleCommissionMockDataSource({
    this.scenario = MSXConsoleMockScenario.normal,
    DateTime? now,
  }) : _now = now ?? DateTime(2026, 10, 26, 14, 30);

  final MSXConsoleMockScenario scenario;
  final DateTime _now;

  @override
  Future<List<MSXCommissionOverviewRow>> fetchOverview(
    MSXCommissionMarket market,
  ) {
    final empty = scenario == MSXConsoleMockScenario.empty;
    return MSXConsoleMock.respond(
      () => [
        MSXCommissionOverviewRow(
          source: MSXCommissionSource.directClient,
          teamTotal: empty ? '0' : '42.4',
          total: empty ? '0' : '21.2',
          volume: empty ? '0' : '42400',
        ),
        const MSXCommissionOverviewRow(
          source: MSXCommissionSource.selfRebate,
          teamTotal: '0',
          total: '0',
          volume: '0',
        ),
        const MSXCommissionOverviewRow(
          source: MSXCommissionSource.partner,
          teamTotal: '0',
          total: '0',
          volume: '0',
        ),
      ],
      scenario: scenario,
    );
  }

  List<MSXCommissionRecord> _records(MSXCommissionMarket market) {
    final isContract = market == MSXCommissionMarket.contract;
    return [
      for (var i = 0; i < 45; i++)
        MSXCommissionRecord(
          uid: '${10000001 + i}',
          time: _now.subtract(Duration(hours: i * 9)),
          type: isContract
              ? (i % 4 == 3
                  ? MSXRebateType.contractSelfRebate
                  : MSXRebateType.contractRebate)
              : (i % 4 == 3
                  ? MSXRebateType.spotSelfRebate
                  : MSXRebateType.spotRebate),
          myCommission: '${12 + i}.8',
          volume: '${25600 + i * 100}',
          fee: '${25 + i}.6',
          status:
              i.isEven ? MSXCommissionStatus.paid : MSXCommissionStatus.pending,
        ),
    ];
  }

  @override
  Future<MSXConsolePage<MSXCommissionRecord>> fetchRecords(
    MSXCommissionMarket market,
    MSXConsoleKeywordFilter filter,
    MSXConsolePageRequest request,
  ) {
    return MSXConsoleMock.respond(
      () {
        final matched = _records(market)
            .where(
                (r) => filter.keyword.isEmpty || r.uid.contains(filter.keyword))
            .where((r) => consoleRangeContains(filter.range, r.time))
            .toList();
        return MSXConsoleMock.paginate(
          matched,
          page: request.page,
          pageSize: request.pageSize,
          scenario: scenario,
        );
      },
      scenario: scenario,
    );
  }

  @override
  Future<Uint8List> exportRecords(
    MSXCommissionMarket market,
    MSXConsoleKeywordFilter filter,
  ) {
    return MSXConsoleMock.respond(() => MSXConsoleMock.xlsxBytes,
        scenario: scenario);
  }

  @override
  Future<MSXConsolePage<MSXPayoutRecord>> fetchPayouts(
    MSXPayoutFilter filter,
    MSXConsolePageRequest request,
  ) {
    return MSXConsoleMock.respond(
      () {
        final all = [
          for (var i = 0; i < 30; i++)
            MSXPayoutRecord(
              uid: '${20000001 + i}',
              time: _now.subtract(Duration(days: i)),
              type: MSXRebateType.values[i % MSXRebateType.values.length],
              coin: 'USDT',
              amount: '${3 + i}.25',
            ),
        ];
        final matched = all
            .where((r) => filter.type == null || r.type == filter.type)
            .where((r) => consoleRangeContains(filter.range, r.time))
            .toList();
        return MSXConsoleMock.paginate(
          matched,
          page: request.page,
          pageSize: request.pageSize,
          scenario: scenario,
        );
      },
      scenario: scenario,
    );
  }
}
