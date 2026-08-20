import 'dart:io';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:keyboard_actions/keyboard_actions.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesAmountInput extends StatefulWidget {
  const MSXJCFuturesAmountInput({
    super.key,
    this.maxAccuracy = 16,
    this.minStep,
    this.enableInput = true,
    this.enableShowText,
    required this.focusNode,
    required this.controller,
    required this.animationController,
  });

  //最大精度
  final int maxAccuracy;
  //最大精度对应的最小步长
  final Decimal? minStep;
  //是否允许输入
  final bool enableInput;
  //不允许输入时，显示的文案
  final String? enableShowText;
  //
  final TextEditingController controller;
  // 创建一个FocusNode对象
  final FocusNode focusNode;
  //
  final AnimationController animationController;

  @override
  State<MSXJCFuturesAmountInput> createState() => MSX_JCFuturesAmountInputState();
}

class MSX_JCFuturesAmountInputState extends State<MSXJCFuturesAmountInput> {
  /// 填充字体变大然后恢复原状
  late Animation<double> _animation;

  /// 边框颜色
  Color? _borderColor;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _initData();
  }

  void _initData() {
    _animation = Tween(
        begin: Platform.isAndroid ? 13.0 : 14.0,
        end: Platform.isAndroid ? 15.0 : 16.0)
        .animate(widget.animationController)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.animationController.reverse();
        }
      });

    widget.focusNode.addListener(() {
      if (mounted) {
        setState(() {
          if (widget.focusNode.hasFocus) {
            _borderColor = context.cvColors().textBlack;
          } else {
            _borderColor = null;
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    widget.enableShowText?.let((self) => widget.controller.text = self);
    return _getBody(context);
  }

  Widget _getBody(BuildContext context) {
    return Container(
        padding: const EdgeInsets.only(left: 10),
        decoration: BoxDecoration(
            color: context.cvColors().bgThird,
            border: Border.all(color: _borderColor ?? Colors.transparent),
            borderRadius: BorderRadius.circular(4)),
        child: Row(
          children: [
            Expanded(
              child: AnimatedBuilder(
                animation: _animation,
                builder: (BuildContext context, Widget? child) {
                  return _getTextField();
                },
              ),
            ),
            // Visibility(
            //   visible: widget.enableInput,
            //   maintainSize: true,
            //   maintainAnimation: true,
            //   maintainState: true,
            //   child: Row(
            //     children: [
            //       InkWell(
            //         onTap: () {
            //           //执行减法操作
            //           subtraction();
            //         },
            //         child: Padding(
            //           padding: EdgeInsets.fromLTRB(12, 0, 12, 0),
            //           child: SvgPicture.asset(
            //             context.asset(MsximageAsset.assetSvgMsxSpotAmountPlus,
            //                 noDark: true),
            //             width: MSXUIConstants.px_16,
            //             height: MSXUIConstants.px_16,
            //             colorFilter: ColorFilter.mode(
            //                 context.cvColors().iconFillColor, BlendMode.srcIn),
            //           ),
            //         ),
            //       ),
            //       Container(
            //         width: 0.5,
            //         height: 14,
            //         color: context.cvColors().divideFirstLine,
            //       ),
            //       InkWell(
            //         onTap: () {
            //           if (widget.focusNode.hasFocus) {
            //             FocusScope.of(context).unfocus();
            //           }
            //           //执行加法操作
            //           add();
            //         },
            //         child: Padding(
            //           padding: EdgeInsets.fromLTRB(12, 0, 8, 0),
            //           child: SvgPicture.asset(
            //             context.asset(MsximageAsset.assetSvgMsxSpotAmountMinus,
            //                 noDark: true),
            //             width: MSXUIConstants.px_16,
            //             height: MSXUIConstants.px_16,
            //             colorFilter: ColorFilter.mode(
            //                 context.cvColors().iconFillColor, BlendMode.srcIn),
            //           ),
            //         ),
            //       )
            //     ],
            //   ),
            // )
          ],
        ));
  }

  Widget _getTextField() {

    return KeyboardActions(
      config: buildConfig(context: context, focusNode: widget.focusNode),
      child: Center(
        child: TextField(
          controller: widget.controller,
          enabled: widget.enableInput,
          focusNode: widget.focusNode,
          style: context.font14().copyWith(
              color: widget.enableInput
                  ? context.cvColors().textFirst
                  : context.cvColors().textDisable,
              fontSize: _animation.value,
              fontWeight: MSXFontWeightXT.medium),
          scrollPadding: EdgeInsets.zero,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          minLines: 1,
          inputFormatters: [
            MSXNumberTextInputFormatter(
              decimalSeparator: MSXAppInfoManager().decimalSeparator(),
              groupSeparator: MSXAppInfoManager().groupSeparator(),
              decimalDigits: widget.maxAccuracy,
            ),
          ],
          decoration: InputDecoration(
            // 价格
              hintText: context.l10n().price,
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

  // void add() {
  //   //如果当前输入框为空，显示最小步长
  //   if (widget.controller.text.isEmpty) {
  //     widget.controller.text = widget.minStep.toString();
  //     return;
  //   }
  //   Decimal number = Decimal.parse(widget.controller.text.doubleSubmit());
  //   var price = (number + widget.minStep!);
  //   price = (price | widget.minStep!).ceil() * widget.minStep!;
  //   widget.controller.text = price
  //       .toString()
  //       .toDecimalString(
  //       minDigits: widget.maxAccuracy, scale: widget.maxAccuracy)!
  //       .removeGroupingSeparator()!;
  // }

  void subtraction() {
    //如果当前输入框为空，什么都不做，返回
    if (widget.controller.text.isEmpty) {
      return;
    }
    //如果当前输入框数值为最小步长，则置空输入框
    if (widget.controller.text == widget.minStep.toString()) {
      widget.controller.text = '';
      return;
    }
    Decimal number = Decimal.parse(widget.controller.text.doubleSubmit());
    var price = (number - widget.minStep!);
    price = (price | widget.minStep!).ceil() * widget.minStep!;
    if (price < 0.decimal) {
      price = 0.decimal;
    }
    widget.controller.text = price
        .toString()
        .toDecimalString(
        minDigits: widget.maxAccuracy, scale: widget.maxAccuracy)!
        .removeGroupingSeparator()!;
  }
}
