import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_dropdown_menu.dart';

/// 形态，对应 Style / 登录 / 富文本
enum MSXInputType {
  /// 通用输入框
  standard,

  /// + - 数字输入框
  number,

  /// 交易双行输入框
  trade,

  /// 登录输入框
  login,

  /// 富文本
  textarea,
}

/// 输入区高度，对应 Size=48 / 40 / 32
enum MSXInputSize {
  /// 48
  large,

  /// 40
  medium,

  /// 32
  small,
}

/// 左侧配件，对应 Left Style
enum MSXInputLeftStyle {
  none,
  icon,
  dropdown,
  iconDropdown,
}

/// 右侧配件，对应 Right Type / Number Style
enum MSXInputRightStyle {
  none,
  icon,
  dualIcon,
  text,
  textButton,
  dropdown,
  buttonDropdown,
  textIcon,
  textTextButton,

  /// 右侧加减，对应 箭头
  stepper,

  /// 文字 + 加减，对应 文字 + 箭头
  textStepper,

  /// 按钮 + 加减，对应 按钮 + 箭头
  buttonStepper,
}

/// 左右下拉选项，列表和选中项都由调用方传入
class MSXInputOption {
  const MSXInputOption({
    required this.value,
    required this.label,
    this.icon,
    this.leading,
  });

  final String value;
  final String label;

  /// 菜单左侧 SVG 路径
  final String? icon;

  /// 输入框前缀；选中后展示
  final Widget? leading;
}

/// 由焦点、文案、错误推导的状态
enum MSXInputStatus {
  idle,
  hover,
  focus,
  typing,
  completed,
  error,
  disabled,
}

/// 尺寸与间距，供渲染与单测共用
class MSXInputVisual {
  const MSXInputVisual({
    required this.height,
    required this.horizontalPadding,
    required this.fontSize,
    required this.iconSize,
    required this.dropdownIconSize,
    required this.stepperWidth,
    required this.stepperIconSize,
  });

  final double height;
  final double horizontalPadding;
  final double fontSize;
  final double iconSize;
  final double dropdownIconSize;
  final double stepperWidth;
  final double stepperIconSize;

  static const fieldWidth = 358.0;
  static const radius = MSXUIConstants.radius6;
  static const textareaRadius = MSXUIConstants.radius8;
  static const gap = MSXUIConstants.spacing4;
  static const innerGap = MSXUIConstants.spacing8;
  static const loginGap = MSXUIConstants.spacing12;
  static const lineHeight = 1.3;
  static const labelSize = MSXUIConstants.textSize14;
  static const helpSize = MSXUIConstants.textSize12;
  static const tradeHintSize = MSXUIConstants.textSize12;
  static const countSize = MSXUIConstants.textSize10;
  static const flagSize = MSXUIConstants.px_24;
  static const infoSize = MSXUIConstants.px_14;
  static const requiredSize = MSXUIConstants.px_6;
  static const dividerSize = MSXUIConstants.px_14;
  static const textareaMinHeight = 108.0;
  static const cursorWidth = MSXUIConstants.px_2;

  static const infoAsset = 'assets/images/icon/circle_filled_info.svg';
  static const clearAsset = 'assets/images/icon/circle_filled_error.svg';
  static const editAsset = 'assets/images/icon/edit_simple_line.svg';
  static const showAsset = 'assets/images/icon/show.svg';
  static const hideAsset = 'assets/images/icon/hide.svg';
  static const expandAsset = 'assets/images/icon/expand.svg';
  static const collapseAsset = 'assets/images/icon/collapse.svg';

  static MSXInputVisual resolve(MSXInputType type, MSXInputSize size) {
    if (type == MSXInputType.login) {
      return const MSXInputVisual(
        height: MSXUIConstants.px_48,
        horizontalPadding: MSXUIConstants.px_12,
        fontSize: MSXUIConstants.textSize16,
        iconSize: MSXUIConstants.px_20,
        dropdownIconSize: MSXUIConstants.px_12,
        stepperWidth: 0,
        stepperIconSize: 0,
      );
    }
    if (size == MSXInputSize.small) {
      return const MSXInputVisual(
        height: MSXUIConstants.px_32,
        horizontalPadding: MSXUIConstants.px_8,
        fontSize: MSXUIConstants.textSize12,
        iconSize: MSXUIConstants.px_16,
        dropdownIconSize: MSXUIConstants.px_16,
        stepperWidth: MSXUIConstants.px_28,
        stepperIconSize: MSXUIConstants.px_12,
      );
    }
    if (size == MSXInputSize.medium) {
      return const MSXInputVisual(
        height: MSXUIConstants.px_40,
        horizontalPadding: MSXUIConstants.px_12,
        fontSize: MSXUIConstants.textSize14,
        iconSize: MSXUIConstants.px_18,
        dropdownIconSize: MSXUIConstants.px_16,
        stepperWidth: MSXUIConstants.px_28,
        stepperIconSize: MSXUIConstants.px_14,
      );
    }
    return const MSXInputVisual(
      height: MSXUIConstants.px_48,
      horizontalPadding: MSXUIConstants.px_12,
      fontSize: MSXUIConstants.textSize14,
      iconSize: MSXUIConstants.px_20,
      dropdownIconSize: MSXUIConstants.px_16,
      stepperWidth: MSXUIConstants.px_28,
      stepperIconSize: MSXUIConstants.px_14,
    );
  }
}

