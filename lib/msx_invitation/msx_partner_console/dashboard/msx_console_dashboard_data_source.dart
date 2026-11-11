import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';

/// 数据看板数据源：线上使用 [MSXConsoleDashboardRemoteDataSource]，单测使用示例数据。
abstract class MSXConsoleDashboardDataSource {
  Future<MSXDashboardSummary> fetchSummary(MSXConsoleDateRange range);

  /// [days] 为统计周期天数，例如 7、30、90；返回以 [now] 当天结尾的每日数据
  Future<MSXDashboardTrend> fetchTrend(
    MSXDashboardTrendKind kind,
    int days, {
    required DateTime now,
  });
}

/// 示例数据，数值取自设计稿「数据看板 · 有数据示例」。
class MSXConsoleDashboardMockDataSource
    implements MSXConsoleDashboardDataSource {
  MSXConsoleDashboardMockDataSource({
    this.scenario = MSXConsoleMockScenario.normal,
  });

  final MSXConsoleMockScenario scenario;

  bool get _empty => scenario == MSXConsoleMockScenario.empty;

  @override
  Future<MSXDashboardSummary> fetchSummary(MSXConsoleDateRange range) {
    return MSXConsoleMock.respond(
      () => _empty ? _emptySummary : _summary,
      scenario: scenario,
    );
  }

  @override
  Future<MSXDashboardTrend> fetchTrend(
    MSXDashboardTrendKind kind,
    int days, {
    required DateTime now,
  }) {
    return MSXConsoleMock.respond(
      () => _trend(kind, days, now),
      scenario: scenario,
    );
  }

  static const _invite = MSXDashboardInvite(
    code: 'JW1SDU',
    link: 'https://www.msxzcun.click/zh-CN/accounts/register?ref=JW1SDU',
  );

  static const _rebate = MSXDashboardRebate(
    contractSelf: '0.115',
    contractFriend: '0.335',
    spotSelf: '0.1',
    spotFriend: '0.3',
  );

  static final _summary = MSXDashboardSummary(
    rebate: _rebate,
    overview: const MSXDashboardOverview(
      commission: '12486.32',
      selfCommission: '986.54',
      fee: '27747.38',
      directUsers: '548',
      directVolume: '1248632',
      indirectVolume: '482150',
      directClients: '486',
      subPartners: '62',
    ),
    invite: _invite,
    registrations: [
      MSXDashboardRegistration(
        uid: '10023861',
        role: MSXDashboardInviteeRole.directClient,
        registeredAt: DateTime(2026, 10, 26, 9, 42),
        contractTraded: true,
        spotTraded: true,
      ),
      MSXDashboardRegistration(
        uid: '10023794',
        role: MSXDashboardInviteeRole.partner,
        registeredAt: DateTime(2026, 10, 25, 18, 16),
        contractTraded: true,
        spotTraded: false,
      ),
      MSXDashboardRegistration(
        uid: '10023682',
        role: MSXDashboardInviteeRole.directClient,
        registeredAt: DateTime(2026, 10, 25, 14, 8),
        contractTraded: false,
        spotTraded: true,
      ),
    ],
  );

  static const _emptySummary = MSXDashboardSummary(
    rebate: _rebate,
    overview: MSXDashboardOverview(
      commission: '0',
      selfCommission: '0',
      fee: '0',
      directUsers: '0',
      directVolume: '0',
      indirectVolume: '0',
      directClients: '0',
      subPartners: '0',
    ),
    invite: _invite,
    registrations: [],
  );

  static const _totals = {
    MSXDashboardTrendKind.newUsers: ['548', '383'],
    MSXDashboardTrendKind.volume: ['1730782', '1248632', '482150'],
    MSXDashboardTrendKind.fee: ['27747.38', '19978.11', '7769.27'],
    MSXDashboardTrendKind.commission: ['12486.32', '8990.15', '3496.17'],
  };

  static const _scales = {
    MSXDashboardTrendKind.newUsers: 1,
    MSXDashboardTrendKind.volume: 1000,
    MSXDashboardTrendKind.fee: 20,
    MSXDashboardTrendKind.commission: 10,
  };

  /// 生成带小幅波动的上升曲线；empty 场景合计和每日数据全部为 0。
  MSXDashboardTrend _trend(MSXDashboardTrendKind kind, int days, DateTime now) {
    final today = MSXConsoleDateRange.dateOnly(now);
    final dates = [
      for (var i = days - 1; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i),
    ];
    final totals = _totals[kind]!;
    final scale = _scales[kind]!;
    return MSXDashboardTrend(
      dates: dates,
      totals: [for (final total in totals) _empty ? '0' : total],
      values: [
        for (var s = 0; s < totals.length; s++)
          [
            for (var i = 0; i < days; i++)
              _empty
                  ? '0'
                  : '${(60 - s * 20) * scale + (4 - s) * scale * (i + i % 5) ~/ 2}',
          ],
      ],
    );
  }
}
