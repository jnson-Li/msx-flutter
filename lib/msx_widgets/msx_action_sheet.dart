import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

/// ActionSheet 选项语义，对应设计稿 Status
enum MSXActionSheetItemType {
  /// 普通动作，主文字色
  action,

  /// 危险动作，错误色；规范要求放在取消按钮前一项
  delete,
}

/// ActionSheet 单条动作配置
class MSXActionSheetItem {
  const MSXActionSheetItem({
    required this.label,
    this.type = MSXActionSheetItemType.action,
    this.enabled = true,
    this.showBadge = false,
    this.onTap,
  });

  /// 选项文案，只展示一行，超出截断
  final String label;

  /// 普通动作或删除动作
  final MSXActionSheetItemType type;

  /// 是否可点；false 时使用禁用色且不响应点击
  final bool enabled;

  /// 是否在文案右上角展示 6px 红点徽标
  final bool showBadge;

  /// 点击回调，禁用时不会触发
  final VoidCallback? onTap;
}

/// 由 type / enabled / pressed 推导出的选项颜色，供渲染与单测共用
class MSXActionSheetItemVisual {
  const MSXActionSheetItemVisual({
    required this.textColor,
    required this.background,
  });

  final Color textColor;
  final Color background;

  /// 按设计稿组合 Action / Delete / Disabled / Pressed
  static MSXActionSheetItemVisual resolve({
    required MSXColors colors,
    required MSXActionSheetItemType type,
    required bool enabled,
    required bool pressed,
  }) {
    final Color textColor;
    if (!enabled) {
      textColor = colors.textDisable;
    } else if (type == MSXActionSheetItemType.delete) {
      textColor = colors.textError;
    } else {
      textColor = colors.textFirst;
    }

    return MSXActionSheetItemVisual(
      textColor: textColor,
      background: pressed ? colors.cellClick : Colors.transparent,
    );
  }
}

/// 弹出设计系统 ActionSheet
///
/// [title] 与 [description] 均为空时是 Action 类型；
/// 仅 [title] 时是 Title 类型；两者都有时是 Title + Description。
Future<void> showMSXActionSheet(
  BuildContext context, {
  String? title,
  String? description,
  required List<MSXActionSheetItem> actions,
  String? cancelText,
  bool showCancel = true,
  VoidCallback? onCancel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    builder: (sheetContext) {
      return MSXActionSheet(
        title: title,
        description: description,
        showCancel: showCancel,
        cancelText: cancelText,
        onCancel: () {
          Navigator.of(sheetContext).pop();
          onCancel?.call();
        },
        actions: [
          for (final item in actions)
            MSXActionSheetItem(
              label: item.label,
              type: item.type,
              enabled: item.enabled,
              showBadge: item.showBadge,
              onTap: () {
                Navigator.of(sheetContext).pop();
                item.onTap?.call();
              },
            ),
        ],
      );
    },
  );
}

/// 设计系统 ActionSheet 动作面板，还原 Figma MSX ActionSheets
///
/// 面板顶部圆角 12，背景使用弹层 token。选项高 56；标题最多两行，
/// 选项只支持一行。取消按钮与列表之间用 1px 分割线隔开。
class MSXActionSheet extends StatelessWidget {
  const MSXActionSheet({
    super.key,
    this.title,
    this.description,
    required this.actions,
    this.cancelText,
    this.showCancel = true,
    this.onCancel,
  });

  /// 标题。无描述时用 14 Medium；有描述时用 16 Medium
  final String? title;

  /// 描述，12 Regular / 三级文字色，最多两行
  final String? description;

  /// 动作列表，危险操作应按规范放在倒数第二项
  final List<MSXActionSheetItem> actions;

  /// 取消按钮文案，空时使用本地化 cancel
  final String? cancelText;

  /// 是否展示取消按钮
  final bool showCancel;

  /// 点击取消；由 [showMSXActionSheet] 负责关闭弹层
  final VoidCallback? onCancel;

  bool get _hasTitle => title != null && title!.isNotEmpty;

