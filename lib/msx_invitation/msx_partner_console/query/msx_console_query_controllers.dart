import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_export.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_console_data_sources.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';

MSXConsoleQueryDataSource _defaultSource() => MSXConsoleDataSources.query();

/// 筛选浮层的选项（用户、交易对）加载失败时返回空列表，浮层仍可打开并选择「全部」。
Future<List<T>> _options<T>(
    String action, Future<List<T>> Function() load) async {
  try {
    return await load();
  } catch (error) {
    logger.e('partner console $action failed: errorType=${error.runtimeType}');
    return <T>[];
  }
}

/// 数据查询 · 合约持仓：先选择用户，点「搜索」后查询该用户的持仓；不选用户时查询全部。
class MSXConsolePositionController
    extends MSXConsoleListController<MSXPositionRow, MSXQueryUser?> {
  MSXConsolePositionController({
    MSXConsoleQueryDataSource? dataSource,
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? _defaultSource(),
        super(defaultFilter: null, autoLoad: autoLoad);

  final MSXConsoleQueryDataSource _dataSource;

  /// 选择用户浮层里选中、尚未搜索的用户
  final Rxn<MSXQueryUser> pendingUser = Rxn<MSXQueryUser>();

  Future<List<MSXQueryUser>> users(String keyword) =>
      _options('query users', () => _dataSource.fetchUsers(keyword));

  Future<void> search() => applyFilter(pendingUser.value);

  @override
  Future<MSXConsolePage<MSXPositionRow>> fetchPage(
    MSXQueryUser? filter,
    MSXConsolePageRequest request,
  ) =>
      _dataSource.fetchPositions(filter?.uid, request);
}

/// 数据查询 · 充提查询：充值 / 提现汇总 + 可筛选的记录列表，汇总跟随筛选条件。
class MSXConsoleTransferController
    extends MSXConsoleListController<MSXTransferRow, MSXTransferFilter> {
  MSXConsoleTransferController({
    MSXConsoleQueryDataSource? dataSource,
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? _defaultSource(),
        super(defaultFilter: const MSXTransferFilter(), autoLoad: autoLoad);

  final MSXConsoleQueryDataSource _dataSource;
  final Rxn<MSXTransferSummary> summary = Rxn<MSXTransferSummary>();
  final MSXConsoleRequestGuard _summaryGuard = MSXConsoleRequestGuard();

  @override
  Future<MSXConsolePage<MSXTransferRow>> fetchPage(
    MSXTransferFilter filter,
    MSXConsolePageRequest request,
  ) {
    if (request.isFirst) {
      _loadSummary(filter);
    }
    return _dataSource.fetchTransfers(filter, request);
  }

  /// 汇总与第一页一起刷新；快速切换条件时只保留最后一次结果。
  Future<void> _loadSummary(MSXTransferFilter filter) async {
    final id = _summaryGuard.next();
    try {
      final result = await _dataSource.fetchTransferSummary(filter);
      if (_summaryGuard.isLatest(id) && !isClosed) {
        summary.value = result;
      }
    } catch (error) {
      if (_summaryGuard.isLatest(id)) {
        logger.e('partner console transfer summary failed: '
            'errorType=${error.runtimeType}');
      }
    }
  }

  @override
  void onClose() {
    _summaryGuard.invalidate();
    super.onClose();
  }
}

/// 数据查询 · 资产查询：UID / 昵称 / 上级合伙人 / 用户类型筛选。
class MSXConsoleAssetController
    extends MSXConsoleListController<MSXAssetRow, MSXAssetFilter> {
  MSXConsoleAssetController({
    MSXConsoleQueryDataSource? dataSource,
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? _defaultSource(),
        super(defaultFilter: const MSXAssetFilter(), autoLoad: autoLoad);

  final MSXConsoleQueryDataSource _dataSource;
  final MSXConsoleExporter exporter = MSXConsoleExporter();

  Future<List<MSXQueryUser>> users(String keyword) =>
      _options('query users', () => _dataSource.fetchUsers(keyword));

  /// 导出当前筛选条件下的资产列表，返回 xlsx 文件内容
  Future<Uint8List> exportAssets() => _dataSource.exportAssets(filter.value);

  @override
  Future<MSXConsolePage<MSXAssetRow>> fetchPage(
    MSXAssetFilter filter,
    MSXConsolePageRequest request,
  ) =>
      _dataSource.fetchAssets(filter, request);
}

/// 数据查询 · 合约订单 / 现货订单：UID、交易类型、交易对、时间筛选。
class MSXConsoleOrderController
    extends MSXConsoleListController<MSXOrderRow, MSXOrderFilter> {
  MSXConsoleOrderController({
    required this.market,
    MSXConsoleQueryDataSource? dataSource,
    String initialKeyword = '',
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? _defaultSource(),
        super(
          defaultFilter: const MSXOrderFilter(),
          autoLoad: autoLoad,
        ) {
    if (initialKeyword.isNotEmpty) {
      filter.value = MSXOrderFilter(keyword: initialKeyword);
    }
  }

  final MSXOrderMarket market;
  final MSXConsoleQueryDataSource _dataSource;
  final MSXConsoleExporter exporter = MSXConsoleExporter();

  /// 与 Web 一致只有指定了 UID 才能导出成交
  bool get canExportOrders => filter.value.keyword.trim().isNotEmpty;

  /// 导出当前 UID 和筛选条件下的成交，返回 xlsx 文件内容
  Future<Uint8List> exportOrders() =>
      _dataSource.exportOrders(market, filter.value);

  Future<List<String>> symbols() =>
      _options('query symbols', () => _dataSource.fetchSymbols(market));

  Future<List<MSXQueryUser>> users(String keyword) =>
      _options('query users', () => _dataSource.fetchUsers(keyword));

  /// 从其他页面带入的 UID：替换关键词并重新查询，其余条件恢复默认。
  Future<void> applyKeyword(String keyword) =>
      applyFilter(MSXOrderFilter(keyword: keyword));

  @override
  Future<MSXConsolePage<MSXOrderRow>> fetchPage(
    MSXOrderFilter filter,
    MSXConsolePageRequest request,
  ) =>
      _dataSource.fetchOrders(market, filter, request);
}
