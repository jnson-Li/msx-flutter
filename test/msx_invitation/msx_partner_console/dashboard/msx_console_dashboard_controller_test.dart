import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';

final _now = DateTime(2026, 10, 26, 10);

/// 汇总请求由测试手动完成，便于模拟乱序返回；趋势请求直接走 Mock。
class _ManualDataSource implements MSXConsoleDashboardDataSource {
  final summaryRequests = <MSXConsoleDateRange>[];
  final summaryCompleters = <Completer<MSXDashboardSummary>>[];
  final trendRequests = <String>[];
  final _mock = MSXConsoleDashboardMockDataSource();

  @override
  Future<MSXDashboardSummary> fetchSummary(MSXConsoleDateRange range) {
    summaryRequests.add(range);
    final completer = Completer<MSXDashboardSummary>();
    summaryCompleters.add(completer);
    return completer.future;
  }

  @override
  Future<MSXDashboardTrend> fetchTrend(
    MSXDashboardTrendKind kind,
    int days, {
    required DateTime now,
  }) {
    trendRequests.add('${kind.name}:$days');
    return _mock.fetchTrend(kind, days, now: now);
  }
}

MSXDashboardSummary _summary(String commission) => MSXDashboardSummary(
      rebate: const MSXDashboardRebate(
        contractSelf: '0.115',
        contractFriend: '0.385',
        spotSelf: '0.1',
        spotFriend: '0.4',
      ),
      overview: MSXDashboardOverview(
        commission: commission,
        selfCommission: '0',
        fee: '0',
        directUsers: '0',
        directVolume: '0',
        indirectVolume: '0',
        directClients: '0',
        subPartners: '0',
      ),
      invite: const MSXDashboardInvite(code: 'A', link: 'https://a.b/c'),
      registrations: const [],
    );

void main() {
  setUp(() => MSXConsoleMock.latency = Duration.zero);

  group('统计周期', () {
    test('快捷周期按当地日期计算，包含今天', () {
      expect(
        MSXDashboardPeriod.yesterday.rangeAt(_now),
        MSXConsoleDateRange.custom(
            DateTime(2026, 10, 25), DateTime(2026, 10, 25)),
      );
      expect(
        MSXDashboardPeriod.last7Days.rangeAt(_now).start,
        DateTime(2026, 10, 20),
      );
      expect(
        MSXDashboardPeriod.last3Months.rangeAt(_now),
        MSXConsoleDateRange.custom(
            DateTime(2026, 7, 27), DateTime(2026, 10, 26)),
      );
    });
  });

  group('看板 Controller', () {
    test('初始化默认近 30 天并加载汇总和四张趋势图', () async {
      final source = _ManualDataSource();
      final controller =
          MSXConsoleDashboardController(dataSource: source, now: () => _now);
      controller.onInit();

      expect(controller.status.value, MSXConsoleLoadStatus.loading);
      expect(source.summaryRequests.single.start, DateTime(2026, 9, 27));
      source.summaryCompleters.single.complete(_summary('1'));
      await pumpEventQueue();

      expect(controller.status.value, MSXConsoleLoadStatus.content);
      expect(source.trendRequests, [
        'newUsers:30',
        'volume:30',
        'fee:30',
        'commission:30',
      ]);
      expect(controller.trends.length, 4);
    });

    test('快速切换周期时只保留最后一次请求的结果', () async {
      final source = _ManualDataSource();
      final controller =
          MSXConsoleDashboardController(dataSource: source, now: () => _now);
      controller.onInit();
      source.summaryCompleters[0].complete(_summary('init'));
      await pumpEventQueue();

      controller.selectPeriod(MSXDashboardPeriod.yesterday);
      controller.selectPeriod(MSXDashboardPeriod.last7Days);
      source.summaryCompleters[2].complete(_summary('7d'));
      source.summaryCompleters[1].complete(_summary('yesterday'));
      await pumpEventQueue();

      expect(controller.period.value, MSXDashboardPeriod.last7Days);
      expect(controller.summary.value!.overview.commission, '7d');
    });

    test('自定义周期使用用户选择的范围', () async {
      final source = _ManualDataSource();
      final controller =
          MSXConsoleDashboardController(dataSource: source, now: () => _now);
      final custom = MSXConsoleDateRange.custom(
        DateTime(2026, 8, 1),
        DateTime(2026, 8, 31),
      );
      controller.selectPeriod(MSXDashboardPeriod.custom, customRange: custom);
      expect(source.summaryRequests.single, custom);
      expect(controller.range.value, custom);
    });

    test('首次加载失败展示错误；已有数据时刷新失败保留原数据', () async {
      final failing = MSXConsoleDashboardController(
        dataSource: MSXConsoleDashboardMockDataSource(
          scenario: MSXConsoleMockScenario.error,
        ),
        now: () => _now,
      );
      await failing.loadSummary();
      expect(failing.status.value, MSXConsoleLoadStatus.error);

      final source = _ManualDataSource();
      final controller =
          MSXConsoleDashboardController(dataSource: source, now: () => _now);
      final first = controller.loadSummary();
      source.summaryCompleters[0].complete(_summary('kept'));
      await first;
      final second = controller.loadSummary();
      source.summaryCompleters[1].completeError(StateError('network'));
      await second;

      expect(controller.status.value, MSXConsoleLoadStatus.content);
      expect(controller.summary.value!.overview.commission, 'kept');
    });

    test('单张趋势图切换周期只重新请求这一张', () async {
      final source = _ManualDataSource();
      final controller =
          MSXConsoleDashboardController(dataSource: source, now: () => _now);
      await controller.changeTrendDays(MSXDashboardTrendKind.fee, 7);

      expect(source.trendRequests, ['fee:7']);
      expect(controller.trendDays[MSXDashboardTrendKind.fee], 7);
      expect(controller.trends[MSXDashboardTrendKind.fee]!.dates.length, 7);
    });
  });
}
