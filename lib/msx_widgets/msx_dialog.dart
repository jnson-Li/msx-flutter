import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// Dialog 类型，对应设计稿 Type
enum MSXDialogType {
  /// 无标题，正文使用主文字色
  noTitle,

  /// 标题 + 描述
  title,

  /// 64 状态图标 + 文案
  image,
}

/// 设计系统 Dialog 对话框，还原 Figma MSX Dialog
///
/// 只定义 312 宽的对话框卡片本身，不含遮罩和居中定位。
/// 默认 Type=Title、Close/Reminder/Checkbox/Scroll Bar 均为 False。
/// 页脚只维护一个主按钮，多按钮组合请使用 [MSXPromoDialog]。
class MSXDialog extends StatelessWidget {
  const MSXDialog({
    super.key,
    this.type = MSXDialogType.title,
    this.title,
    this.description,
    this.showClose = false,
    this.showReminder = false,
    this.reminderText,
    this.showCheckbox = false,
    this.checkboxLabel,
    this.checkboxValue = false,
    this.onCheckboxChanged,
    this.showScrollBar = false,
    this.confirmText,
    this.onConfirm,
    this.onClose,
    this.image,
  });

  /// 内容结构：无标题 / 标题 / 图标
  final MSXDialogType type;

  /// 标题。No Title 不展示；Image + Close 时也可为空
  final String? title;

  /// 描述。Title / Image 使用次级文字色，No Title 使用主文字色
  final String? description;

  /// 右上角 16 关闭图标
  final bool showClose;

  /// 是否展示说明提示条
  final bool showReminder;

  /// 说明提示文案，空时使用默认英文
  final String? reminderText;

  /// 是否展示底部复选框
  final bool showCheckbox;

  /// 复选框文案，空时使用 Label
  final String? checkboxLabel;

  /// 复选框选中态，由外部控制
  final bool checkboxValue;

  /// 复选框点击；为空时不可切换
  final ValueChanged<bool>? onCheckboxChanged;

  /// 长文案时启用可滚动区域，并展示 3×28 滚动条
  final bool showScrollBar;

  /// 主按钮文案，空时使用 Button
  final String? confirmText;

  /// 主按钮点击，不负责关闭弹层
  final VoidCallback? onConfirm;

  /// 关闭图标点击，不负责关闭弹层
  final VoidCallback? onClose;

  /// Image 类型自定义图标；为空时使用成功状态图标
  final Widget? image;

  static const closeButtonKey = Key('msx_dialog_close');
  static const confirmButtonKey = Key('msx_dialog_confirm');
  static const checkboxKey = Key('msx_dialog_checkbox');
  static const reminderKey = Key('msx_dialog_reminder');
  static const scrollBarKey = Key('msx_dialog_scrollbar');

  static const width = 312.0;

  bool get _hasTitle => title != null && title!.isNotEmpty;

  bool get _hasDescription => description != null && description!.isNotEmpty;