  bool get _hasDescription => description != null && description!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MSXUIConstants.radius12),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: MSXUIConstants.spacing12),
            if (_hasTitle) _header(context, colors),
            for (final item in actions) MSXActionSheetItemButton(item: item),
            if (showCancel) ...[
              MSXCommonDividerLine(
                color: colors.borderSubtle,
                lineHeight: MSXUIConstants.px_1,
              ),
              _CancelButton(
                text: cancelText ?? context.l10n().cancel,
                onTap: onCancel,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 标题区：仅标题 14 Medium；标题+描述时标题 16 Medium、描述 12 Regular
  Widget _header(BuildContext context, MSXColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.spacing16,
        vertical: MSXUIConstants.spacing12,
      ),
      child: Column(
        children: [
          Text(
            title!,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: (_hasDescription
                    ? colors.textFirst.s16W500
                    : colors.textFirst.s14W500)
                .copyWith(height: 1.3),
          ),
          if (_hasDescription) ...[
            const SizedBox(height: MSXUIConstants.spacing4),
            Text(
              description!,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: colors.textThird.s12W400.copyWith(height: 1.3),
            ),
          ],
        ],
      ),
    );
  }
}

/// 单条动作行：高 56，水平 16 内边距，整行是点击热区
class MSXActionSheetItemButton extends StatefulWidget {
  const MSXActionSheetItemButton({
    super.key,
    required this.item,
    this.forcePressed = false,
  });

  final MSXActionSheetItem item;

  /// 展示页预览 Pressed 外观，不改变真实点击逻辑
  final bool forcePressed;

  @override
  State<MSXActionSheetItemButton> createState() =>
      _MSXActionSheetItemButtonState();
}

class _MSXActionSheetItemButtonState extends State<MSXActionSheetItemButton> {
  bool _pressed = false;

  bool get _showPressed => widget.forcePressed || _pressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final item = widget.item;
    final visual = MSXActionSheetItemVisual.resolve(
      colors: colors,
      type: item.type,
      enabled: item.enabled,
      pressed: _showPressed,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: item.enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: item.enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: item.enabled ? () => setState(() => _pressed = false) : null,
      onTap: item.enabled ? item.onTap : null,
      child: ColoredBox(
        color: visual.background,
        child: SizedBox(
          width: double.infinity,
          height: MSXUIConstants.px_56,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MSXUIConstants.spacing16,
            ),
            child: Center(
              child: item.showBadge
                  ? _labelWithBadge(visual, colors)
                  : _label(visual),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(MSXActionSheetItemVisual visual) {
    return Text(
      widget.item.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: visual.textColor.s16W500.copyWith(height: 1.3),
    );
  }

  /// 文案右上角贴 6px 红点，对应设计稿 Action + Badge
  Widget _labelWithBadge(MSXActionSheetItemVisual visual, MSXColors colors) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_1_5),
          child: Text(
            widget.item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: visual.textColor.s16W500.copyWith(height: 1.3),
          ),
        ),
        Container(
          width: MSXUIConstants.px_6,
          height: MSXUIConstants.px_6,
          decoration: BoxDecoration(
            color: colors.textError,
            shape: BoxShape.circle,
            border: Border.all(
              color: colors.textInverseMain,
              width: MSXUIConstants.px_1,
            ),
          ),
        ),
      ],
    );
  }
}

/// 底栏取消：上下左右 16，16 Medium，与列表用分割线隔开
class _CancelButton extends StatefulWidget {
  const _CancelButton({
    required this.text,
    this.onTap,
  });

  final String text;
  final VoidCallback? onTap;

  @override
  State<_CancelButton> createState() => _CancelButtonState();
}

class _CancelButtonState extends State<_CancelButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: ColoredBox(
        color: _pressed ? colors.cellClick : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(MSXUIConstants.spacing16),
          child: Center(
            child: Text(
              widget.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: colors.textFirst.s16W500.copyWith(height: 1.3),
            ),
          ),
        ),
      ),
    );
  }
}
