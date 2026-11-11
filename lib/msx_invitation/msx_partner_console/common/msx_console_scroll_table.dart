import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_tip.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// 表格列定义。[text] 与 [builder] 二选一，[builder] 优先。
class MSXConsoleTableColumn<T> {
  const MSXConsoleTableColumn({
    required this.title,
    required this.width,
    this.text,
    this.builder,
    this.onTap,
    this.tip,
  });

  final String title;

  /// 列说明；非空时表头标题右侧展示说明图标，点击弹出说明
  final String? tip;

  /// 设计稿中的列宽；可视宽度富余时按比例拉伸
  final double width;

  /// 单元格文案，传入的值应已格式化完成
  final String Function(T row)? text;
  final Widget Function(BuildContext context, T row)? builder;

  /// 单元格点击，例如「查看订单」
  final ValueChanged<T>? onTap;
}

/// 后台横滑表格：表头 32 高、数据行 56 高，可固定左侧若干列，其余列横向滚动。
///
/// 同时负责加载中、空数据、加载失败和底部分页状态的展示，
/// 列表数据和分页状态由页面 Controller 提供；下一页由外层列表触底时自动加载。
class MSXConsoleScrollTable<T> extends StatelessWidget {
  const MSXConsoleScrollTable({
    super.key,
    required this.columns,
    required this.rows,
    this.fixedColumnCount = 0,
    this.status = MSXConsoleLoadStatus.content,
    this.hasMore = false,
    this.loadingMore = false,
    this.loadMoreFailed = false,
    this.onLoadMore,
    this.onRetry,
  });

  final List<MSXConsoleTableColumn<T>> columns;
  final List<T> rows;

  /// 左侧固定不随横向滚动的列数
  final int fixedColumnCount;
  final MSXConsoleLoadStatus status;
  final bool hasMore;
  final bool loadingMore;

  /// 上一次加载下一页失败，底部展示重试
  final bool loadMoreFailed;

  /// 加载下一页失败后点击重试
  final VoidCallback? onLoadMore;
  final VoidCallback? onRetry;

  static const headerHeight = 32.0;
  static const rowHeight = 56.0;

  static const scrollAreaKey = Key('partner_console_table_scroll');
  static const loadingKey = Key('partner_console_table_loading');
  static const emptyKey = Key('partner_console_table_empty');
  static const errorKey = Key('partner_console_table_error');
  static const retryKey = Key('partner_console_table_retry');
  static const loadMoreKey = Key('partner_console_table_load_more');
  static const loadMoreRetryKey = Key('partner_console_table_load_more_retry');

