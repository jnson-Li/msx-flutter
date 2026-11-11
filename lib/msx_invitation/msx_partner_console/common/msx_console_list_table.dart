import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_more_listener.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';

/// 把列表 Controller 的数据、状态和分页绑定到横滑表格。
///
/// 列表、状态和分页标记都在 Obx 内读取，任一变化只重建表格本身。
/// 外层有 [MSXConsoleLoadMoreListener] 时，数据更新后检查是否需要继续加载以铺满列表。
class MSXConsoleListTable<T> extends StatelessWidget {
  const MSXConsoleListTable({
    super.key,
    required this.controller,
    required this.columns,
    this.fixedColumnCount = 0,
  });

  final MSXConsoleListController<T, dynamic> controller;
  final List<MSXConsoleTableColumn<T>> columns;
  final int fixedColumnCount;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final status = controller.status.value;
      final hasMore = controller.hasMore.value;
      final loadingMore = controller.loadingMore.value;
      final loadMoreFailed = controller.loadMoreFailed.value;
      if (status == MSXConsoleLoadStatus.content &&
          hasMore &&
          !loadingMore &&
          !loadMoreFailed) {
        MSXConsoleLoadMoreListener.checkAfterLayout(context);
      }
      return MSXConsoleScrollTable<T>(
        columns: columns,
        rows: controller.items.toList(),
        fixedColumnCount: fixedColumnCount,
        status: status,
        hasMore: hasMore,
        loadingMore: loadingMore,
        loadMoreFailed: loadMoreFailed,
        onLoadMore: controller.loadMore,
        onRetry: controller.refreshList,
      );
    });
  }
}
