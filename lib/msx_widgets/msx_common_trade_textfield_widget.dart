import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';

/// 自定义交易页面输入框,带动画
class MSXCommonTradeTextfieldWidget extends ConsumerStatefulWidget {
  const MSXCommonTradeTextfieldWidget(
      {super.key,
      this.maxAccuracy = 16,
      this.height = 40,
      this.enableInput = true,
      required this.focusNode,
      required this.controller,
      this.rightClickCallBack,
      this.isRightCanClick = false,
      this.hintText = '',
      // 交易价格、数量和金额默认使用不带负号的数字小数键盘。
      this.keyboardType = const TextInputType.numberWithOptions(decimal: true),
      this.textInputAction,
      this.inputFormatters,
      this.topText,
      this.rightText,
      this.onChanged,
      this.bounceAnimationController,
      this.textSize = 14.0,
      this.rightTextSize = 14.0,
      this.isAlwaysShowRightText = false,
      this.textAlign = TextAlign.start});

  //最大精度
  final int maxAccuracy;
  //是否允许输入
  final bool enableInput;
  //
  final TextEditingController controller;

  /// focusNode对象
  final FocusNode focusNode;

  /// 右侧按钮点击
  final Function()? rightClickCallBack;

  /// 占位字符串
  final String hintText;

  /// 输入框上方显示的文案
  final String? topText;

  /// 右侧文字
  final String? rightText;

  /// 右侧按钮是否可以点击
  final bool isRightCanClick;

  /// 文字大小
  final double textSize;

  final double rightTextSize;

  /// 是否一直显示右侧文案，默认false
  final bool isAlwaysShowRightText;

  final TextAlign textAlign;

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  final AnimationController? bounceAnimationController;

  final double height;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_CommonTradeTextfieldWidgetState();
}

