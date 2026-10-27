import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 通用确认选择底部弹窗
///
/// 严格按照设计稿实现：居中标题 + [复选框+内容] + 双按钮。
/// 弹窗高度自适应，下限 260，上限为屏幕高度的 50%。
///
/// - [showCheckbox] = true（默认）：展示复选框，右侧按钮需勾选后才可点击。
/// - [showCheckbox] = false：隐藏复选框，右侧按钮始终可点击。
Future<dynamic>? showConfirmChoiceBottomSheetDialog(
  BuildContext context, {
  String? title,
  String? content,
  String? cancelText,
  String? confirmText,
  Widget? topIconWitget,
  bool? showTopIcon = true,
  bool showCheckbox = true,
  bool checkboxChecked = false,
  ValueChanged<bool>? onCheckboxChanged,
  VoidCallback? onCancel,
  VoidCallback? onConfirm,
}) {
  return showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    useSafeArea: false,
    enableDrag: true,
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) {
      final screenHeight = MediaQuery.of(context).size.height;
      final maxSheetHeight = screenHeight * 0.5;

      return _ConfirmChoiceBottomSheetContent(
        title: title,
        content: content,
        cancelText: cancelText,
        confirmText: confirmText,
        topIconWitget: topIconWitget ??
            Image.asset(
              context.asset(MsximageAsset.assetPngMsxBottomPopupSafetyWarning),
              width: 79,
              height: 93,
            ),
        showCheckbox: showCheckbox,
        checkboxChecked: checkboxChecked,
        onCheckboxChanged: onCheckboxChanged,
        onCancel: onCancel,
        onConfirm: onConfirm,
        maxSheetHeight: maxSheetHeight,
      );
    },
  );
}

class _ConfirmChoiceBottomSheetContent extends StatefulWidget {
  final String? title;
  final String? content;
  final String? cancelText;
  final String? confirmText;
  final Widget? topIconWitget;
  final bool showTopIcon;
  final bool showCheckbox;
  final bool checkboxChecked;
  final ValueChanged<bool>? onCheckboxChanged;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;
  final double maxSheetHeight;

  const _ConfirmChoiceBottomSheetContent({
    this.title,
    this.content,
    this.cancelText,
    this.confirmText,
    this.showCheckbox = true,
    this.checkboxChecked = false,
    this.onCheckboxChanged,
    this.onCancel,
    this.onConfirm,
    this.topIconWitget,
    this.showTopIcon = true,
    required this.maxSheetHeight, 
  });

  @override
  State<_ConfirmChoiceBottomSheetContent> createState() =>
      _ConfirmChoiceBottomSheetContentState();
}

class _ConfirmChoiceBottomSheetContentState
    extends State<_ConfirmChoiceBottomSheetContent> {
  late bool _checkboxChecked;

  /// 右侧按钮是否可点击：不展示复选框时始终可点，展示时需勾选
  bool get _confirmEnabled => widget.showCheckbox ? _checkboxChecked : true;

  @override
  void initState() {
    super.initState();
    _checkboxChecked = widget.checkboxChecked;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        minHeight: 260,
        maxHeight: widget.maxSheetHeight,
      ),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDragHandle(context),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    widget.topIconWitget != null && widget.showTopIcon
                        ? widget.topIconWitget!
                        : const SizedBox(),
                    if (widget.title != null && widget.title!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 24),
                        child: Text(
                          widget.title!,
                          style: context.cvColors().textFirst.s18W600,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    if (widget.content != null && widget.content!.isNotEmpty)
                      _buildContentRow(context),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
            _buildButtonsRow(context),
          ],
        ),
      ),
    );
  }

  /// 拖拽条
  Widget _buildDragHandle(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Container(
        width: 33,
        height: 4,
        decoration: BoxDecoration(
          color: context.cvColors().divideSecondLine,
          borderRadius: const BorderRadius.all(Radius.circular(2)),
        ),
      ),
    );
  }

  /// 内容行：showCheckbox=true 时展示复选框 + 文字，否则仅展示文字
  Widget _buildContentRow(BuildContext context) {
    if (!widget.showCheckbox) {
      return Text(
        widget.content!,
        style: context.cvColors().textFirst.s14W400.copyWith(height: 1.6),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _checkboxChecked = !_checkboxChecked;
              });
              widget.onCheckboxChanged?.call(_checkboxChecked);
            },
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: SvgPicture.asset(
                context.asset(
                    _checkboxChecked
                        ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                        : MsximageAsset
                            .assetSvgMsxIconsCommonSquareUncheckedIcon,
                    noDark: true),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.content!,
              style: context.cvColors().textFirst.s14W400.copyWith(height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  /// 底部按钮行：使用项目组件 MSXGeneralButton
  Widget _buildButtonsRow(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, MediaQuery.of(context).padding.bottom + 5),
      child: Row(
        children: [
          // 左按钮：次要样式，始终可点击
          Expanded(
            child: MSXGeneralButton(
              label: widget.cancelText ?? context.l10n().cancel,
              style: MSXGeneralButtonStyle.secondary,
              expanded: true,
              onTap: () {
                widget.onCancel?.call();
                Navigator.of(context).pop();
              },
            ),
          ),
          const SizedBox(width: 12),
          // 右按钮：主样式，由 _confirmEnabled 控制
          Expanded(
            child: MSXGeneralButton(
              label: widget.confirmText ?? context.l10n().confirm,
              style: MSXGeneralButtonStyle.primary,
              enabled: _confirmEnabled,
              expanded: true,
              onTap: () {
                widget.onConfirm?.call();
                Navigator.of(context).pop();
              },
            ),
          ),
        ],
      ),
    );
  }
}
