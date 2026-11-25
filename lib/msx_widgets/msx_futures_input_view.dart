import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_widgets/msx_common_keyboard_action.dart';
import 'package:keyboard_actions/keyboard_actions.dart';

// 键盘收起配置的高度
const double kKeyboardToolsHeight = 45.0;

// 键盘收起配置
KeyboardActionsConfig buildConfig(
    {required BuildContext context, required FocusNode focusNode}) {
  return KeyboardActionsConfig(
    keyboardActionsPlatform: KeyboardActionsPlatform.IOS,
    keyboardBarColor: context.cvColors().bgThird,
    nextFocus: false,
    defaultDoneWidget: Text(
      context.l10n().finish,
      style: context.font14().medium(),
    ),
    actions: [
      KeyboardActionsItem(
        focusNode: focusNode,
      ),
    ],
  );
}

class MSXJCFuturesInputView extends ConsumerStatefulWidget {
  const MSXJCFuturesInputView({
    super.key,
    this.enableInput = true,
    this.value,
    this.hintText,
    this.hintStyle,
    this.unitText,
    this.unitTextStyle,
    this.rightButtonTitle,
    this.textAlign = TextAlign.left,
    this.style,
    this.rightButtonStyle,
    this.keyboardType,
    this.unitCallBack,
    this.inputFormatters,
    this.focusNode,
    this.controller,
    this.onChanged,
    this.rightButtonOnTap,
    this.customRightBtn,
    this.autoSizeHintText,
    this.leftButtonStyle,
    this.radius,
  });

  // 是否允许输入
  final bool enableInput;
  // 初始值
  final String? value;
  // 提示
  final String? hintText;
  // 提示样式
  final TextStyle? hintStyle;
  // 是否是自动缩小的hintText，默认是系统的，解决hintText在某些语言下太长的问题
  final bool? autoSizeHintText;
  // 单位
  final String? unitText;
  // 单位样式
  final TextStyle? unitTextStyle;
  // 右边的按钮
  final String? rightButtonTitle;
  // 右边的按钮
  final TextStyle? rightButtonStyle;
  // 输入框的文本对齐方式
  final TextAlign textAlign;
  // 输入框的样式
  final TextStyle? style;
  // 输入框的键盘类型
  final TextInputType? keyboardType;
  // 文本控制器
  final TextEditingController? controller;
  // 焦点控制
  final FocusNode? focusNode;
  // 单位点击回调
  final Function()? unitCallBack;
  // 输入框的限制
  final List<TextInputFormatter>? inputFormatters;
  // 输入框的改变事件
  final ValueChanged<String>? onChanged;
  // 右边按钮的点击事件
  final GestureTapCallback? rightButtonOnTap;
  // 右边按钮自定Widget
  final Widget? customRightBtn;

  // 左边搜索放大镜按钮
  final Widget? leftButtonStyle;

  ///输入框的圆角
  final double? radius;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXJCFuturesInputViewState();
}

class MSXJCFuturesInputViewState extends ConsumerState<MSXJCFuturesInputView> {
  // 是否显示浮窗
  bool isShowTopView = true;

  /// 输入框的控制器
  late TextEditingController _controller;

  /// 输入框的焦点
  late FocusNode _focusNode;

  /// 是否正在输入中
  bool _isEntering = false;

  /// 边框颜色
  Color? _borderColor;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();