  bool get _showTitle {
    if (type == MSXDialogType.noTitle) {
      return false;
    }
    return _hasTitle;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.layerModel,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _contents(context, colors),
            _footer(context),
          ],
        ),
      ),
    );
  }

  /// 内容区：顶部 20，水平 16；Close=True 时区块间距 8、底 12，否则间距 20、底 16
  Widget _contents(BuildContext context, MSXColors colors) {
    final closeTight = showClose;
    final imageType = type == MSXDialogType.image;
    final contentGap = closeTight
        ? MSXUIConstants.spacing8
        : (imageType ? MSXUIConstants.spacing12 : MSXUIConstants.spacing20);
    final bottom = closeTight
        ? MSXUIConstants.spacing12
        : (imageType ? MSXUIConstants.spacing0 : MSXUIConstants.spacing16);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        imageType ? MSXUIConstants.spacing0 : MSXUIConstants.spacing16,
        MSXUIConstants.spacing20,
        imageType ? MSXUIConstants.spacing0 : MSXUIConstants.spacing16,
        bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showClose) ...[
            Padding(
              padding: imageType
                  ? const EdgeInsets.symmetric(
                      horizontal: MSXUIConstants.spacing16,
                    )
                  : EdgeInsets.zero,
              child: _closeRow(colors),
            ),
            SizedBox(height: contentGap),
          ],
          if (imageType) ...[
            image ?? _defaultSuccessImage(colors),
            SizedBox(height: contentGap),
          ],
          Padding(
            padding: imageType
                ? const EdgeInsets.fromLTRB(
                    MSXUIConstants.spacing16,
                    MSXUIConstants.spacing8,
                    MSXUIConstants.spacing16,
                    MSXUIConstants.spacing12,
                  )
                : EdgeInsets.zero,
            child: _textBlock(colors),
          ),
          if (showReminder) ...[
            SizedBox(height: contentGap),
            Padding(
              padding: imageType
                  ? const EdgeInsets.symmetric(
                      horizontal: MSXUIConstants.spacing16,
                    )
                  : EdgeInsets.zero,
              child: _reminder(colors),
            ),
          ],
          if (showCheckbox) ...[
            SizedBox(height: contentGap),
            Padding(
              padding: imageType
                  ? const EdgeInsets.symmetric(
                      horizontal: MSXUIConstants.spacing16,
                    )
                  : EdgeInsets.zero,
              child: _checkbox(colors),
            ),
          ],
        ],
      ),
    );
  }

  Widget _closeRow(MSXColors colors) {
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        key: closeButtonKey,
        behavior: HitTestBehavior.opaque,
        onTap: onClose,
        child: SizedBox(
          width: MSXUIConstants.px_16,
          height: MSXUIConstants.px_16,
          child: SvgPicture.asset(
            'assets/images/icon/close.svg',
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_16,
            theme: SvgTheme(currentColor: colors.textFirst),
          ),
        ),
      ),
    );
  }

  /// 标题 18 Medium；描述 14 Regular / 20 行高。Scroll Bar 时限制高度并显示 3×28 滑块
  Widget _textBlock(MSXColors colors) {
    final descColor =
        type == MSXDialogType.noTitle ? colors.textFirst : colors.textSecond;
    final titleDescGap = type == MSXDialogType.image
        ? MSXUIConstants.spacing4
        : MSXUIConstants.spacing8;
    final description = _description(descColor);

    return Column(
      children: [
        if (_showTitle)
          Text(
            title!,
            textAlign: TextAlign.center,
            style: colors.textFirst.s18W500.copyWith(height: 1.3),
          ),
        if (_showTitle && _hasDescription) SizedBox(height: titleDescGap),
        if (_hasDescription)
          showScrollBar
              ? _scrollableDescription(description, colors)
              : description,
      ],
    );
  }

  Widget _description(Color color) {
    return Text(
      description!,
      textAlign: TextAlign.center,
      style: color.s14W400.copyWith(height: 20 / 14),
    );
  }

  Widget _scrollableDescription(Widget description, MSXColors colors) {
    return SizedBox(
      height: MSXUIConstants.px_80,
      child: Stack(
        children: [
          SingleChildScrollView(child: description),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              key: scrollBarKey,
              width: MSXUIConstants.px_3,
              height: MSXUIConstants.px_28,
              decoration: BoxDecoration(
                color: colors.borderDefault,
                borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reminder(MSXColors colors) {
    return Container(
      key: reminderKey,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.spacing12,
        vertical: MSXUIConstants.spacing8,
      ),
      decoration: BoxDecoration(
        color: colors.layerCard,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_2),
            child: SizedBox(
              width: MSXUIConstants.px_16,
              height: MSXUIConstants.px_16,
              child: SvgPicture.asset(
                'assets/images/icon/circle_filled_info.svg',
                width: MSXUIConstants.px_16,
                height: MSXUIConstants.px_16,
                theme: SvgTheme(currentColor: colors.textFirst),
              ),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing8),
          Expanded(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: MSXUIConstants.px_2),
              child: Text(
                reminderText ?? 'This is a reminder message.',
                style: colors.textFirst.s12W400.copyWith(height: 1.3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 复选框：16 图标放进 20 高容器，与 14 Regular 文案间距 8
  Widget _checkbox(MSXColors colors) {
    final icon = checkboxValue
        ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
        : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon;
    return GestureDetector(
      key: checkboxKey,
      behavior: HitTestBehavior.opaque,
      onTap: onCheckboxChanged == null
          ? null
          : () => onCheckboxChanged!(!checkboxValue),
      child: Row(
        children: [
          SizedBox(
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_20,
            child: Center(
              child: SvgPicture.asset(
                icon,
                width: MSXUIConstants.px_16,
                height: MSXUIConstants.px_16,
                colorFilter: ColorFilter.mode(
                  checkboxValue ? colors.textFirst : colors.borderStrong,
                  BlendMode.srcATop,
                ),
              ),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing8),
          Text(
            checkboxLabel ?? 'Label',
            style: colors.textFirst.s14W400.copyWith(height: 1.3),
          ),
        ],
      ),
    );
  }

  Widget _footer(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(MSXUIConstants.spacing16),
      child: KeyedSubtree(
        key: confirmButtonKey,
        child: MSXGeneralButton(
          label: confirmText ?? 'Button',
          size: MSXGeneralButtonSize.s40,
          expanded: true,
          onTap: onConfirm,
        ),
      ),
    );
  }

  /// Image 类型默认成功图标：直接展示 64 实心成功图标
  Widget _defaultSuccessImage(MSXColors colors) {
    return SvgPicture.asset(
      'assets/images/icon/circle_filled_success.svg',
      width: MSXUIConstants.px_64,
      height: MSXUIConstants.px_64,
      theme: SvgTheme(currentColor: colors.textSuccess),
    );
  }

  /// Figma warning 64 状态图标：浅色外圈 #FFFAEB，暗色映射为 warning-disable #361B06。
  static Widget warningImage(BuildContext context) {
    final colors = context.cvColors();
    return SvgPicture.asset(
      ImagesStatusAsset.assetSvgWarning,
      width: MSXUIConstants.px_64,
      height: MSXUIConstants.px_64,
      fit: BoxFit.contain,
      colorMapper: _MSXWarningStatusColorMapper(
        halo: colors.bgOrange,
        fill: colors.textWarning,
        cutout: colors.colorWhite,
      ),
    );
  }
}

/// 把 warning 状态图标的浅色硬编码映射到当前主题
class _MSXWarningStatusColorMapper extends ColorMapper {
  const _MSXWarningStatusColorMapper({
    required this.halo,
    required this.fill,
    required this.cutout,
  });

  final Color halo;
  final Color fill;
  final Color cutout;

  static const _halo = 0xFFFFFAEB;
  static const _fill = 0xFFFDB022;
  static const _cutout = 0xFFFFFFFF;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    switch (color.toARGB32()) {
      case _halo:
        return halo;
      case _fill:
        return fill;
      case _cutout:
        return cutout;
      default:
        return color;
    }
  }
}

/// 弹出设计系统 Dialog，由 Overlay 提供遮罩、居中和点击关闭
Future<void> showMSXDialog(
  BuildContext context, {
  MSXDialogType type = MSXDialogType.title,
  String? title,
  String? description,
  bool showClose = false,
  bool showReminder = false,
  String? reminderText,
  bool showCheckbox = false,
  String? checkboxLabel,
  bool checkboxValue = false,
  ValueChanged<bool>? onCheckboxChanged,
  bool showScrollBar = false,
  String? confirmText,
  VoidCallback? onConfirm,
  VoidCallback? onClose,
  Widget? image,
  bool barrierDismissible = true,
}) {
  var checked = checkboxValue;
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: context.cvColors().bgMask,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, _, __) {
      return SafeArea(
        child: StatefulBuilder(
          builder: (context, setState) {
            return Center(
              child: MSXDialog(
                type: type,
                title: title,
                description: description,
                showClose: showClose,
                showReminder: showReminder,
                reminderText: reminderText,
                showCheckbox: showCheckbox,
                checkboxLabel: checkboxLabel,
                checkboxValue: checked,
                onCheckboxChanged: (value) {
                  setState(() => checked = value);
                  onCheckboxChanged?.call(value);
                },
                showScrollBar: showScrollBar,
                confirmText: confirmText ?? context.l10n().confirm,
                image: image,
                onConfirm: () {
                  Navigator.of(dialogContext).pop();
                  onConfirm?.call();
                },
                onClose: () {
                  Navigator.of(dialogContext).pop();
                  onClose?.call();
                },
              ),
            );
          },
        ),
      );
    },
  );
}

/// 运营/插画弹层，还原 Figma Modal
///
/// 卡片外下方 16 间距放置 24 关闭按钮。可选双按钮页脚。
class MSXPromoDialog extends StatelessWidget {
  const MSXPromoDialog({
    super.key,
    this.image,
    this.subtitle,
    this.title,
    this.titleSpans,
    this.showButtons = false,
    this.cancelText,
    this.confirmText,
    this.onCancel,
    this.onConfirm,
    this.onClose,
  });

  /// 140 插画；为空时使用浅色占位
  final Widget? image;

  /// 14 Regular 次级文案
  final String? subtitle;

  /// 24 Semibold 标题；[titleSpans] 优先
  final String? title;

  /// 带高亮的标题，例如金额使用品牌色
  final List<InlineSpan>? titleSpans;

  /// 是否展示次级 + 主按钮
  final bool showButtons;

  final String? cancelText;
  final String? confirmText;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;
  final VoidCallback? onClose;

  static const closeButtonKey = Key('msx_promo_dialog_close');
  static const width = 312.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.layerModel,
              borderRadius: BorderRadius.circular(MSXUIConstants.radius12),
            ),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    MSXUIConstants.spacing16,
                    MSXUIConstants.spacing20,
                    MSXUIConstants.spacing16,
                    showButtons
                        ? MSXUIConstants.spacing12
                        : MSXUIConstants.spacing24,
                  ),
                  child: Column(
                    children: [
                      image ?? _placeholder(colors),
                      const SizedBox(height: MSXUIConstants.spacing4),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Text(
                          subtitle!,
                          textAlign: TextAlign.center,
                          style:
                              colors.textSecond.s14W400.copyWith(height: 1.3),
                        ),
                      if (_hasTitle) ...[
                        const SizedBox(height: MSXUIConstants.spacing4),
                        _title(colors),
                      ],
                    ],
                  ),
                ),
                if (showButtons) _footer(),
              ],
            ),
          ),
          const SizedBox(height: MSXUIConstants.spacing16),
          GestureDetector(
            key: closeButtonKey,
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: SizedBox(
              width: MSXUIConstants.px_24,
              height: MSXUIConstants.px_24,
              child: SvgPicture.asset(
                'assets/images/icon/circle_filled_error.svg',
                width: MSXUIConstants.px_24,
                height: MSXUIConstants.px_24,
                theme: SvgTheme(currentColor: colors.colorWhite),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool get _hasTitle =>
      (title != null && title!.isNotEmpty) ||
      (titleSpans != null && titleSpans!.isNotEmpty);

  Widget _title(MSXColors colors) {
    final style = colors.textFirst.s24W600.copyWith(height: 1.3);
    if (titleSpans != null && titleSpans!.isNotEmpty) {
      return Text.rich(
        TextSpan(style: style, children: titleSpans),
        textAlign: TextAlign.center,
      );
    }
    return Text(title!, textAlign: TextAlign.center, style: style);
  }

  Widget _placeholder(MSXColors colors) {
    return ColoredBox(
      color: colors.bgRed,
      child: const SizedBox(
        width: MSXUIConstants.px_140,
        height: MSXUIConstants.px_140,
      ),
    );
  }

  Widget _footer() {
    return Padding(
      padding: const EdgeInsets.all(MSXUIConstants.spacing16),
      child: Row(
        children: [
          Expanded(
            child: MSXGeneralButton(
              label: cancelText ?? 'Button',
              style: MSXGeneralButtonStyle.secondary,
              size: MSXGeneralButtonSize.s40,
              expanded: true,
              onTap: onCancel,
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing8),
          Expanded(
            child: MSXGeneralButton(
              label: confirmText ?? 'Button',
              size: MSXGeneralButtonSize.s40,
              expanded: true,
              onTap: onConfirm,
            ),
          ),
        ],
      ),
    );
  }
}

/// 弹出运营/插画弹层
Future<void> showMSXPromoDialog(
  BuildContext context, {
  Widget? image,
  String? subtitle,
  String? title,
  List<InlineSpan>? titleSpans,
  bool showButtons = false,
  String? cancelText,
  String? confirmText,
  VoidCallback? onCancel,
  VoidCallback? onConfirm,
  VoidCallback? onClose,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: context.cvColors().bgMask,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, _, __) {
      void close() {
        Navigator.of(dialogContext).pop();
      }

      return SafeArea(
        child: Center(
          child: MSXPromoDialog(
            image: image,
            subtitle: subtitle,
            title: title,
            titleSpans: titleSpans,
            showButtons: showButtons,
            cancelText: cancelText,
            confirmText: confirmText,
            onCancel: () {
              close();
              onCancel?.call();
            },
            onConfirm: () {
              close();
              onConfirm?.call();
            },
            onClose: () {
              close();
              onClose?.call();
            },
          ),
        ),
      );
    },
  );
}
