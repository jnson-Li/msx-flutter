import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_bar.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_more_listener.dart';

/// 后台列表页的通用排布：可选头部、筛选条、左对齐的导出按钮和表格，
/// 支持下拉刷新，传入 [onLoadMore] 时滚动到底部附近自动加载下一页。
class MSXConsoleListPageLayout extends StatelessWidget {
  const MSXConsoleListPageLayout({
    super.key,
    required this.onRefresh,
    required this.table,
    this.onLoadMore,
    this.header,
    this.filterBar,
    this.exportButton,
  });

  final Future<void> Function() onRefresh;
  final Widget table;
  final VoidCallback? onLoadMore;

  /// 筛选条上方的内容，例如分段切换
  final Widget? header;
  final Widget? filterBar;
  final Widget? exportButton;

  @override
  Widget build(BuildContext context) {
    final list = _buildList();
    final refresher = MSXConsoleRefresh(onRefresh: onRefresh, child: list);
    return onLoadMore == null
        ? refresher
        : MSXConsoleLoadMoreListener(onLoadMore: onLoadMore!, child: refresher);
  }

  Widget _buildList() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing16),
      children: [
        if (header != null) ...[
          header!,
          const SizedBox(height: MSXUIConstants.spacing16),
        ],
        if (filterBar != null) ...[
          filterBar!,
          const SizedBox(height: MSXUIConstants.spacing16),
        ],
        if (exportButton != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MSXUIConstants.spacing16,
            ),
            child: Align(alignment: Alignment.centerLeft, child: exportButton),
          ),
          const SizedBox(height: MSXUIConstants.spacing16),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: MSXUIConstants.spacing16,
          ),
          child: table,
        ),
      ],
    );
  }
}

/// 筛选条件为 [MSXConsoleKeywordFilter] 的列表页筛选条：关键词搜索、时间范围、
/// 重置，以及打开「起止日期 + 关键词」筛选面板。
class MSXConsoleKeywordFilterBar extends StatelessWidget {
  const MSXConsoleKeywordFilterBar({
    super.key,
    required this.controller,
    required this.searchHint,
    required this.filterTitle,
    this.keywordLabel = 'UID',
    this.rangeTip,
  });

  final MSXConsoleListController<dynamic, MSXConsoleKeywordFilter> controller;
  final String searchHint;
  final String filterTitle;
  final String keywordLabel;

  /// 筛选面板中起止日期的说明
  final String? rangeTip;

  Future<void> _pickTime(BuildContext context) async {
    final range = await pickMSXConsoleDateRange(
      context,
      current: controller.filter.value.range,
    );
    if (range != null) {
      controller.applyFilter(controller.filter.value.copyWith(range: range));
    }
  }

  Future<void> _openFilter(BuildContext context) async {
    final next = await showMSXConsoleKeywordFilterSheet(
      context,
      title: filterTitle,
      initial: controller.filter.value,
      keywordLabel: keywordLabel,
      keywordHint: searchHint,
      rangeTip: rangeTip,
    );
    if (next != null) {
      controller.applyFilter(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return Obx(() {
      final filter = controller.filter.value;
      return MSXConsoleFilterBar(
        searchHint: searchHint,
        keyword: filter.keyword,
        onSearch: (keyword) =>
            controller.applyFilter(filter.copyWith(keyword: keyword)),
        timeLabel: filter.range.label(l10n),
        onTimeTap: () => _pickTime(context),
        onReset: controller.resetFilter,
        onFilter: () => _openFilter(context),
      );
    });
  }
}
