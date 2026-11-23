import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';

final _now = DateTime(2026, 10, 26, 10);

/// 汇总默认由测试手动完成；趋势默认走 Mock，设 [manualTrend] 后也可手动完成或失败。
class _ManualDataSource implements MSXConsoleDashboardDataSource {
  final summaryRequests = <MSXConsoleDateRange>[];
  final summaryCompleters = <Completer<MSXDashboardSummary>>[];
  final trendRequests = <String>[];
  final trendCompleters = <Completer<MSXDashboardTrend>>[];
  bool manualTrend = false;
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
    if (!manualTrend) {
      return _mock.fetchTrend(kind, days, now: now);
    }
    final completer = Completer<MSXDashboardTrend>();
    trendCompleters.add(completer);
    return completer.future;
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

/// 构造可区分天数的费用趋势，便于乱序与失败保留断言。
MSXDashboardTrend _feeTrend(int days) => MSXDashboardTrend(
      dates: [
        for (var i = 0; i < days; i++) DateTime(2026, 10, 26 - (days - 1 - i)),
      ],
      totals: ['$days', '0', '0'],
      values: [
        List.filled(days, '1'),
        List.filled(days, '0'),
        List.filled(days, '0'),
      ],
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
        MSXDashboardPeriod.last30Days.rangeAt(_now),
        MSXConsoleDateRange.custom(
            DateTime(2026, 9, 27), DateTime(2026, 10, 26)),
      );
      expect(
        MSXDashboardPeriod.last3Months.rangeAt(_now),
        MSXConsoleDateRange.custom(
            DateTime(2026, 7, 27), DateTime(2026, 10, 26)),
      );
    });

    test('近 30 天跨月按日回退；自定义无范围时与近 30 天相同', () {
      final marchFirst = DateTime(2026, 3, 1, 12);
      expect(
        MSXDashboardPeriod.last30Days.rangeAt(marchFirst),
        MSXConsoleDateRange.custom(DateTime(2026, 1, 31), DateTime(2026, 3, 1)),
      );
      expect(
        MSXDashboardPeriod.custom.rangeAt(_now),
        MSXDashboardPeriod.last30Days.rangeAt(_now),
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

    test('自定义未传范围时退化为近 30 天', () async {
      final source = _ManualDataSource();
      final controller =
          MSXConsoleDashboardController(dataSource: source, now: () => _now);
      // 不 await：只断言周期与请求范围，汇总结果由手动 Completer 控制
      controller.selectPeriod(MSXDashboardPeriod.custom);
      expect(controller.period.value, MSXDashboardPeriod.custom);
      expect(
        controller.range.value,
        MSXConsoleDateRange.custom(
            DateTime(2026, 9, 27), DateTime(2026, 10, 26)),
      );
      expect(source.summaryRequests.single, controller.range.value);
      source.summaryCompleters.single.complete(_summary('30d'));
      await pumpEventQueue();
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

    test('趋势加载失败时保留上一份曲线', () async {
      final source = _ManualDataSource()..manualTrend = true;
      final controller =
          MSXConsoleDashboardController(dataSource: source, now: () => _now);
      final first = controller.changeTrendDays(MSXDashboardTrendKind.fee, 7);
      source.trendCompleters.single.complete(_feeTrend(7));
      await first;
      final kept = controller.trends[MSXDashboardTrendKind.fee]!;

      final second = controller.loadTrend(MSXDashboardTrendKind.fee);
      source.trendCompleters[1].completeError(StateError('network'));
      await second;

      expect(controller.trends[MSXDashboardTrendKind.fee], same(kept));
      expect(kept.dates.length, 7);
    });

    test('快速切换趋势天数时只保留最后一次曲线', () async {
      final source = _ManualDataSource()..manualTrend = true;
      final controller =
          MSXConsoleDashboardController(dataSource: source, now: () => _now);
      controller.changeTrendDays(MSXDashboardTrendKind.fee, 7);
      controller.changeTrendDays(MSXDashboardTrendKind.fee, 30);
      source.trendCompleters[1].complete(_feeTrend(30));
      source.trendCompleters[0].complete(_feeTrend(7));
      await pumpEventQueue();

      expect(controller.trendDays[MSXDashboardTrendKind.fee], 30);
      expect(controller.trends[MSXDashboardTrendKind.fee]!.dates.length, 30);
      expect(controller.trends[MSXDashboardTrendKind.fee]!.totals.first, '30');
    });

    test('onClose 后迟到的汇总结果不写入', () async {
      final source = _ManualDataSource();
      final controller =
          MSXConsoleDashboardController(dataSource: source, now: () => _now);
      final pending = controller.loadSummary();
      controller.onClose();
      source.summaryCompleters.single.complete(_summary('late'));
      await pending;

      expect(controller.summary.value, isNull);
      expect(controller.status.value, MSXConsoleLoadStatus.loading);
    });
  });
}
