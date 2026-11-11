import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_tip.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

/// 筛选面板字段构造器：[value] 为当前草稿条件，修改后通过 [onChanged] 回写。
typedef MSXConsoleFilterFieldsBuilder<F> = Widget Function(
  BuildContext context,
  F value,
  ValueChanged<F> onChanged,
);

/// 弹出筛选面板。字段修改只作用于草稿，点主按钮才返回新条件；关闭返回 null。
///
/// 「重置」把草稿恢复为 [defaultValue]，不会关闭面板。
Future<F?> showMSXConsoleFilterSheet<F>(
  BuildContext context, {
  required String title,
  required F initial,
  required F defaultValue,
  required MSXConsoleFilterFieldsBuilder<F> builder,
  String? confirmLabel,
}) {
  return showModalBottomSheet<F>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: MSXConsoleFilterPanel<F>(
        title: title,
        initial: initial,
        defaultValue: defaultValue,
        builder: builder,
        confirmLabel: confirmLabel,
        onClose: () => Navigator.of(sheetContext).pop(),
        onConfirm: (value) => Navigator.of(sheetContext).pop(value),
      ),
    ),
  );
}

/// 筛选面板内容：标题、字段区和底部「重置 + 搜索」。
class MSXConsoleFilterPanel<F> extends StatefulWidget {
  const MSXConsoleFilterPanel({
    super.key,
    required this.title,
    required this.initial,
    required this.defaultValue,
    required this.builder,
    required this.onClose,
    required this.onConfirm,
    this.confirmLabel,
  });

  final String title;
  final F initial;
  final F defaultValue;
  final MSXConsoleFilterFieldsBuilder<F> builder;
  final VoidCallback onClose;
  final ValueChanged<F> onConfirm;
  final String? confirmLabel;

  @override
  State<MSXConsoleFilterPanel<F>> createState() =>
      _MSXConsoleFilterPanelState<F>();
}

class _MSXConsoleFilterPanelState<F> extends State<MSXConsoleFilterPanel<F>> {
  late F _draft = widget.initial;

  @override
  Widget build(BuildContext context) {
    return MSXModal(
      title: widget.title,
      showFooter: false,
      showClose: false,
      showDragHandle: true,
      onClose: widget.onClose,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MSXUIConstants.spacing16,
            ),
            child: widget.builder(
              context,
              _draft,
              (value) => setState(() => _draft = value),
            ),
          ),
          MSXConsoleSheetFooter(
            confirmLabel: widget.confirmLabel ?? context.l10n().jc_search,
            onReset: () => setState(() => _draft = widget.defaultValue),
            onConfirm: () => widget.onConfirm(_draft),
          ),
        ],
      ),
    );
  }
}

/// 筛选字段：14 号标题 + 8 间距 + 输入控件，字段之间留 16。
class MSXConsoleFilterField extends StatelessWidget {
  const MSXConsoleFilterField({
    super.key,
    required this.label,
    required this.child,
    this.helper,
    this.helperIsError = false,
    this.labelTip,
  });

  final String label;
  final Widget child;

  /// 标签说明；非空时标签右侧展示说明图标，点击弹出说明
  final String? labelTip;

  /// 输入框下方的 12 号说明，例如格式要求或字数统计
  final String? helper;

  /// 说明是否为错误提示（错误色）
  final bool helperIsError;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  label,
                  style: colors.textFirst.s14W400.copyWith(height: 1.3),
                ),
              ),
              if (labelTip != null)
                MSXConsoleInfoIcon(title: label, content: labelTip!),
            ],
          ),
          const SizedBox(height: MSXUIConstants.spacing8),
          child,
          if (helper != null) ...[
            const SizedBox(height: MSXUIConstants.spacing8),
            Text(
              helper!,
              style: (helperIsError ? colors.textError : colors.textThird)
                  .s12W400
                  .copyWith(height: 1.3),
            ),
          ],
        ],
      ),
    );
  }
}

/// 下拉选择框：48 高灰底 8 圆角，未选择时展示三级色占位，右侧下拉三角。
class MSXConsoleFilterSelectBox extends StatelessWidget {
  const MSXConsoleFilterSelectBox({
    super.key,
    this.text,
    required this.hint,
    required this.onTap,
  });

  final String? text;
  final String hint;
  final VoidCallback onTap;

  static const arrowIcon = 'assets/images/icon/dropdown_arrow_down.svg';

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final hasText = text != null && text!.isNotEmpty;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: MSXUIConstants.px_48,
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.spacing12,
        ),
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hasText ? text! : hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (hasText ? colors.textFirst : colors.textThird)
                    .s14W400
                    .copyWith(height: 1.3),
              ),
            ),
            SvgPicture.asset(
              arrowIcon,
              width: MSXUIConstants.px_16,
              height: MSXUIConstants.px_16,
              colorFilter: ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
            ),
          ],
        ),
      ),
    );
  }
}

/// 文本输入框：48 高灰底 8 圆角；[value] 变化（如重置）时同步输入内容。
///
/// [hasError] 为 true 时描边为错误色；[maxLines] 大于 1 时为多行输入，高度随内容增长。
class MSXConsoleFilterInput extends StatefulWidget {
  const MSXConsoleFilterInput({
    super.key,
    required this.hint,
    required this.value,
    required this.onChanged,
    this.keyboardType,
    this.inputFormatters,
    this.hasError = false,
    this.maxLength,
    this.maxLines = 1,
  });

  final String hint;
  final String value;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool hasError;

  /// 最大字符数，超出部分无法输入
  final int? maxLength;
  final int maxLines;

  @override
  State<MSXConsoleFilterInput> createState() => _MSXConsoleFilterInputState();
}

class _MSXConsoleFilterInputState extends State<MSXConsoleFilterInput> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant MSXConsoleFilterInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final multiline = widget.maxLines > 1;
    return Container(
      height: multiline ? null : MSXUIConstants.px_48,
      constraints: multiline
          ? const BoxConstraints(minHeight: 112)
          : const BoxConstraints(),
      padding: EdgeInsets.symmetric(
        horizontal: MSXUIConstants.spacing12,
        vertical: multiline ? MSXUIConstants.spacing12 : 0,
      ),
      alignment: multiline ? Alignment.topLeft : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: colors.bgInput,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
        border: Border.all(
          color: widget.hasError ? colors.error : colors.bgInput,
          width: MSXUIConstants.px_1,
        ),
      ),
      child: TextField(
        controller: _controller,
        keyboardType: multiline ? TextInputType.multiline : widget.keyboardType,
        maxLines: widget.maxLines,
        minLines: 1,
        inputFormatters: [
          if (widget.maxLength != null)
            LengthLimitingTextInputFormatter(widget.maxLength),
          ...?widget.inputFormatters,
        ],
        cursorColor: colors.textFirst,
        style: colors.textFirst.s14W400.copyWith(height: 1.3),
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          hintText: widget.hint,
          hintStyle: colors.textThird.s14W400.copyWith(height: 1.3),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}
