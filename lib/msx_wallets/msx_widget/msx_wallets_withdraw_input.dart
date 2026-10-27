import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';

class MSXWalletsWithdrawInput extends StatefulWidget {
  final String title;
  final Widget? titleWidget; // 和title不能同时存在
  final String? content;
  final String? error;
  final String? placeHold;
  final Widget? rightActionWidget;
  final Widget? leftActionWidget;
  final TextInputType? inputType;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? formatList;
  final TextEditingController? textController;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final bool? edit;

  /// 为 true 时使用设计系统 Input（Size=48）样式：bgInput 底、圆角 6、
  /// 左右 12、最小高 48、输入 14 Medium，标题与输入区间距 4；默认保持旧样式
  final bool standardStyle;

  const MSXWalletsWithdrawInput(
      {super.key,
      required this.title,
      this.titleWidget,
      this.content,
      this.placeHold,
      this.error,
      this.rightActionWidget,
      this.leftActionWidget,
      this.inputType,
      this.focusNode,
      this.formatList,
      this.textController,
      this.onChanged,
      this.onEditingComplete,
      this.onSubmitted,
      this.edit,
      this.standardStyle = false});

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsWithdrawInput();
  }
}

class MSX_WalletsWithdrawInput extends State<MSXWalletsWithdrawInput> {
  TextEditingController? _textController;
  @override
  void initState() {
    super.initState();

    _textController = widget.textController;
  }

  @override
  Widget build(BuildContext context) {
    // _textController?.text = widget.content ?? "";
    if (widget.content?.isNotEmpty ?? false) {
      _textController?.text = widget.content ?? '';
    }
    // 设计系统样式与旧样式只在尺寸、底色、字号上不同，输入行为保持一致
    final standard = widget.standardStyle;
    final colors = context.cvColors();
    final hintStyle = standard
        ? colors.textThird.s14W400.copyWith(height: 1.3)
        : context.font16().copyWith(color: colors.textDisable);
    final inputStyle = standard
        ? colors.textFirst.s14W500.copyWith(height: 1.3)
        : context.h3().copyWith(fontWeight: FontWeight.w500);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        widget.titleWidget == null
            ? Text(
                widget.title,
                style: context
                    .font14()
                    .copyWith(color: context.cvColors().textFirst),
              )
            : widget.titleWidget!,
        SizedBox(
          height: standard ? 4 : 8,
        ),
        Container(
          constraints:
              standard ? const BoxConstraints(minHeight: 48) : null,
          padding: standard
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 12)
              : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: widget.error == null
                ? null
                : Border.all(
                    color: context.cvColors().red, // 边框颜色为红色
                    width: 1, // 边框宽度为1
                  ),
            color: standard ? colors.bgInput : colors.bgInputBoxBg,
            borderRadius: BorderRadius.circular(standard ? 6 : 8),
          ),
          child: Row(
            children: [
              widget.leftActionWidget == null
                  ? const SizedBox()
                  : widget.leftActionWidget!,
              Expanded(
                  child: TextField(
                enabled: widget.edit == null ? true : widget.edit!,
                focusNode: widget.focusNode,
                textInputAction: TextInputAction.done,
                keyboardType: widget.inputType,
                inputFormatters: widget.formatList,
                scrollPadding: EdgeInsets.zero,
                decoration: InputDecoration(
                    hintText: widget.placeHold ?? '',
                    hintStyle: hintStyle,
                    isCollapsed: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero),
                controller: _textController,
                maxLines: null,
                style: inputStyle,
                onChanged: widget.onChanged,
                onEditingComplete: widget.onEditingComplete,
                onSubmitted: widget.onSubmitted,
              )),
              widget.rightActionWidget ??
                  const SizedBox(
                    width: 0,
                  )
            ],
          ),
        ),
        const SizedBox(
          height: 4,
        ),
        widget.error == null
            ? const SizedBox()
            : Text(
                widget.error!,
                style: context.h6().copyWith(color: context.cvColors().red),
              )
      ],
    );
  }
}

class MSXApplyDepositeInput extends StatefulWidget {
  final String title;
  final Widget? titleWidget; // 和title不能同时存在
  final String? content;
  final String? error;
  final String? placeHold;
  final Widget? rightActionWidget;
  final Widget? leftActionWidget;
  final TextInputType? inputType;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? formatList;
  final TextEditingController? textController;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;

  const MSXApplyDepositeInput(
      {super.key,
      required this.title,
      this.titleWidget,
      this.content,
      this.placeHold,
      this.error,
      this.rightActionWidget,
      this.leftActionWidget,
      this.inputType,
      this.focusNode,
      this.formatList,
      this.textController,
      this.onChanged,
      this.onEditingComplete,
      this.onSubmitted});

  @override
  State<StatefulWidget> createState() {
    return MSX_ApplyDepositeInput();
  }
}

class MSX_ApplyDepositeInput extends State<MSXApplyDepositeInput> {
  TextEditingController? _textController;
  @override
  void initState() {
    super.initState();

    _textController = widget.textController;
  }

  @override
  Widget build(BuildContext context) {
    // _textController?.text = widget.content ?? "";
    if (widget.content?.isNotEmpty ?? false) {
      _textController?.text = widget.content ?? '';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        widget.titleWidget == null
            ? Text(
                widget.title,
                style: context.h4(),
              )
            : widget.titleWidget!,
        const SizedBox(
          height: 8,
        ),
        Row(
          children: [
            widget.leftActionWidget == null
                ? const SizedBox()
                : widget.leftActionWidget!,
            Expanded(
                child: TextField(
              focusNode: widget.focusNode,
              textInputAction: TextInputAction.done,
              keyboardType: widget.inputType,
              inputFormatters: widget.formatList,
              scrollPadding: EdgeInsets.zero,
              decoration: InputDecoration(
                  hintText: widget.placeHold ?? '',
                  hintStyle: context.h7().copyWith(
                      color: context.cvColors().blackWhiteA20,
                      fontWeight: FontWeight.w500),
                  isCollapsed: true,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero),
              controller: _textController,
              maxLines: null,
              style: context.h7().copyWith(fontWeight: FontWeight.w500),
              onChanged: widget.onChanged,
              onEditingComplete: widget.onEditingComplete,
              onSubmitted: widget.onSubmitted,
            )),
            widget.rightActionWidget ??
                const SizedBox(
                  width: 0,
                )
          ],
        ),
        const SizedBox(
          height: 8,
        ),
        Container(
          height: 1,
          color: context.cvColors().inputBackground,
        ),
        widget.error == null
            ? const SizedBox()
            : Text(
                widget.error!,
                style: context.h6().copyWith(color: context.cvColors().red),
              )
      ],
    );
  }
}
