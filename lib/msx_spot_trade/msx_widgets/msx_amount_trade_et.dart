import 'dart:io';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'dart:math';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXAmountTradeEt extends StatefulWidget {
  const MSXAmountTradeEt(
      {super.key,
      this.maxAccuracy = 16,
      this.hintText,
      this.enableInput = true,
      this.enableShowText,
      required this.focusNode,
      required this.controller,
      required this.animationController});

  //最大精度
  final int maxAccuracy;

  final String? hintText;

  //是否允许输入
  final bool enableInput;

  //不允许输入时，显示的文案
  final String? enableShowText;

  final TextEditingController controller;

  // 创建一个FocusNode对象
  final FocusNode focusNode;

  final AnimationController animationController;
  @override
  State<MSXAmountTradeEt> createState() => MSX_AmountTradeEtState();
}

class MSX_AmountTradeEtState extends State<MSXAmountTradeEt> {
  //最大精度对应的最小步长
  Decimal? minStep;

  /// 填充字体变大然后恢复原状
  late Animation<double> _animation;

  /// 边框颜色
  Color? _borderColor;

  @override
  void initState() {
    super.initState();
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
    widget.enableShowText?.let((self) => widget.controller.text = self);
    minStep = Decimal.parse(pow(10, -widget.maxAccuracy).toString());
    return _getBody(context);
  }

  Widget _getBody(BuildContext context) {
    return Container(
        padding: const EdgeInsets.only(left: MSXUIConstants.px_8),
        height: MSXUIConstants.px_36,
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
                return KeyboardActions(
                  config: buildConfig(
                      context: context, focusNode: widget.focusNode),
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
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        MSXNumberTextInputFormatter(
                            decimalSeparator:
                                MSXAppInfoManager().decimalSeparator(),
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
              },
            )),
            Visibility(
              visible: widget.enableInput,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Row(
                children: [
                  InkWell(
                    onTap: () {
                      //执行减法操作
                      subtraction();
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxSpotAmountPlus,
                            noDark: true),
                        width: MSXUIConstants.px_16,
                        height: MSXUIConstants.px_16,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor, BlendMode.srcIn),
                      ),
                    ),
                  ),
                  Container(
                    width: 0.5,
                    height: 14,
                    color: context.cvColors().divideFirstLine,
                  ),
                  InkWell(
                    onTap: () {
                      if (widget.focusNode.hasFocus) {
                        FocusScope.of(context).unfocus();
                      }
                      //执行加法操作
                      add();
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxSpotAmountMinus,
                            noDark: true),
                        width: MSXUIConstants.px_16,
                        height: MSXUIConstants.px_16,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor, BlendMode.srcIn),
                      ),
                    ),
                  )
                ],
              ),
            )
          ],
        ));
  }

  void add() {
    //如果当前输入框为空，显示最小步长
    if (widget.controller.text.isEmpty) {
      widget.controller.text = minStep.toString();
      return;
    }
    Decimal number = Decimal.parse(widget.controller.text.doubleSubmit());
    widget.controller.text = (number + minStep!)
        .toString()
        .toDecimalString(
            minDigits: widget.maxAccuracy, scale: widget.maxAccuracy)!
        .removeGroupingSeparator()!;
  }

  void subtraction() {
    //如果当前输入框为空，什么都不做，返回
    if (widget.controller.text.isEmpty) {
      return;
    }
    //如果当前输入框数值为最小步长，则置空输入框
    if (widget.controller.text == minStep.toString()) {
      widget.controller.text = '';
      return;
    }
    Decimal number = Decimal.parse(widget.controller.text.doubleSubmit());
    widget.controller.text = (number - minStep!)
        .toString()
        .toDecimalString(
            minDigits: widget.maxAccuracy, scale: widget.maxAccuracy)!
        .removeGroupingSeparator()!;
  }
}
