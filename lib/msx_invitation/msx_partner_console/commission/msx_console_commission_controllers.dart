import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_export.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_console_data_sources.dart';

/// 合约 / 现货佣金页：总佣金概览 + 可筛选分页的佣金详情 + 导出。
class MSXConsoleCommissionController extends MSXConsoleListController<
    MSXCommissionRecord, MSXConsoleKeywordFilter> {
  MSXConsoleCommissionController({
    required this.market,
    MSXConsoleCommissionDataSource? dataSource,
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? MSXConsoleDataSources.commission(),
        super(
            defaultFilter: const MSXConsoleKeywordFilter(), autoLoad: autoLoad);

  final MSXCommissionMarket market;
  final MSXConsoleCommissionDataSource _dataSource;

  final RxList<MSXCommissionOverviewRow> overview =
      <MSXCommissionOverviewRow>[].obs;
  final Rx<MSXConsoleLoadStatus> overviewStatus =
      MSXConsoleLoadStatus.loading.obs;
  final MSXConsoleExporter exporter = MSXConsoleExporter();

  @override
  void onInit() {
    super.onInit();
    if (autoLoad) {
      loadOverview();
    }
  }

  @override
  Future<MSXConsolePage<MSXCommissionRecord>> fetchPage(
    MSXConsoleKeywordFilter filter,
    MSXConsolePageRequest request,
  ) {
    return _dataSource.fetchRecords(market, filter, request);
  }

  /// 概览不随筛选条件变化，只在进入页面和下拉刷新时加载。
  Future<void> loadOverview() async {
    if (overview.isEmpty) {
      overviewStatus.value = MSXConsoleLoadStatus.loading;
    }
    try {
      final rows = await _dataSource.fetchOverview(market);
      if (isClosed) {
        return;
      }
      overview.assignAll(rows);
      overviewStatus.value = MSXConsoleLoadStatus.fromCount(rows.length);
    } catch (error) {
      logger.e('partner console commission overview failed: '
          'market=${market.name}, errorType=${error.runtimeType}');
      if (!isClosed && overview.isEmpty) {
        overviewStatus.value = MSXConsoleLoadStatus.error;
      }
    }
  }

  Future<void> refreshAll() => Future.wait([loadOverview(), refreshList()]);

  /// 导出当前筛选条件下的佣金详情，返回 xlsx 文件内容
  Future<Uint8List> exportRecords() =>
      _dataSource.exportRecords(market, filter.value);
}

/// 发放记录：时间 + 类型筛选的分页列表。
class MSXConsolePayoutController
    extends MSXConsoleListController<MSXPayoutRecord, MSXPayoutFilter> {
  MSXConsolePayoutController({
    MSXConsoleCommissionDataSource? dataSource,
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? MSXConsoleDataSources.commission(),
        super(defaultFilter: const MSXPayoutFilter(), autoLoad: autoLoad);

  final MSXConsoleCommissionDataSource _dataSource;

  /// 筛选卡片上编辑中的条件，点「搜索」后才生效
  late final Rx<MSXPayoutFilter> draft = Rx<MSXPayoutFilter>(defaultFilter);

  @override
  Future<MSXConsolePage<MSXPayoutRecord>> fetchPage(
    MSXPayoutFilter filter,
    MSXConsolePageRequest request,
  ) {
    return _dataSource.fetchPayouts(filter, request);
  }

  Future<void> search() => applyFilter(draft.value);

  Future<void> resetDraft() {
    draft.value = defaultFilter;
    return resetFilter();
  }
}
