import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:keyboard_actions/keyboard_actions.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXChangeUnitEt extends StatefulWidget {
  const MSXChangeUnitEt(
      {super.key,
      this.maxAccuracy = 16,
      this.hintText,
      this.canSelectUnit = false,
      this.unitChangeCallback,
      this.unitColor,
      this.enableInput = true,
      required this.unit,
      required this.focusNode,
      required this.controller,
      this.animationController,
      this.isError});

  //是否允许输入
  final bool enableInput;

  //单位名称
  final String unit;

  /// 单位颜色
  final Color? unitColor;

  //单位是否可以选择，弹出弹窗
  final bool canSelectUnit;

  //最大精度
  final int maxAccuracy;

  //提示文字
  final String? hintText;

  final TextEditingController controller;

  // 创建一个FocusNode对象
  final FocusNode focusNode;

  final VoidCallback? unitChangeCallback;

  final AnimationController? animationController;

  final bool? isError; //报错提醒，显示红色边框

  @override
  State<MSXChangeUnitEt> createState() => MSX_ChangeUnitEtState();
}

class MSX_ChangeUnitEtState extends State<MSXChangeUnitEt> {
  /// 填充字体变大然后恢复原状
  Animation<double>? _animation;

  /// 边框颜色
  Color? _borderColor;

  @override
  void initState() {
    super.initState();
    if (widget.animationController != null) {
      _animation = Tween(
              begin: Platform.isAndroid ? 13.0 : 14.0,
              end: Platform.isAndroid ? 15.0 : 16.0)
          .animate(widget.animationController!)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            widget.animationController!.reverse();
          }
        });
    }
    widget.focusNode.addListener(() {
      if (mounted) {
        setState(() {
          if (widget.focusNode.hasFocus) {
            _borderColor = context.cvColors().borderInput;
          } else {
            _borderColor = null;
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _getBody(context);
  }

  Widget _getBody(BuildContext context) {
    return Container(
        padding: EdgeInsets.only(left: MSXUIConstants.px_8),
        height: MSXUIConstants.px_36,
        decoration: BoxDecoration(
            color: context.cvColors().bgThird,
            border: widget.isError == true
                ? Border.all(
                    color: context.cvColors().red,
                    strokeAlign: BorderSide.strokeAlignCenter)
                : Border.all(color: _borderColor ?? Colors.transparent),
            borderRadius: BorderRadius.circular(4)),
        child: Row(
          children: [
            Expanded(
                child: _animation != null
                    ? AnimatedBuilder(
                        animation: _animation!,
                        builder: (BuildContext context, Widget? child) {
                          return getTextField(true);
                        },
                      )
                    : getTextField(false)),
            InkWell(
              onTap: () {
                if (widget.canSelectUnit) {
                  widget.unitChangeCallback?.call();
                }
              },
              child: Row(
                children: [
                  Text(widget.unit,
                      style: context.font14().copyWith(
                          color: widget.unitColor ??
                              context.cvColors().textFirst, fontWeight: MSXFontWeightXT.w500)),
                  Offstage(
                    offstage: !widget.canSelectUnit,
                    child: Padding(
                      padding: EdgeInsets.only(left: MSXUIConstants.px_6),
                      child: SvgPicture.asset(
                        context.asset(
                            MsximageAsset.assetSvgMsxSpotArrowDropDown,
                            noDark: true),
                        width: 6,
                        height: 4,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor,
                            BlendMode.srcATop),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: MSXUIConstants.px_8,
                  )
                ],
              ),
            )
          ],
        ));
  }

  Widget getTextField(bool hasAnimation) {
    return KeyboardActions(
      config: buildConfig(context: context, focusNode: widget.focusNode),
      child: Center(
        child: TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          enabled: widget.enableInput,
          style: context.font14().copyWith(
              color: context.cvColors().textFirst,
              fontWeight: MSXFontWeightXT.medium),
          scrollPadding: EdgeInsets.zero,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            MSXNumberTextInputFormatter(
                decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                groupSeparator: MSXAppInfoManager().groupSeparator(),
                decimalDigits: widget.maxAccuracy),
          ],
          minLines: 1,
          decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: context.font14().copyWith(
                  color: context.cvColors().textDisable,
                  fontWeight: MSXFontWeightXT.medium),
              isCollapsed: true,
              border: InputBorder.none,
              counterText: ''),
        ),
      ),
    );
  }
}
