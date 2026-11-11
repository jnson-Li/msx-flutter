import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_tip.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 后台分区卡片：1px 描边、12 圆角、12 内边距，标题行 + 内容区，内容之间间距 12。
class MSXConsoleSectionCard extends StatelessWidget {
  const MSXConsoleSectionCard({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    this.tip,
    required this.child,
    this.margin = const EdgeInsets.symmetric(
      horizontal: MSXUIConstants.spacing16,
    ),
  });

  /// 16 Medium 标题；为空时不展示标题行
  final String? title;

  /// 标题说明；非空时标题右侧展示说明图标，点击弹出说明
  final String? tip;

  /// 标题下方 12 号三级色说明，例如数据刷新频率
  final String? subtitle;

  /// 标题行右侧的操作区，例如刷新、更多按钮
  final Widget? trailing;

  final Widget child;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final hasHeader = title != null || trailing != null;
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(MSXUIConstants.spacing12),
      decoration: BoxDecoration(
        border: Border.all(
          color: colors.borderDefault,
          width: MSXUIConstants.px_1,
        ),
        borderRadius: BorderRadius.circular(MSXUIConstants.radius12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasHeader)
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title ?? '',
                          style: colors.textFirst.s16W500.copyWith(height: 1.3),
                        ),
                      ),
                      if (tip != null)
                        MSXConsoleInfoIcon(title: title ?? '', content: tip!),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          if (subtitle != null) ...[
            const SizedBox(height: MSXUIConstants.spacing4),
            Text(
              subtitle!,
              style: colors.textThird.s12W400.copyWith(height: 1.3),
            ),
          ],
          if (hasHeader || subtitle != null)
            const SizedBox(height: MSXUIConstants.spacing12),
          child,
        ],
      ),
    );
  }
}

/// 数据指标卡：12 号三级色标签（可带说明图标）+ 20 号半粗数值。
class MSXConsoleMetricCard extends StatelessWidget {
  const MSXConsoleMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.onInfoTap,
    this.tip,
  });

  final String label;

  /// 指标说明；非空时点击说明图标弹出说明，标题为 [label]
  final String? tip;

  /// 已格式化好的展示值，组件不做任何数值计算
  final String value;
  final Color? valueColor;

  /// 非空时在标签右侧展示 12 号说明图标
  final VoidCallback? onInfoTap;

  static const infoIcon = 'assets/images/icon/circle_outline_info.svg';
  static const infoKey = Key('partner_console_metric_info');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Container(
      padding: const EdgeInsets.all(MSXUIConstants.spacing12),
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标签行：说明图标紧跟在标签文字右侧，标签过长时文字换行，图标不会被挤出
          Row(
            children: [
              Flexible(
                child: Text(
                  label,
                  style: colors.textThird.s12W400.copyWith(height: 1.3),
                ),
              ),
              if (onInfoTap != null || tip != null) ...[
                const SizedBox(width: MSXUIConstants.spacing4),
                GestureDetector(
                  key: infoKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: onInfoTap ??
                      () => showMSXConsoleTipSheet(
                            context,
                            title: label,
                            content: tip!,
                          ),
                  child: SvgPicture.asset(
                    infoIcon,
                    width: MSXUIConstants.px_12,
                    height: MSXUIConstants.px_12,
                    theme: SvgTheme(currentColor: colors.textThird),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: MSXUIConstants.spacing8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                (valueColor ?? colors.textFirst).s20W600.copyWith(height: 1.3),
          ),
        ],
      ),
    );
  }
}

/// 卡片标题右侧的小按钮：24 高浅灰胶囊、12 号中粗文字，例如「刷新」「更多」。
class MSXConsoleSmallButton extends StatelessWidget {
  const MSXConsoleSmallButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: MSXUIConstants.px_24,
        padding:
            const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.btnSoft,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
        ),
        child: Text(
          label,
          style: colors.textFirst.s12W500.copyWith(height: 1.3),
        ),
      ),
    );
  }
}

/// 页面顶部的两个并排按钮：左侧主按钮（如创建），右侧次按钮（如数据表现）。
class MSXConsoleActionRow extends StatelessWidget {
  const MSXConsoleActionRow({
    super.key,
    required this.primaryKey,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryKey,
    required this.secondaryLabel,
    required this.onSecondary,
  });

  final Key primaryKey;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final Key secondaryKey;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(MSXUIConstants.spacing16),
      child: Row(
        children: [
          Expanded(
            child: KeyedSubtree(
              key: primaryKey,
              child: MSXGeneralButton(
                label: primaryLabel,
                size: MSXGeneralButtonSize.s40,
                expanded: true,
                onTap: onPrimary,
              ),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing8),
          Expanded(
            child: KeyedSubtree(
              key: secondaryKey,
              child: MSXGeneralButton(
                label: secondaryLabel,
                style: MSXGeneralButtonStyle.secondary,
                size: MSXGeneralButtonSize.s40,
                expanded: true,
                onTap: onSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 分段切换：浅灰底，选中段为白底主文字色，两段等宽。
class MSXConsoleSegmented extends StatelessWidget {
  const MSXConsoleSegmented({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.suffixes = const {},
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// 按分段序号紧跟在文字右侧的附加组件，例如说明图标
  final Map<int, Widget> suffixes;

  static Key itemKey(int index) => Key('partner_console_segment_$index');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Container(
      height: MSXUIConstants.px_36,
      padding: const EdgeInsets.all(MSXUIConstants.spacing2),
      margin: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing16),
      decoration: BoxDecoration(
        color: colors.bgSecond,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                key: itemKey(i),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (i != selectedIndex) {
                    onChanged(i);
                  }
                },
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selectedIndex
                        ? colors.layerModel
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(MSXUIConstants.radius4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: (i == selectedIndex
                                  ? colors.textFirst
                                  : colors.textThird)
                              .s14W500
                              .copyWith(height: 1.3),
                        ),
                      ),
                      if (suffixes[i] != null) suffixes[i]!,
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 两列等宽网格，列间距与行间距都为 8；用于指标卡等双列布局。
class MSXConsoleTwoColumnGrid extends StatelessWidget {
  const MSXConsoleTwoColumnGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (i > 0) {
        rows.add(const SizedBox(height: MSXUIConstants.spacing8));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: children[i]),
              const SizedBox(width: MSXUIConstants.spacing8),
              Expanded(
                child: i + 1 < children.length
                    ? children[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }
}