/// 设计系统 Input，还原 Figma 通用 / 数字 / 交易 / 登录 / 富文本
///
/// 默认 Type=通用、Size=48。文案、左右配件、国家码全部由调用方传入。
/// 数字上下限由 [min] / [max] 控制；[maxValue] 只表示 Max 按钮要填的数量。
class MSXInput extends StatefulWidget {
  const MSXInput({
    super.key,
    this.type = MSXInputType.standard,
    this.size = MSXInputSize.large,
    this.controller,
    this.focusNode,
    this.enabled = true,
    this.obscureText = false,
    this.showObscure = false,
    this.showClear = true,
    this.maxLength,
    this.keyboardType,
    this.inputFormatters,
    this.label,
    this.labelRequired = false,
    this.labelInfo = false,
    this.labelDescription,
    this.labelSuffix,
    this.hint,
    this.tradeHint,
    this.helper,
    this.helperInfo = false,
    this.helperDescription,
    this.helperAction,
    this.helperUnderline = false,
    this.errorText,
    this.leftStyle = MSXInputLeftStyle.none,
    this.leftText,
    this.leftIcon,
    this.leftOptions,
    this.leftValue,
    this.rightStyle = MSXInputRightStyle.none,
    this.rightText,
    this.rightButton,
    this.rightIcon,
    this.rightSecondIcon,
    this.rightOptions,
    this.rightValue,
    this.maxValue,
    this.min,
    this.max,
    this.step = 1,
    this.onChanged,
    this.onClear,
    this.onLeftTap,
    this.onLeftChanged,
    this.onRightTap,
    this.onRightChanged,
    this.onRightButtonTap,
    this.onStepUp,
    this.onStepDown,
    this.onLabelInfoTap,
    this.onLabelSuffixTap,
    this.onHelperActionTap,
    this.onObscureTap,
  });

  final MSXInputType type;
  final MSXInputSize size;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool enabled;
  final bool obscureText;
  final bool showObscure;
  final bool showClear;
  final int? maxLength;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? label;
  final bool labelRequired;
  final bool labelInfo;
  final String? labelDescription;
  final String? labelSuffix;
  final String? hint;
  final String? tradeHint;
  final String? helper;
  final bool helperInfo;
  final String? helperDescription;
  final String? helperAction;
  final bool helperUnderline;
  final String? errorText;
  final MSXInputLeftStyle leftStyle;
  final String? leftText;
  final Widget? leftIcon;
  final List<MSXInputOption>? leftOptions;
  final String? leftValue;
  final MSXInputRightStyle rightStyle;
  final String? rightText;
  final String? rightButton;
  final Widget? rightIcon;
  final Widget? rightSecondIcon;
  final List<MSXInputOption>? rightOptions;
  final String? rightValue;

  /// Max / 全部按钮回填的数量原文，不是数值上限
  final String? maxValue;

  /// 数字下限；步进未传 min 时仍不小于 0
  final num? min;

  /// 数字上限；步进、失焦和 Max 回填都会夹到此值
  final num? max;
  final num step;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final VoidCallback? onLeftTap;
  final ValueChanged<MSXInputOption>? onLeftChanged;
  final VoidCallback? onRightTap;
  final ValueChanged<MSXInputOption>? onRightChanged;
  final VoidCallback? onRightButtonTap;
  final VoidCallback? onStepUp;
  final VoidCallback? onStepDown;
  final VoidCallback? onLabelInfoTap;
  final VoidCallback? onLabelSuffixTap;
  final VoidCallback? onHelperActionTap;
  final VoidCallback? onObscureTap;