  static Key cellKey(int row, int column) =>
      Key('partner_console_table_cell_${row}_$column');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.layerModel,
            border: Border.all(
              color: colors.borderDefault,
              width: MSXUIConstants.px_1,
            ),
            borderRadius: BorderRadius.circular(MSXUIConstants.radius12),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _columnsArea(context, constraints.maxWidth),
                if (status != MSXConsoleLoadStatus.content)
                  _statusBody(context),
              ],
            ),
          ),
        ),
        if (status == MSXConsoleLoadStatus.content &&
            hasMore &&
            (loadingMore || loadMoreFailed))
          _loadMoreFooter(context),
      ],
    );
  }

  /// 表头和数据行：固定列在左，其余列放在横向滚动区；总宽度不足时按比例拉伸列宽。
  Widget _columnsArea(BuildContext context, double maxWidth) {
    final fixedCount = fixedColumnCount.clamp(0, columns.length);
    final fixed = columns.sublist(0, fixedCount);
    final scrolled = columns.sublist(fixedCount);
    final fixedWidth = fixed.fold<double>(0, (sum, c) => sum + c.width);
    final scrolledWidth = scrolled.fold<double>(0, (sum, c) => sum + c.width);
    final available = maxWidth - fixedWidth;
    final scale = scrolledWidth > 0 && available > scrolledWidth
        ? available / scrolledWidth
        : 1.0;
    final visibleRows = status == MSXConsoleLoadStatus.content ? rows : <T>[];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fixed.isNotEmpty) _columnGroup(context, fixed, visibleRows, 0, 1.0),
        Expanded(
          child: SingleChildScrollView(
            key: scrollAreaKey,
            scrollDirection: Axis.horizontal,
            child:
                _columnGroup(context, scrolled, visibleRows, fixedCount, scale),
          ),
        ),
      ],
    );
  }

  Widget _columnGroup(
    BuildContext context,
    List<MSXConsoleTableColumn<T>> group,
    List<T> visibleRows,
    int columnOffset,
    double scale,
  ) {
    final colors = context.cvColors();
    final width = group.fold<double>(0, (sum, c) => sum + c.width * scale);
    final divider = Container(
      width: width,
      height: MSXUIConstants.px_1,
      color: colors.borderSubtle,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final column in group)
              _HeaderCell(
                title: column.title,
                tip: column.tip,
                width: column.width * scale,
              ),
          ],
        ),
        divider,
        for (var r = 0; r < visibleRows.length; r++) ...[
          Row(
            children: [
              for (var c = 0; c < group.length; c++)
                _BodyCell<T>(
                  key: cellKey(r, columnOffset + c),
                  column: group[c],
                  row: visibleRows[r],
                  width: group[c].width * scale,
                ),
            ],
          ),
          if (r < visibleRows.length - 1) divider,
        ],
      ],
    );
  }

  /// 非内容状态：加载中、空数据、失败可重试
  Widget _statusBody(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    switch (status) {
      case MSXConsoleLoadStatus.loading:
        return const SizedBox(
          key: loadingKey,
          height: 120,
          child: Center(
            child: SizedBox(
              width: MSXUIConstants.px_24,
              height: MSXUIConstants.px_24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      case MSXConsoleLoadStatus.empty:
        return const MSXEmptyDataWidget(
          key: emptyKey,
          top: MSXUIConstants.spacing32,
          bottom: MSXUIConstants.spacing32,
        );
      case MSXConsoleLoadStatus.error:
        return Padding(
          key: errorKey,
          padding:
              const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing32),
          child: Column(
            children: [
              Text(
                l10n.partner_console_load_failed,
                style: colors.textSecond.s14W400.copyWith(height: 1.3),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: MSXUIConstants.spacing8),
                GestureDetector(
                  key: retryKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: onRetry,
                  child: Text(
                    l10n.auth_retry,
                    style: colors.textFirst.s14W500.copyWith(height: 1.3),
                  ),
                ),
              ],
            ],
          ),
        );
      case MSXConsoleLoadStatus.content:
        return const SizedBox.shrink();
    }
  }

  /// 表格底部分页状态：加载下一页时转圈；失败时展示「加载失败 重试」，点击重新请求。
  /// 两种状态同高，切换时列表高度不跳动。
  Widget _loadMoreFooter(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    if (loadingMore) {
      return const SizedBox(
        key: loadMoreKey,
        height: MSXUIConstants.px_40,
        child: Center(
          child: SizedBox(
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return GestureDetector(
      key: loadMoreRetryKey,
      behavior: HitTestBehavior.opaque,
      onTap: onLoadMore,
      child: SizedBox(
        height: MSXUIConstants.px_40,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l10n.partner_console_load_failed,
              style: colors.textSecond.s14W400.copyWith(height: 1.3),
            ),
            const SizedBox(width: MSXUIConstants.spacing4),
            Text(
              l10n.auth_retry,
              style: colors.textFirst.s14W500.copyWith(height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell({required this.title, required this.width, this.tip});

  final String title;
  final String? tip;
  final double width;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.cvColors().textSecond.s12W400.copyWith(height: 1.3),
    );
    return Container(
      width: width,
      height: MSXConsoleScrollTable.headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing16),
      alignment: Alignment.centerLeft,
      child: tip == null
          ? text
          : Row(
              children: [
                Flexible(child: text),
                MSXConsoleInfoIcon(title: title, content: tip!),
              ],
            ),
    );
  }
}

class _BodyCell<T> extends StatelessWidget {
  const _BodyCell({
    super.key,
    required this.column,
    required this.row,
    required this.width,
  });

  final MSXConsoleTableColumn<T> column;
  final T row;
  final double width;

  @override
  Widget build(BuildContext context) {
    final content = column.builder?.call(context, row) ??
        Text(
          column.text?.call(row) ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.cvColors().textFirst.s14W400.copyWith(height: 1.3),
        );
    final cell = Container(
      width: width,
      height: MSXConsoleScrollTable.rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing16),
      alignment: Alignment.centerLeft,
      child: content,
    );
    if (column.onTap == null) {
      return cell;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => column.onTap!(row),
      child: cell,
    );
  }
}
