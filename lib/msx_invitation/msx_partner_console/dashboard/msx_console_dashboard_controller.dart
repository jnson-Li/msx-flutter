import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_console_data_sources.dart';

/// 数据看板 Controller：全局统计周期 + 汇总数据，以及四张趋势图各自的统计周期。
///
/// 汇总和每张趋势图分别使用请求序号守卫，快速切换周期时只保留最后一次请求的结果。
class MSXConsoleDashboardController extends GetxController {
  MSXConsoleDashboardController({
    MSXConsoleDashboardDataSource? dataSource,
    DateTime Function()? now,
  })  : _dataSource = dataSource ?? MSXConsoleDataSources.dashboard(),
        _now = now ?? DateTime.now {
    range = MSXDashboardPeriod.last30Days.rangeAt(_now()).obs;
  }

  final MSXConsoleDashboardDataSource _dataSource;
  final DateTime Function() _now;

  /// 趋势图可选的统计周期天数
  static const trendPeriods = [7, 30, 90];

  final Rx<MSXDashboardPeriod> period = MSXDashboardPeriod.last30Days.obs;
  late final Rx<MSXConsoleDateRange> range;
  final Rx<MSXConsoleLoadStatus> status = MSXConsoleLoadStatus.loading.obs;
  final Rxn<MSXDashboardSummary> summary = Rxn<MSXDashboardSummary>();

  final RxMap<MSXDashboardTrendKind, int> trendDays = {
    for (final kind in MSXDashboardTrendKind.values) kind: 30,
  }.obs;
  final RxMap<MSXDashboardTrendKind, MSXDashboardTrend> trends =
      <MSXDashboardTrendKind, MSXDashboardTrend>{}.obs;

  final MSXConsoleRequestGuard _summaryGuard = MSXConsoleRequestGuard();
  final Map<MSXDashboardTrendKind, MSXConsoleRequestGuard> _trendGuards = {
    for (final kind in MSXDashboardTrendKind.values)
      kind: MSXConsoleRequestGuard(),
  };

  @override
  void onInit() {
    super.onInit();
    loadSummary();
    for (final kind in MSXDashboardTrendKind.values) {
      loadTrend(kind);
    }
  }

  @override
  void onClose() {
    _summaryGuard.invalidate();
    for (final guard in _trendGuards.values) {
      guard.invalidate();
    }
    super.onClose();
  }

  /// 切换快捷周期；自定义周期需同时传入用户选择的 [customRange]。
  Future<void> selectPeriod(
    MSXDashboardPeriod next, {
    MSXConsoleDateRange? customRange,
  }) {
    period.value = next;
    range.value = next == MSXDashboardPeriod.custom && customRange != null
        ? customRange
        : next.rangeAt(_now());
    return loadSummary();
  }

  /// 加载汇总数据；已有数据时刷新期间保留旧数据，失败也不清空已展示内容。
  Future<void> loadSummary() async {
    final id = _summaryGuard.next();
    if (summary.value == null) {
      status.value = MSXConsoleLoadStatus.loading;
    }
    try {
      final result = await _dataSource.fetchSummary(range.value);
      if (!_summaryGuard.isLatest(id)) {
        return;
      }
      summary.value = result;
      status.value = MSXConsoleLoadStatus.content;
    } catch (error) {
      if (!_summaryGuard.isLatest(id)) {
        return;
      }
      logger.e('partner console dashboard summary failed: '
          'errorType=${error.runtimeType}');
      if (summary.value == null) {
        status.value = MSXConsoleLoadStatus.error;
      }
    }
  }

  Future<void> changeTrendDays(MSXDashboardTrendKind kind, int days) {
    trendDays[kind] = days;
    return loadTrend(kind);
  }

  /// 加载单张趋势图；失败时保留上一次的曲线。
  Future<void> loadTrend(MSXDashboardTrendKind kind) async {
    final guard = _trendGuards[kind]!;
    final id = guard.next();
    try {
      final result = await _dataSource.fetchTrend(
        kind,
        trendDays[kind]!,
        now: _now(),
      );
      if (guard.isLatest(id)) {
        trends[kind] = result;
      }
    } catch (error) {
      if (guard.isLatest(id)) {
        logger.e('partner console dashboard trend failed: kind=${kind.name}, '
            'errorType=${error.runtimeType}');
      }
    }
  }
}