    _focusNode.addListener(() {
      if (mounted) {
        setState(() {
          if (_focusNode.hasFocus) {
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
    widget.value?.let((self) => _controller.text = self);
    return _buildBody(context);
  }

  Widget _buildBody(BuildContext context) {
    List<Widget> rowChildren = [];
    double paddingSize = 0;

    if (widget.unitText.isNotNullOrEmpty) {
      rowChildren.add(
        Text(
          widget.unitText ?? "",
          style: widget.unitTextStyle ?? context.cvColors().textFirst.s12W500,
        ),
      );
    }

    if (widget.unitCallBack != null) {
      rowChildren.add(Padding(
        padding: const EdgeInsets.only(
          left: 5,
        ),
        child: Image.asset(
          MsximageAsset.assetWebpMsxIconsFuturesInfoArrowDropDown,
          color: context.cvColors().blackWhite,
          width: 8,
          height: 4,
        ),
      ));
    }

    if (widget.customRightBtn != null) {
      rowChildren.add(Padding(
        padding: const EdgeInsets.only(
          left: 5,
        ),
        child: InkWell(
          onTap: widget.rightButtonOnTap,
          child: widget.customRightBtn,
        ),
      ));
    } else if (widget.rightButtonTitle.isNotNullOrEmpty) {
      rowChildren.add(Padding(
        padding: const EdgeInsets.only(
          left: 5,
        ),
        child: InkWell(
          onTap: widget.rightButtonOnTap,
          child: Text(
            widget.rightButtonTitle ?? "",
            style:
                widget.rightButtonStyle ?? orderInputRightButtonStyle(context),
          ),
        ),
      ));
    }

    if (rowChildren.isNotEmpty) {
      paddingSize = 10;
    }

    return Container(
        height: double.infinity,
        padding:
            EdgeInsets.only(left: widget.textAlign == TextAlign.center ? 0 : 8),
        decoration: BoxDecoration(
            color: context.cvColors().bgThird,
            border: Border.all(color: _borderColor ?? Colors.transparent),
            borderRadius: BorderRadius.circular(widget.radius ?? 4)),
        child: Row(
          children: [
            Expanded(
                child: MSXCommonKeyBoardActionWidget(
                    _focusNode,
                    Center(
                      child: _getExpandedTextField(),
                    ))),
            Visibility(
              visible: widget.enableInput,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: InkWell(
                onTap: widget.unitCallBack != null
                    ? () {
                        if (_focusNode.hasFocus) {
                          FocusScope.of(context).unfocus();
                        }
                        widget.unitCallBack!();
                      }
                    : null,
                child: Container(
                  padding:
                      EdgeInsets.only(left: paddingSize, right: paddingSize),
                  child: Row(
                    children: rowChildren,
                  ),
                ),
              ),
            )
          ],
        ));
  }

  Widget _getExpandedTextField() {
    if (widget.autoSizeHintText == true) {
      return Stack(
        children: [
          if (_controller.text.isEmpty)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 0, horizontal: 0),
                child: AutoSizeText(
                  widget.hintText ?? "",
                  style: context.cvColors().textThird.s12W500,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          _getTextField(),
        ],
      );
    } else {
      return _getTextField();
    }
  }

  Widget _getTextField() {
    return TextField(
      controller: _controller,
      enabled: widget.enableInput,
      focusNode: _focusNode,
      style: widget.style ?? orderInputStyle(context),
      scrollPadding: EdgeInsets.zero,
      keyboardType: widget.keyboardType ??
          const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: widget.inputFormatters,
      minLines: 1,
      textAlign: widget.textAlign,
      decoration: widget.autoSizeHintText == true
          ? null
          : InputDecoration(
              hintText: widget.hintText,
              hintStyle: widget.hintStyle ?? orderHintStyleStyle(context),
              isCollapsed: true,
              border: InputBorder.none,
              counterText: '',
              prefixIcon: widget.leftButtonStyle,
              prefixIconConstraints: const BoxConstraints(maxHeight: 16),
            ),
      onChanged: (text) {
        if (widget.onChanged != null) {
          widget.onChanged!(text);
        }
        _updateTextPosition();
      },
      onTapOutside: (e) {
        if (_isEntering == false) return;
        _focusNode.unfocus();
        setState(() {
          _isEntering = false;
        });
      },
      onTap: () {
        if (_isEntering == true) return;
        setState(() {
          _isEntering = true;
        });
      },
    );
  }

  /// 设置光标的
  void _updateTextPosition() {
    setState(() {
      _controller.value = TextEditingValue(
        text: _controller.text,
        selection: TextSelection.fromPosition(
          TextPosition(
            affinity: TextAffinity.downstream,
            offset: _controller.text.length,
          ),
        ),
      );
    });
  }
}
