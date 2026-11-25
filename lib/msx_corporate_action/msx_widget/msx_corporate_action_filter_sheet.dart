import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_selector.dart';

/// 公司行动筛选：事件类型。
enum MSXCorporateActionEventFilter {
  /// 全部
  all,

  /// 拆股
  split,

  /// 合股
  reverseSplit,

  /// 派息
  dividend,
}

/// 公司行动筛选：时间范围。
enum MSXCorporateActionTimeFilter {
  /// 全部
  all,

  /// 近 7 天
  last7Days,

  /// 近 30 天
  last30Days,

  /// 近 90 天
  last90Days,
}

/// 公司行动筛选条件。两个维度各自单选，默认都是「全部」。
class MSXCorporateActionFilter {
  const MSXCorporateActionFilter({
    this.event = MSXCorporateActionEventFilter.all,
    this.time = MSXCorporateActionTimeFilter.all,
  });

  final MSXCorporateActionEventFilter event;
  final MSXCorporateActionTimeFilter time;

  /// 是否已经偏离默认值（用于列表页筛选图标的高亮判断）。
  bool get isActive =>
      event != MSXCorporateActionEventFilter.all ||
      time != MSXCorporateActionTimeFilter.all;

  MSXCorporateActionFilter copyWith({
    MSXCorporateActionEventFilter? event,
    MSXCorporateActionTimeFilter? time,
  }) {
    return MSXCorporateActionFilter(
      event: event ?? this.event,
      time: time ?? this.time,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MSXCorporateActionFilter &&
      other.event == event &&
      other.time == time;

  @override
  int get hashCode => Object.hash(event, time);
}

/// 公司行动筛选弹层（Figma「筛选」Modal）：底部弹出，标题「筛选」+ 关闭，
/// 两个筛选分组（事件类型、时间范围）和底部「重置 / 确认」两个按钮。
///
/// 点击「确认」返回当前选择；点击「重置」只把弹层内的选择恢复为「全部」，
/// 不关闭弹层也不改变列表，直到再点「确认」；点击关闭或遮罩则放弃修改，返回 null。
Future<MSXCorporateActionFilter?> showMSXCorporateActionFilterSheet(
  BuildContext context, {
  required MSXCorporateActionFilter initial,
}) {
  final colors = context.cvColors();
  return showModalBottomSheet<MSXCorporateActionFilter>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: colors.bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => MSXCorporateActionFilterSheet(initial: initial),
  );
}

/// 筛选弹层内容，单独导出便于测试。
class MSXCorporateActionFilterSheet extends StatefulWidget {
  const MSXCorporateActionFilterSheet({super.key, required this.initial});

  final MSXCorporateActionFilter initial;

  static const closeKey = Key('corporate_action_filter_close');
  static const resetKey = Key('corporate_action_filter_reset');
  static const confirmKey = Key('corporate_action_filter_confirm');

  static Key eventKey(MSXCorporateActionEventFilter value) =>
      Key('corporate_action_filter_event_${value.name}');

  static Key timeKey(MSXCorporateActionTimeFilter value) =>
      Key('corporate_action_filter_time_${value.name}');

  /// 芯片高度：设计稿为 34；共享的 [MSXSelector] 只有 32/40/48 三档，没有 34，
  /// 所以这里单独实现芯片，不改共享组件。
  static const chipHeight = 34.0;