  static const rootKey = Key('msx_input');
  static const fieldKey = Key('msx_input_field');
  static const labelKey = Key('msx_input_label');
  static const helperKey = Key('msx_input_helper');
  static const errorKey = Key('msx_input_error');
  static const clearKey = Key('msx_input_clear');
  static const stepUpKey = Key('msx_input_step_up');
  static const stepDownKey = Key('msx_input_step_down');
  static const countKey = Key('msx_input_count');
  static const tradeHintKey = Key('msx_input_trade_hint');
  static const obscureKey = Key('msx_input_obscure');
  static const leftDropdownKey = Key('msx_input_left_dropdown');
  static const rightDropdownKey = Key('msx_input_right_dropdown');
  static const maxKey = Key('msx_input_max');

  @override
  State<MSXInput> createState() => _MSXInputState();
}

class _MSXInputState extends State<MSXInput> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  var _ownsController = false;
  var _ownsFocus = false;
  var _hovering = false;
  final _leftAnchorKey = GlobalKey();
  final _rightAnchorKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TextEditingController();
    _ownsFocus = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();
    _controller.addListener(_handleChange);
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant MSXInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_handleChange);
      if (_ownsController) {
        _controller.dispose();
      }
      _ownsController = widget.controller == null;
      _controller = widget.controller ?? TextEditingController();
      _controller.addListener(_handleChange);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      _focusNode.removeListener(_handleFocusChange);
      if (_ownsFocus) {
        _focusNode.dispose();
      }
      _ownsFocus = widget.focusNode == null;
      _focusNode = widget.focusNode ?? FocusNode();
      _focusNode.addListener(_handleFocusChange);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleChange);
    _focusNode.removeListener(_handleFocusChange);
    if (_ownsController) {
      _controller.dispose();
    }
    if (_ownsFocus) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _handleChange() {
    if (mounted) {
      setState(() {});
    }
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) {
      _clampCurrentText();
    }
    _handleChange();
  }

  bool get _hasText => _controller.text.isNotEmpty;

  bool get _hasError =>
      widget.errorText != null && widget.errorText!.isNotEmpty;

  bool get _hasLabel => widget.label != null && widget.label!.isNotEmpty;

  bool get _hasHelper => widget.helper != null && widget.helper!.isNotEmpty;

  bool get _isTextarea => widget.type == MSXInputType.textarea;

  /// 右侧是否走加减簇，而不是普通 Right Type
  bool get _isStepperRight {
    switch (widget.rightStyle) {
      case MSXInputRightStyle.stepper:
      case MSXInputRightStyle.textStepper:
      case MSXInputRightStyle.buttonStepper:
        return true;
      case MSXInputRightStyle.none:
      case MSXInputRightStyle.icon:
      case MSXInputRightStyle.dualIcon:
      case MSXInputRightStyle.text:
      case MSXInputRightStyle.textButton:
      case MSXInputRightStyle.dropdown:
      case MSXInputRightStyle.buttonDropdown:
      case MSXInputRightStyle.textIcon:
      case MSXInputRightStyle.textTextButton:
        return false;
    }
  }

  bool get _showStepper =>
      widget.type == MSXInputType.number || _isStepperRight;

  bool get _hasLeftOptions =>
      widget.leftOptions != null && widget.leftOptions!.isNotEmpty;

  bool get _hasRightOptions =>
      widget.rightOptions != null && widget.rightOptions!.isNotEmpty;

  bool get _hasMaxValue =>
      widget.maxValue != null && widget.maxValue!.isNotEmpty;

  MSXInputStatus get _status {
    if (!widget.enabled) {
      return MSXInputStatus.disabled;
    }
    if (_hasError) {
      return MSXInputStatus.error;
    }
    if (_focusNode.hasFocus) {
      return _hasText ? MSXInputStatus.typing : MSXInputStatus.focus;
    }
    if (_hasText) {
      return MSXInputStatus.completed;
    }
    if (_hovering) {
      return MSXInputStatus.hover;
    }
    return MSXInputStatus.idle;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXInputVisual.resolve(widget.type, widget.size);
    final status = _status;

    // 整列：Label / 输入区 / Help，间距 4；只有输入区是录入热区
    return Column(
      key: MSXInput.rootKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_hasLabel) _buildLabel(colors),
        if (_hasLabel) const SizedBox(height: MSXInputVisual.gap),
        MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          child: _buildField(colors, visual, status),
        ),
        if (_hasHelper || _hasError || widget.helperAction != null) ...[
          const SizedBox(height: MSXInputVisual.gap),
          _buildHelp(colors),
        ],
      ],
    );
  }

  Widget _buildLabel(MSXColors colors) {
    final disabled = !widget.enabled;
    final titleColor = disabled ? colors.textDisable : colors.textFirst;
    return Row(
      key: MSXInput.labelKey,
      children: [
        Expanded(
          child: Row(
            children: [
              if (widget.labelRequired)
                Padding(
                  padding:
                      const EdgeInsets.only(right: MSXUIConstants.spacing4),
                  child: Text(
                    '*',
                    style: colors.textError.s10W400.copyWith(
                      fontSize: MSXInputVisual.requiredSize,
                      height: 1,
                    ),
                  ),
                ),
              Flexible(
                child: Text(
                  widget.label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: titleColor.s14W400
                      .copyWith(height: MSXInputVisual.lineHeight),
                ),
              ),
              if (widget.labelInfo) ...[
                const SizedBox(width: MSXUIConstants.spacing4),
                _tintIcon(
                  MSXInputVisual.infoAsset,
                  MSXInputVisual.infoSize,
                  colors.textSecond,
                  widget.onLabelInfoTap,
                ),
              ],
              if (widget.labelDescription != null &&
                  widget.labelDescription!.isNotEmpty) ...[
                const SizedBox(width: MSXUIConstants.spacing4),
                Text(
                  widget.labelDescription!,
                  style: colors.textSecond.s14W400
                      .copyWith(height: MSXInputVisual.lineHeight),
                ),
              ],
            ],
          ),
        ),
        if (widget.labelSuffix != null && widget.labelSuffix!.isNotEmpty)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled ? widget.onLabelSuffixTap : null,
            child: Text(
              widget.labelSuffix!,
              style: colors.textFirst.s14W400
                  .copyWith(height: MSXInputVisual.lineHeight),
            ),
          ),
      ],
    );
  }

  Widget _buildField(
    MSXColors colors,
    MSXInputVisual visual,
    MSXInputStatus status,
  ) {
    final borderColor = _borderColor(colors, status);
    final radius =
        _isTextarea ? MSXInputVisual.textareaRadius : MSXInputVisual.radius;
    return AnimatedContainer(
      key: MSXInput.fieldKey,
      duration: const Duration(milliseconds: 120),
      height: _isTextarea ? null : visual.height,
      constraints: _isTextarea
          ? const BoxConstraints(minHeight: MSXInputVisual.textareaMinHeight)
          : null,
      padding: EdgeInsets.only(
        left: visual.horizontalPadding,
        right: _showStepper ? 0 : visual.horizontalPadding,
        top: _isTextarea ? MSXUIConstants.px_12 : 0,
        bottom: _isTextarea ? MSXUIConstants.px_12 : 0,
      ),
      decoration: BoxDecoration(
        color: colors.bgInput,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? Colors.transparent,
          width: 1,
        ),
      ),
      child: _isTextarea
          ? _textareaBody(colors, visual, status)
          : _singleBody(colors, visual, status),
    );
  }

  Widget _singleBody(
    MSXColors colors,
    MSXInputVisual visual,
    MSXInputStatus status,
  ) {
    final gap = widget.type == MSXInputType.login
        ? MSXInputVisual.loginGap
        : MSXInputVisual.innerGap;
    return Row(
      children: [
        if (widget.leftStyle != MSXInputLeftStyle.none) ...[
          _buildLeft(colors, visual),
          SizedBox(width: gap),
        ],
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled ? () => _focusNode.requestFocus() : null,
            child: _buildEditor(colors, visual, status),
          ),
        ),
        if (_showClear(status)) ...[
          SizedBox(width: gap),
          _tintIcon(
            MSXInputVisual.clearAsset,
            visual.iconSize,
            colors.textThird,
            _onClear,
            key: MSXInput.clearKey,
          ),
        ],
        if (widget.showObscure) ...[
          SizedBox(width: gap),
          _tintIcon(
            widget.obscureText
                ? MSXInputVisual.showAsset
                : MSXInputVisual.hideAsset,
            visual.iconSize,
            widget.enabled ? colors.textFirst : colors.textDisable,
            widget.enabled ? widget.onObscureTap : null,
            key: MSXInput.obscureKey,
          ),
        ],
        if (widget.rightStyle != MSXInputRightStyle.none &&
            !_isStepperRight) ...[
          SizedBox(width: gap),
          _buildRight(colors, visual),
        ],
        if (_showStepper) ...[
          SizedBox(width: gap),
          _buildStepperCluster(colors, visual),
        ],
      ],
    );
  }

  Widget _textareaBody(
    MSXColors colors,
    MSXInputVisual visual,
    MSXInputStatus status,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: MSXInputVisual.textareaMinHeight - MSXUIConstants.px_24,
          child: _buildEditor(colors, visual, status, textarea: true),
        ),
        if (widget.maxLength != null) ...[
          const SizedBox(height: MSXInputVisual.innerGap),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${_controller.text.length}/${widget.maxLength}',
              key: MSXInput.countKey,
              style: (status == MSXInputStatus.disabled
                      ? colors.textDisable
                      : colors.textThird)
                  .s10W500
                  .copyWith(height: MSXInputVisual.lineHeight),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEditor(
    MSXColors colors,
    MSXInputVisual visual,
    MSXInputStatus status, {
    bool textarea = false,
  }) {
    final disabled = status == MSXInputStatus.disabled;
    final valueColor = disabled ? colors.textDisable : colors.textFirst;
    final hintColor = disabled ? colors.textDisable : colors.textThird;
    final isTradeFilled = widget.type == MSXInputType.trade &&
        (status == MSXInputStatus.typing ||
            status == MSXInputStatus.completed ||
            status == MSXInputStatus.error) &&
        (widget.tradeHint != null && widget.tradeHint!.isNotEmpty);
    final style = _fieldStyle(valueColor, visual, textarea);
    final hintStyle = _fieldStyle(hintColor, visual, textarea);

    Widget field = TextField(
      controller: _controller,
      focusNode: _focusNode,
      enabled: widget.enabled,
      obscureText: widget.obscureText,
      maxLines: textarea ? null : 1,
      expands: textarea,
      maxLength: textarea ? widget.maxLength : null,
      keyboardType: widget.keyboardType ??
          (widget.type == MSXInputType.number
              ? const TextInputType.numberWithOptions(decimal: true)
              : textarea
                  ? TextInputType.multiline
                  : TextInputType.text),
      inputFormatters: widget.inputFormatters,
      cursorWidth: MSXInputVisual.cursorWidth,
      cursorColor: colors.primary,
      style: style,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        counterText: '',
        hintText: isTradeFilled ? null : widget.hint,
        hintStyle: hintStyle,
      ),
    );

    if (!isTradeFilled) {
      return field;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.tradeHint!,
          key: MSXInput.tradeHintKey,
          style: hintColor.s12W400.copyWith(height: MSXInputVisual.lineHeight),
        ),
        field,
      ],
    );
  }

  TextStyle _fieldStyle(Color color, MSXInputVisual visual, bool textarea) {
    final medium = !textarea && widget.type != MSXInputType.textarea;
    if (visual.fontSize >= MSXUIConstants.textSize16) {
      return (medium ? color.s16W500 : color.s16W400)
          .copyWith(height: MSXInputVisual.lineHeight);
    }
    if (visual.fontSize <= MSXUIConstants.textSize12) {
      return (medium ? color.s12W500 : color.s12W400)
          .copyWith(height: MSXInputVisual.lineHeight);
    }
    return (medium ? color.s14W500 : color.s14W400)
        .copyWith(height: MSXInputVisual.lineHeight);
  }

  MSXInputOption? _optionOf(List<MSXInputOption>? options, String? value) {
    if (options == null || value == null) {
      return null;
    }
    for (final option in options) {
      if (option.value == value) {
        return option;
      }
    }
    return null;
  }

  String? _optionLabel(
      List<MSXInputOption>? options, String? value, String? fallback) {
    return _optionOf(options, value)?.label ?? fallback;
  }

  Widget? _optionLeading(
      MSXInputOption? option, Widget? fallback, double size) {
    if (option?.leading != null) {
      return option!.leading;
    }
    if (fallback != null) {
      return fallback;
    }
    if (option?.icon != null && option!.icon!.isNotEmpty) {
      return SvgPicture.asset(option.icon!, width: size, height: size);
    }
    return null;
  }

  /// 弹出调用方传入的选项；选中后只回调，不写死默认列表
  Future<void> _openDropdown({
    required GlobalKey anchorKey,
    required List<MSXInputOption> options,
    required ValueChanged<MSXInputOption>? onChanged,
    VoidCallback? onTap,
  }) async {
    onTap?.call();
    if (!widget.enabled || options.isEmpty) {
      return;
    }
    final showIcon =
        options.any((item) => item.icon != null && item.icon!.isNotEmpty);
    final size = widget.size == MSXInputSize.small
        ? MSXDropdownMenuSize.s32
        : MSXDropdownMenuSize.s40;
    await showMSXDropdownMenu(
      context,
      anchorKey: anchorKey,
      size: size,
      showIcon: showIcon,
      items: [
        for (final option in options)
          MSXDropdownMenuItem(
            label: option.label,
            icon: option.icon,
            onTap: () => onChanged?.call(option),
          ),
      ],
    );
  }

  void _onLeftAccessoryTap() {
    if (_hasLeftOptions) {
      _openDropdown(
        anchorKey: _leftAnchorKey,
        options: widget.leftOptions!,
        onChanged: widget.onLeftChanged,
        onTap: widget.onLeftTap,
      );
      return;
    }
    widget.onLeftTap?.call();
  }

  void _onRightDropdownTap() {
    if (_hasRightOptions) {
      _openDropdown(
        anchorKey: _rightAnchorKey,
        options: widget.rightOptions!,
        onChanged: widget.onRightChanged,
        onTap: widget.onRightTap,
      );
      return;
    }
    widget.onRightTap?.call();
  }

  String _formatNumber(num value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toString();
  }

  /// 夹到调用方 min/max；未传 min 时步进仍不落到负数
  num _clampNumber(num value, {bool floorZero = false}) {
    var result = value;
    final min = widget.min ?? (floorZero ? 0 : null);
    if (min != null && result < min) {
      result = min;
    }
    if (widget.max != null && result > widget.max!) {
      result = widget.max!;
    }
    return result;
  }

  void _setNumber(num value) {
    final text = _formatNumber(value);
    if (_controller.text == text) {
      return;
    }
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.onChanged?.call(text);
  }

  void _clampCurrentText() {
    if (widget.min == null && widget.max == null) {
      return;
    }
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      return;
    }
    final parsed = num.tryParse(raw);
    if (parsed == null) {
      return;
    }
    _setNumber(_clampNumber(parsed));
  }

  /// 对本框数字做加减：空值按 0，再夹到 min/max
  void _applyStep(num delta) {
    if (!widget.enabled) {
      return;
    }
    final raw = _controller.text.trim();
    final current = raw.isEmpty ? 0 : (num.tryParse(raw) ?? 0);
    _setNumber(_clampNumber(current + delta, floorZero: true));
  }

  /// 用调用方传入的最大数量回填，并夹到 min/max
  void _fillMax() {
    if (!widget.enabled) {
      return;
    }
    if (_hasMaxValue) {
      final parsed = num.tryParse(widget.maxValue!);
      if (parsed != null) {
        _setNumber(_clampNumber(parsed, floorZero: true));
      } else {
        final value = widget.maxValue!;
        _controller.value = TextEditingValue(
          text: value,
          selection: TextSelection.collapsed(offset: value.length),
        );
        widget.onChanged?.call(value);
      }
    }
    widget.onRightButtonTap?.call();
  }

  /// 左侧配件：图标 / 下拉；有选项时点击弹出调用方列表
  Widget _buildLeft(MSXColors colors, MSXInputVisual visual) {
    final textColor = widget.enabled ? colors.textFirst : colors.textDisable;
    final showIcon = widget.leftStyle == MSXInputLeftStyle.icon ||
        widget.leftStyle == MSXInputLeftStyle.iconDropdown ||
        widget.type == MSXInputType.login;
    final showDropdown = widget.leftStyle == MSXInputLeftStyle.dropdown ||
        widget.leftStyle == MSXInputLeftStyle.iconDropdown ||
        widget.type == MSXInputType.login;
    final iconSize = widget.type == MSXInputType.login
        ? MSXInputVisual.flagSize
        : visual.iconSize;
    final selected = _optionOf(widget.leftOptions, widget.leftValue);
    final leading = _optionLeading(selected, widget.leftIcon, iconSize);
    final label =
        _optionLabel(widget.leftOptions, widget.leftValue, widget.leftText);
    return KeyedSubtree(
      key: _leftAnchorKey,
      child: GestureDetector(
        key: MSXInput.leftDropdownKey,
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _onLeftAccessoryTap : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon && leading != null)
              SizedBox(width: iconSize, height: iconSize, child: leading),
            if (showIcon && leading != null && showDropdown)
              const SizedBox(width: MSXInputVisual.innerGap),
            if (showDropdown && label != null && label.isNotEmpty) ...[
              Text(
                label,
                style: (widget.type == MSXInputType.login
                        ? textColor.s16W500
                        : textColor.s14W500)
                    .copyWith(height: MSXInputVisual.lineHeight),
              ),
              SizedBox(
                width: widget.type == MSXInputType.login
                    ? MSXUIConstants.spacing4
                    : MSXUIConstants.spacing2,
              ),
              _tintIcon(
                MSXInputVisual.collapseAsset,
                visual.dropdownIconSize,
                textColor,
                null,
              ),
            ],
            if (showDropdown) ...[
              const SizedBox(width: MSXInputVisual.innerGap),
              Container(
                width: 1,
                height: MSXInputVisual.dividerSize,
                color: colors.borderDefault,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRight(MSXColors colors, MSXInputVisual visual) {
    final style = widget.rightStyle;
    final textColor = widget.enabled ? colors.textFirst : colors.textDisable;
    final muted = widget.enabled ? colors.textThird : colors.textDisable;
    final brand = widget.enabled ? colors.textBrand : colors.textDisable;
    final rightLabel =
        _optionLabel(widget.rightOptions, widget.rightValue, widget.rightText);
    Widget? icon = widget.rightIcon ??
        _tintIcon(
          MSXInputVisual.editAsset,
          visual.iconSize,
          textColor,
          null,
        );
    if (style == MSXInputRightStyle.icon) {
      return GestureDetector(
        onTap: widget.enabled ? widget.onRightTap : null,
        child: icon,
      );
    }
    if (style == MSXInputRightStyle.dualIcon) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(onTap: widget.onRightTap, child: icon),
          const SizedBox(width: MSXUIConstants.spacing8),
          Container(width: 1, height: 16, color: colors.borderDefault),
          const SizedBox(width: MSXUIConstants.spacing8),
          GestureDetector(
            onTap: widget.onRightButtonTap,
            child: widget.rightSecondIcon ?? icon,
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (style == MSXInputRightStyle.text ||
            style == MSXInputRightStyle.textIcon ||
            style == MSXInputRightStyle.textTextButton)
          Text(
            widget.rightText ?? '',
            style: (style == MSXInputRightStyle.text ? muted : textColor)
                .s14W400
                .copyWith(height: MSXInputVisual.lineHeight),
          ),
        if (style == MSXInputRightStyle.textButton) _maxButton(brand),
        if (style == MSXInputRightStyle.textTextButton ||
            style == MSXInputRightStyle.buttonDropdown) ...[
          if (style == MSXInputRightStyle.buttonDropdown) _maxButton(brand),
          const SizedBox(width: MSXInputVisual.loginGap),
          Container(width: 1, height: 16, color: colors.borderDefault),
          const SizedBox(width: MSXInputVisual.loginGap),
          if (style == MSXInputRightStyle.textTextButton) _maxButton(brand),
        ],
        if (style == MSXInputRightStyle.textIcon) ...[
          const SizedBox(width: MSXInputVisual.innerGap),
          icon,
        ],
        if (style == MSXInputRightStyle.dropdown ||
            style == MSXInputRightStyle.buttonDropdown)
          _rightDropdown(visual, textColor, rightLabel),
      ],
    );
  }

  Widget _maxButton(Color brand) {
    return GestureDetector(
      key: MSXInput.maxKey,
      behavior: HitTestBehavior.opaque,
      onTap: widget.enabled ? _fillMax : null,
      child: Text(
        widget.rightButton ?? '',
        style: brand.s14W400.copyWith(height: MSXInputVisual.lineHeight),
      ),
    );
  }

  Widget _rightDropdown(
    MSXInputVisual visual,
    Color textColor,
    String? label,
  ) {
    return KeyedSubtree(
      key: _rightAnchorKey,
      child: GestureDetector(
        key: MSXInput.rightDropdownKey,
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _onRightDropdownTap : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label ?? '',
              style:
                  textColor.s14W400.copyWith(height: MSXInputVisual.lineHeight),
            ),
            const SizedBox(width: MSXUIConstants.spacing2),
            _tintIcon(
              MSXInputVisual.collapseAsset,
              visual.dropdownIconSize,
              textColor,
              null,
            ),
          ],
        ),
      ),
    );
  }

  /// 右侧加减簇：可选文字/按钮 + 28 宽步进区
  Widget _buildStepperCluster(MSXColors colors, MSXInputVisual visual) {
    final style = widget.rightStyle;
    final textColor = widget.enabled ? colors.textFirst : colors.textDisable;
    final brand = widget.enabled ? colors.textBrand : colors.textDisable;
    final showText = style == MSXInputRightStyle.textStepper &&
        widget.rightText != null &&
        widget.rightText!.isNotEmpty;
    final showButton = style == MSXInputRightStyle.buttonStepper &&
        widget.rightButton != null &&
        widget.rightButton!.isNotEmpty;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showText)
          Text(
            widget.rightText!,
            style:
                textColor.s14W400.copyWith(height: MSXInputVisual.lineHeight),
          ),
        if (showButton) _maxButton(brand),
        if (showText || showButton)
          const SizedBox(width: MSXInputVisual.innerGap),
        _buildStepper(colors, visual),
      ],
    );
  }

  /// 数字框右侧增减区：竖线分割，上加下减
  Widget _buildStepper(MSXColors colors, MSXInputVisual visual) {
    final iconColor = widget.enabled ? colors.textSecond : colors.textDisable;
    return SizedBox(
      width: visual.stepperWidth,
      height: visual.height,
      child: Row(
        children: [
          Container(width: 1, color: colors.textDisable),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: GestureDetector(
                    key: MSXInput.stepUpKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.enabled
                        ? () {
                            _applyStep(widget.step);
                            widget.onStepUp?.call();
                          }
                        : null,
                    child: Center(
                      child: _tintIcon(
                        MSXInputVisual.expandAsset,
                        visual.stepperIconSize,
                        iconColor,
                        null,
                      ),
                    ),
                  ),
                ),
                Container(height: 1, color: colors.textDisable),
                Expanded(
                  child: GestureDetector(
                    key: MSXInput.stepDownKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.enabled
                        ? () {
                            _applyStep(-widget.step);
                            widget.onStepDown?.call();
                          }
                        : null,
                    child: Center(
                      child: _tintIcon(
                        MSXInputVisual.collapseAsset,
                        visual.stepperIconSize,
                        iconColor,
                        null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelp(MSXColors colors) {
    if (_hasError) {
      return Row(
        key: MSXInput.errorKey,
        children: [
          Expanded(
            child: Text(
              widget.errorText!,
              style: colors.textError.s12W400
                  .copyWith(height: MSXInputVisual.lineHeight),
            ),
          ),
          if (widget.helperAction != null && widget.helperAction!.isNotEmpty)
            GestureDetector(
              onTap: widget.enabled ? widget.onHelperActionTap : null,
              child: Text(
                widget.helperAction!,
                style: colors.textBrand.s12W400
                    .copyWith(height: MSXInputVisual.lineHeight),
              ),
            ),
        ],
      );
    }
    Widget text = Text(
      widget.helper ?? '',
      key: MSXInput.helperKey,
      style:
          colors.textSecond.s12W400.copyWith(height: MSXInputVisual.lineHeight),
    );
    if (widget.helperUnderline) {
      text = CustomPaint(
        painter: _MSXInputDashPainter(colors.borderDefault),
        child: text,
      );
    }
    return Row(
      children: [
        text,
        if (widget.helperInfo) ...[
          const SizedBox(width: MSXUIConstants.spacing4),
          _tintIcon(
            MSXInputVisual.infoAsset,
            MSXInputVisual.infoSize,
            colors.textSecond,
            null,
          ),
        ],
        if (widget.helperDescription != null &&
            widget.helperDescription!.isNotEmpty) ...[
          const SizedBox(width: MSXInputVisual.innerGap),
          Text(
            widget.helperDescription!,
            style: colors.textFirst.s12W400
                .copyWith(height: MSXInputVisual.lineHeight),
          ),
        ],
        if (widget.helperAction != null && widget.helperAction!.isNotEmpty) ...[
          const SizedBox(width: MSXInputVisual.innerGap),
          GestureDetector(
            onTap: widget.enabled ? widget.onHelperActionTap : null,
            child: Text(
              widget.helperAction!,
              style: colors.textBrand.s12W400
                  .copyWith(height: MSXInputVisual.lineHeight),
            ),
          ),
        ],
      ],
    );
  }

  bool _showClear(MSXInputStatus status) {
    return widget.showClear &&
        widget.enabled &&
        widget.type != MSXInputType.number &&
        status == MSXInputStatus.typing;
  }

  Color? _borderColor(MSXColors colors, MSXInputStatus status) {
    switch (status) {
      case MSXInputStatus.error:
        return colors.textError;
      case MSXInputStatus.hover:
      case MSXInputStatus.focus:
      case MSXInputStatus.typing:
        return colors.borderInput;
      case MSXInputStatus.idle:
      case MSXInputStatus.completed:
      case MSXInputStatus.disabled:
        return null;
    }
  }

  void _onClear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  Widget _tintIcon(
    String asset,
    double size,
    Color color,
    VoidCallback? onTap, {
    Key? key,
  }) {
    Widget icon = SvgPicture.asset(
      asset,
      key: key,
      width: size,
      height: size,
      fit: BoxFit.contain,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
    if (onTap != null) {
      icon = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: icon,
      );
    }
    return SizedBox(width: size, height: size, child: icon);
  }
}

class _MSXInputDashPainter extends CustomPainter {
  const _MSXInputDashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = 0.0;
    final y = size.height - 1;
    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset(x + 2, y), paint);
      x += 4;
    }
  }

  @override
  bool shouldRepaint(covariant _MSXInputDashPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