class MSX_CommonTradeTextfieldWidgetState
    extends ConsumerState<MSXCommonTradeTextfieldWidget>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _labelPositionAnimation;
  late Animation<double> _labelSizeAnimation;

  // 放大再缩小动画
  late Animation<double> _bounceAnimation;

  /// 边框颜色
  Color? _borderColor;

  /// 是否显示浮窗
  bool showldFloatView = false;

  @override
  void initState() {
    _initData();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleTextChange();
    });
    super.initState();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _initData() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );

    _labelPositionAnimation = Tween<double>(
            begin: widget.height > 36 ? 11 : 8,
            end: widget.height > 36 ? 2.0 : 1.0)
        .animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _labelSizeAnimation =
        Tween<double>(begin: widget.textSize, end: 10.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    if (widget.bounceAnimationController != null) {
      _bounceAnimation =
          Tween(begin: widget.textSize, end: (widget.textSize + 2))
              .animate(widget.bounceAnimationController!)
            ..addStatusListener((status) {
              if (status == AnimationStatus.completed) {
                widget.bounceAnimationController!.reverse();
              }
            });
    }

    widget.focusNode.addListener(() {
      if (mounted) {
        _handleFocusChange();
        setState(() {
          if (widget.focusNode.hasFocus) {
            _borderColor = context.cvColors().borderInput;
          } else {
            _borderColor = null;
          }
        });
      }
    });

    widget.controller.addListener(() {
      _handleTextChange();
    });
  }

  void _handleFocusChange() {
    if (widget.focusNode.hasFocus || widget.controller.text.isNotEmpty) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
    setState(() {
      showldFloatView = getShouldFloat;
    });
  }

  void _handleTextChange() {
    if (!widget.enableInput) {
      if (mounted) {
        _animationController.stop();
        _animationController.value = 1.0;
      }
    } else if (widget.controller.text.isNotNullOrEmpty &&
        !widget.focusNode.hasFocus) {
      if (mounted) {
        _animationController.stop();
        _animationController.value = 1.0;
      }
    } else if (widget.controller.text.isNotEmpty) {
      if (mounted) {
        _animationController.forward();
      }
    } else if (!widget.focusNode.hasFocus) {
      if (mounted) {
        _animationController.reverse();
      }
    }
    if (mounted) {
      setState(() {
        showldFloatView = getShouldFloat;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _getBody(context);
  }

  bool get getShouldFloat {
    return widget.focusNode.hasFocus || widget.controller.text.isNotEmpty;
  }

  Widget _getBody(BuildContext context) {
    return Container(
      height: widget.height,
      padding: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
          color: context.cvColors().bgInput,
          border: Border.all(color: _borderColor ?? Colors.transparent),
          borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Visibility(
                  visible: widget.enableInput,
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Positioned(
                        left: 0,
                        right: 0,
                        top: _labelPositionAnimation.value,
                        child: Text(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          showldFloatView
                              ? (widget.topText ?? widget.hintText)
                              : widget.hintText,
                          style: TextStyle(
                              color: showldFloatView
                                  ? context.cvColors().textSecond
                                  : context.cvColors().textThird,
                              fontSize: _labelSizeAnimation.value,
                              fontWeight: showldFloatView
                                  ? FontWeight.w400
                                  : FontWeight.w500),
                          strutStyle: const StrutStyle(
                            forceStrutHeight: true,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Visibility(
                  visible: widget.enableInput,
                  child: Padding(
                    padding: EdgeInsets.only(top: showldFloatView ? 14.0 : 0),
                    child: _getTextField(),
                  ),
                ),
                Visibility(
                  visible: !widget.enableInput,
                  child: Text(
                    widget.hintText,
                    // textAlign: TextAlign.center,
                    style: context
                        .cvColors()
                        .textDisable
                        .s14W500
                        .copyWith(fontSize: widget.textSize),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Visibility(
            visible: (widget.isAlwaysShowRightText ||
                (widget.rightText != null && !showldFloatView)),
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: InkWell(
              onTap: () {
                if (widget.focusNode.hasFocus) {
                  FocusScope.of(context).unfocus();
                }
                if (widget.isRightCanClick) {
                  widget.rightClickCallBack?.call();
                }
              },
              child: Row(
                children: [
                  // 单位
                  Text(
                    widget.rightText ?? '',
                    style: context
                        .cvColors()
                        .textFirst
                        .s14W500
                        .copyWith(fontSize: widget.rightTextSize),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    ),
                  ),
                  Offstage(
                    offstage: !(widget.rightClickCallBack != null &&
                        widget.isRightCanClick),
                    child: Padding(
                        padding:
                            const EdgeInsets.only(left: MSXUIConstants.px_2),
                        child:
                            context.walletDropDownImage(height: 14, width: 14)),
                  ),
                  const SizedBox(width: 8)
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _getTextField() {
    return MSXCommonKeyBoardActionWidget(
      widget.focusNode,
      Center(
        child: widget.bounceAnimationController != null
            ? AnimatedBuilder(
                animation: widget.bounceAnimationController!,
                builder: (context, child) {
                  return _createTextField();
                },
              )
            : _createTextField(),
      ),
    );
  }

  Widget _createTextField() {
    return TextField(
      key: ValueKey('msx_trade_tf_${widget.maxAccuracy}'),
      controller: widget.controller,
      onChanged: widget.onChanged,
      enabled: widget.enableInput,
      focusNode: widget.focusNode,
      textAlign: widget.textAlign,
      style: context.cvColors().textFirst.s14W500.copyWith(
          fontSize: widget.bounceAnimationController != null
              ? _bounceAnimation.value
              : widget.textSize),
      scrollPadding: EdgeInsets.zero,
      cursorHeight: widget.textSize,
      cursorWidth: 1.5,
      keyboardType: widget.keyboardType ??
          const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: widget.inputFormatters ??
          [
            // 交易数字按盘口同样用 `.` 做小数点。appInfo 分隔符跟的是系统地区，
            // 不是 App 语言；地区把点号当成千分位时，数量框会吃不进 `.`。
            const _MSXTradeDotDecimalFormatter(),
            MSXNumberTextInputFormatter(
                decimalSeparator: '.',
                groupSeparator: ',',
                decimalDigits: widget.maxAccuracy),
          ],
      textInputAction: widget.textInputAction,
      minLines: 1,
      decoration: const InputDecoration(
          isCollapsed: true, border: InputBorder.none, counterText: ''),
    );
  }
}

/// 系统数字键盘按地区可能送出逗号，交易输入统一转成点号后再做精度校验。
class _MSXTradeDotDecimalFormatter extends TextInputFormatter {
  const _MSXTradeDotDecimalFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.text.contains(',')) {
      return newValue;
    }
    return TextEditingValue(
      text: newValue.text.replaceAll(',', '.'),
      selection: newValue.selection,
    );
  }
}