  @override
  State<MSXCorporateActionFilterSheet> createState() =>
      _MSXCorporateActionFilterSheetState();
}

class _MSXCorporateActionFilterSheetState
    extends State<MSXCorporateActionFilterSheet> {
  late MSXCorporateActionFilter _draft = widget.initial;

  String _eventLabel(BuildContext context, MSXCorporateActionEventFilter v) {
    final l10n = context.l10n();
    switch (v) {
      case MSXCorporateActionEventFilter.all:
        return l10n.all;
      case MSXCorporateActionEventFilter.split:
        return l10n.corporate_action_type_split;
      case MSXCorporateActionEventFilter.reverseSplit:
        return l10n.corporate_action_type_reverse_split;
      case MSXCorporateActionEventFilter.dividend:
        return l10n.corporate_action_filter_dividend;
    }
  }

  String _timeLabel(BuildContext context, MSXCorporateActionTimeFilter v) {
    final l10n = context.l10n();
    switch (v) {
      case MSXCorporateActionTimeFilter.all:
        return l10n.all;
      case MSXCorporateActionTimeFilter.last7Days:
        return l10n.last_seven_day;
      case MSXCorporateActionTimeFilter.last30Days:
        return l10n.last_month;
      case MSXCorporateActionTimeFilter.last90Days:
        return l10n.last_three_month;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    // 弹层：顶部圆角 12，背景 layerModel；内容依次是头部、两个筛选分组、底部按钮，
    // 最后由 SafeArea 补出底部 Home 指示条的空间。
    // 矮屏（小屏或横屏）下整体会超出可用高度：两个筛选分组放进 Flexible + 可滚动区域，
    // 头部和「重置 / 确认」按钮固定不动，因此确认按钮始终在屏幕内可点；
    // 高屏下内容放得下，Flexible 不会拉伸，布局与原来一致。
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, l10n.screen),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildGroup<MSXCorporateActionEventFilter>(
                      context,
                      title: l10n.corporate_action_filter_event_type,
                      values: MSXCorporateActionEventFilter.values,
                      selected: _draft.event,
                      labelOf: (v) => _eventLabel(context, v),
                      keyOf: MSXCorporateActionFilterSheet.eventKey,
                      onSelected: (v) =>
                          setState(() => _draft = _draft.copyWith(event: v)),
                    ),
                    // 两个分组之间间距 8（上一组自带 8 的底部内边距，这里再补 8 与设计稿一致）
                    const SizedBox(height: 8),
                    _buildGroup<MSXCorporateActionTimeFilter>(
                      context,
                      title: l10n.partner_console_time_range,
                      values: MSXCorporateActionTimeFilter.values,
                      selected: _draft.time,
                      labelOf: (v) => _timeLabel(context, v),
                      keyOf: MSXCorporateActionFilterSheet.timeKey,
                      onSelected: (v) =>
                          setState(() => _draft = _draft.copyWith(time: v)),
                    ),
                  ],
                ),
              ),
            ),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  /// 头部：18px 中粗标题 + 右侧 16 关闭图标；内边距 上 12 / 下 8 / 左右 16。
  Widget _buildHeader(BuildContext context, String title) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: colors.textFirst.s18W500.copyWith(height: 1.3),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            key: MSXCorporateActionFilterSheet.closeKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(),
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: SvgPicture.asset(
                'assets/images/icon/close.svg',
                width: 16,
                height: 16,
                colorFilter:
                    ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 一个筛选分组：14px 中粗标题（上 8 下 4，左右 16）+ 两列芯片，
  /// 每行左右 16、上下 4，芯片间距 8；整组底部再留 8。
  Widget _buildGroup<T>(
    BuildContext context, {
    required String title,
    required List<T> values,
    required T selected,
    required String Function(T) labelOf,
    required Key Function(T) keyOf,
    required ValueChanged<T> onSelected,
  }) {
    final colors = context.cvColors();
    final rows = <List<T>>[
      for (var i = 0; i < values.length; i += 2)
        values.sublist(i, i + 2 > values.length ? values.length : i + 2),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                title,
                style: colors.textFirst.s14W500.copyWith(height: 1.3),
              ),
            ),
          ),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  for (var i = 0; i < 2; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: i < row.length
                          ? _FilterChip(
                              key: keyOf(row[i]),
                              label: labelOf(row[i]),
                              selected: row[i] == selected,
                              onTap: () => onSelected(row[i]),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// 底部按钮：左右上下 16，两个按钮平分、间距 16、高 40、全圆角。
  /// 「重置」用 soft 底（secondary），「确认」用 primary。
  Widget _buildFooter(BuildContext context) {
    final l10n = context.l10n();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: MSXGeneralButton(
              key: MSXCorporateActionFilterSheet.resetKey,
              label: l10n.reset,
              style: MSXGeneralButtonStyle.secondary,
              size: MSXGeneralButtonSize.s40,
              expanded: true,
              onTap: () => setState(
                () => _draft = const MSXCorporateActionFilter(),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: MSXGeneralButton(
              key: MSXCorporateActionFilterSheet.confirmKey,
              label: l10n.confirm,
              style: MSXGeneralButtonStyle.primary,
              size: MSXGeneralButtonSize.s40,
              expanded: true,
              onTap: () => Navigator.of(context).pop(_draft),
            ),
          ),
        ],
      ),
    );
  }
}

/// 筛选芯片（Figma「PopupFilter/selector」里的 selector）：
/// 高 34、圆角 6、左右内边距 12，14px 常规字，文字居中；
/// 默认是输入框底色，选中时叠 1px 描边并在右上角显示 16×16 勾角标。
/// 颜色全部取自主题：底色 `bgInput`、描边 `borderInput`、文字 `textFirst`。
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final radius = BorderRadius.circular(6);
    // 向无障碍服务暴露选中状态：每组是单选，所以标记为互斥分组成员；
    // button + onTap 让读屏软件可以直接激活，文字标签由内部 Text 提供。
    // 用 container + 显式 label：把芯片内的文字并成同一个语义节点，
    // 否则标签会落在子节点上，读屏软件只会读到「按钮、未选中」而没有名称。
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: MSXCorporateActionFilterSheet.chipHeight,
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: radius,
                      border: selected
                          ? Border.all(color: colors.borderInput, width: 1)
                          : null,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Center(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: colors.textFirst.s14W400.copyWith(height: 1.3),
                        ),
                      ),
                    ),
                  ),
                ),
                // 选中角标：复用 Selector 的角标绘制器，贴右上角并盖住 1px 描边
                if (selected)
                  Positioned(
                    top: -1,
                    right: -1,
                    width: 16,
                    height: 16,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: MSXSelectorCheckPainter(
                          badgeColor: colors.textFirst,
                          checkColor: colors.bgInput,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
