import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 高度档，对应 Size=48 / 40 / 32
enum MSXStepperSize {
  /// 48，图标 20，左右 Padding 16
  large,

  /// 40，图标 16，左右 Padding 8
  medium,

  /// 32，图标 16，左右 Padding 8
  small,
}

/// 由焦点、文案和禁用推导，对应 Status
enum MSXStepperStatus {
  /// Normal
  normal,

  /// Pressed：已聚焦但尚未输入
  pressed,

  /// Typing
  typing,

  /// Finished
  finished,

  /// Error
  error,

  /// Disabled
  disabled,
}

/// 尺寸与间距，供渲染与单测共用
class MSXStepperVisual {
  const MSXStepperVisual({
    required this.height,
    required this.horizontalPadding,
    required this.iconSize,
  });

  final double height;
  final double horizontalPadding;
  final double iconSize;

  static const width = 350.0;
  static const radius = MSXUIConstants.radius6;
  static const gap = MSXUIConstants.spacing4;
  static const innerGap = MSXUIConstants.spacing8;
  static const unitGap = MSXUIConstants.spacing4;
  static const lineHeight = 1.3;
  static const minusAsset = 'assets/images/icon/remove.svg';
  static const plusAsset = 'assets/images/icon/add.svg';

  /// 与 MSXInput 一致：主题色光标、2px 宽
  static const cursorWidth = MSXUIConstants.px_2;

  static MSXStepperVisual resolve(MSXStepperSize size) {
    switch (size) {
      case MSXStepperSize.large:
        return const MSXStepperVisual(
          height: MSXUIConstants.px_48,
          horizontalPadding: MSXUIConstants.px_16,
          iconSize: MSXUIConstants.px_20,
        );
      case MSXStepperSize.medium:
        return const MSXStepperVisual(
          height: MSXUIConstants.px_40,
          horizontalPadding: MSXUIConstants.px_8,
          iconSize: MSXUIConstants.px_16,
        );
      case MSXStepperSize.small:
        return const MSXStepperVisual(
          height: MSXUIConstants.px_32,
          horizontalPadding: MSXUIConstants.px_8,
          iconSize: MSXUIConstants.px_16,
        );
    }
  }

  static TextStyle valueStyle(MSXColors colors, {required bool enabled}) {
    final color = enabled ? colors.textFirst : colors.textDisable;
    return color.s14W500.copyWith(height: lineHeight);
  }

  static TextStyle hintStyle(MSXColors colors, {required bool enabled}) {
    final color = enabled ? colors.textThird : colors.textDisable;
    return color.s14W500.copyWith(height: lineHeight);
  }

  static TextStyle labelStyle(MSXColors colors, {required bool enabled}) {
    final color = enabled ? colors.textFirst : colors.textDisable;
    return color.s14W400.copyWith(height: lineHeight);
  }

  static TextStyle helperStyle(MSXColors colors, {required bool enabled}) {
    final color = enabled ? colors.textSecond : colors.textDisable;
    return color.s12W400.copyWith(height: lineHeight);
  }
}

/// 设计系统 Stepper，还原 Figma 左右加减步进器
///
/// 默认 Size=48。文案、单位、区间提示均由调用方传入，组件不写 -20~20 / %。
/// 每次加减步长由 [step] 控制，默认 1，可传 0.1 / 0.01。
class MSXStepper extends StatefulWidget {
  const MSXStepper({
    super.key,
    this.size = MSXStepperSize.large,
    this.value,
    this.min,
    this.max,
    this.step = 1,
    this.fractionDigits,
    this.enabled = true,
    this.hint,
    this.unit,
    this.label,
    this.helper,
    this.errorText,
    this.onChanged,
  });

  final MSXStepperSize size;
  final num? value;
  final num? min;
  final num? max;
  final num step;
  final int? fractionDigits;
  final bool enabled;
  final String? hint;
  final String? unit;
  final String? label;
  final String? helper;
  final String? errorText;
  final ValueChanged<num?>? onChanged;

  static const rootKey = Key('msx_stepper');
  static const fieldKey = Key('msx_stepper_field');
  static const minusKey = Key('msx_stepper_minus');
  static const plusKey = Key('msx_stepper_plus');
  static const labelKey = Key('msx_stepper_label');
  static const helperKey = Key('msx_stepper_helper');
  static const errorKey = Key('msx_stepper_error');
  static const valueKey = Key('msx_stepper_value');

  @override
  State<MSXStepper> createState() => _MSXStepperState();
}

class _MSXStepperState extends State<MSXStepper> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  num? _value;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
    _controller = TextEditingController(text: _formatValue(_value));
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant MSXStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_focusNode.hasFocus) {
      _value = widget.value;
      _controller.text = _formatValue(_value);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  bool get _hasLabel => widget.label != null && widget.label!.isNotEmpty;

  bool get _hasHelper => widget.helper != null && widget.helper!.isNotEmpty;

  bool get _hasError =>
      widget.errorText != null && widget.errorText!.isNotEmpty;

  bool get _hasHint => widget.hint != null && widget.hint!.isNotEmpty;

  bool get _hasUnit => widget.unit != null && widget.unit!.isNotEmpty;

  bool get _hasText => _controller.text.trim().isNotEmpty;

  MSXStepperStatus get _status {
    if (!widget.enabled) {
      return MSXStepperStatus.disabled;
    }
    if (_hasError) {
      return MSXStepperStatus.error;
    }
    if (_focusNode.hasFocus) {
      return _hasText ? MSXStepperStatus.typing : MSXStepperStatus.pressed;
    }
    if (_value != null) {
      return MSXStepperStatus.finished;
    }
    return MSXStepperStatus.normal;
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) {
      _commitText();
    }
    if (mounted) {
      setState(() {});
    }
  }

  /// 展示小数位：优先调用方，否则跟 step（0.1→1 位，0.01→2 位）
  int get _displayDigits {
    if (widget.fractionDigits != null) {
      return widget.fractionDigits!;
    }
    return _decimalPlaces(widget.step);
  }

  int _decimalPlaces(num value) {
    if (value % 1 == 0) {
      return 0;
    }
    final raw = value.toString();
    final dot = raw.indexOf('.');
    if (dot < 0) {
      return 0;
    }
    return raw.substring(dot + 1).replaceFirst(RegExp(r'0+$'), '').length;
  }

  num _alignValue(num value) {
    final digits = _displayDigits;
    if (digits <= 0) {
      return value;
    }
    return num.parse(value.toStringAsFixed(digits));
  }

  String _formatValue(num? value) {
    if (value == null) {
      return '';
    }
    final digits = _displayDigits;
    if (digits > 0) {
      return value.toStringAsFixed(digits);
    }
    return value % 1 == 0 ? value.toInt().toString() : value.toString();
  }

  num _clamp(num value) {
    var result = value;
    if (widget.min != null && result < widget.min!) {
      result = widget.min!;
    }
    if (widget.max != null && result > widget.max!) {
      result = widget.max!;
    }
    return result;
  }

  /// 写入夹紧并对齐后的数值，并同步输入框与 onChanged
  void _applyValue(num? value, {bool notify = true}) {
    final next = value == null ? null : _alignValue(_clamp(value));
    final text = _formatValue(next);
    if (_controller.text != text) {
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    if (_value == next) {
      return;
    }
    setState(() {
      _value = next;
    });
    if (notify) {
      widget.onChanged?.call(next);
    }
  }

  /// 优先解析当前输入，避免加减仍按未提交的旧 _value
  num? _displayedValue() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      return _value;
    }
    return num.tryParse(raw) ?? _value;
  }

  void _commitText() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      _applyValue(null);
      return;
    }
    final parsed = num.tryParse(raw);
    if (parsed == null) {
      _applyValue(_value, notify: false);
      return;
    }
    _applyValue(parsed);
  }

  /// 先吃进当前输入再步进，并在已达边界时不再越界
  void _stepBy(num delta) {
    if (!widget.enabled) {
      return;
    }
    final current = _displayedValue() ?? 0;
    final next = _alignValue(current + delta);
    if (widget.min != null && next < widget.min!) {
      _applyValue(widget.min);
      return;
    }
    if (widget.max != null && next > widget.max!) {
      _applyValue(widget.max);
      return;
    }
    _applyValue(next);
  }

  bool get _canMinus {
    if (!widget.enabled) {
      return false;
    }
    if (widget.min == null) {
      return true;
    }
    return (_displayedValue() ?? 0) > widget.min!;
  }

  bool get _canPlus {
    if (!widget.enabled) {
      return false;
    }
    if (widget.max == null) {
      return true;
    }
    return (_displayedValue() ?? 0) < widget.max!;
  }

  Color? _borderColor(MSXColors colors) {
    switch (_status) {
      case MSXStepperStatus.error:
        return colors.textError;
      case MSXStepperStatus.pressed:
      case MSXStepperStatus.typing:
        return colors.borderInput;
      case MSXStepperStatus.normal:
      case MSXStepperStatus.finished:
      case MSXStepperStatus.disabled:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXStepperVisual.resolve(widget.size);
    return Column(
      key: MSXStepper.rootKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_hasLabel)
          Text(
            widget.label!,
            key: MSXStepper.labelKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MSXStepperVisual.labelStyle(
              colors,
              enabled: widget.enabled,
            ),
          ),
        if (_hasLabel) const SizedBox(height: MSXStepperVisual.gap),
        _buildField(colors, visual),
        if (_hasError || _hasHelper) ...[
          const SizedBox(height: MSXStepperVisual.gap),
          _buildHelp(colors),
        ],
      ],
    );
  }

  /// 输入区：减号、居中数值/提示+单位、加号
  Widget _buildField(MSXColors colors, MSXStepperVisual visual) {
    final border = _borderColor(colors);
    return GestureDetector(
      onTap: widget.enabled ? () => _focusNode.requestFocus() : null,
      child: AnimatedContainer(
        key: MSXStepper.fieldKey,
        duration: const Duration(milliseconds: 120),
        height: visual.height,
        padding: EdgeInsets.symmetric(horizontal: visual.horizontalPadding),
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(MSXStepperVisual.radius),
          border: Border.all(
            color: border ?? Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            _iconButton(
              colors: colors,
              visual: visual,
              asset: MSXStepperVisual.minusAsset,
              key: MSXStepper.minusKey,
              enabled: _canMinus,
              onTap: () => _stepBy(-widget.step),
            ),
            const SizedBox(width: MSXStepperVisual.innerGap),
            Expanded(child: _buildValue(colors)),
            const SizedBox(width: MSXStepperVisual.innerGap),
            _iconButton(
              colors: colors,
              visual: visual,
              asset: MSXStepperVisual.plusAsset,
              key: MSXStepper.plusKey,
              enabled: _canPlus,
              onTap: () => _stepBy(widget.step),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconButton({
    required MSXColors colors,
    required MSXStepperVisual visual,
    required String asset,
    required Key key,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    final color = enabled ? colors.textFirst : colors.textDisable;
    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : () {},
      child: SvgPicture.asset(
        asset,
        width: visual.iconSize,
        height: visual.iconSize,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      ),
    );
  }

  /// 居中数值：空且未聚焦显示 hint，右侧跟调用方单位
  Widget _buildValue(MSXColors colors) {
    final enabled = widget.enabled;
    final showHint = !_hasText && !_focusNode.hasFocus && _hasHint;
    final measureText =
        _hasText ? _controller.text : (showHint ? widget.hint! : '0');
    final style = showHint
        ? MSXStepperVisual.hintStyle(colors, enabled: enabled)
        : MSXStepperVisual.valueStyle(colors, enabled: enabled);
    final painter = TextPainter(
      text: TextSpan(text: measureText, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: painter.width + 2,
          child: TextField(
            key: MSXStepper.valueKey,
            controller: _controller,
            focusNode: _focusNode,
            enabled: enabled,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
            ],
            cursorColor: colors.primary,
            cursorWidth: MSXStepperVisual.cursorWidth,
            style: style,
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: showHint ? widget.hint : null,
              hintStyle: MSXStepperVisual.hintStyle(colors, enabled: enabled),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _commitText(),
          ),
        ),
        if (_hasUnit) ...[
          const SizedBox(width: MSXStepperVisual.unitGap),
          Text(
            widget.unit!,
            style: MSXStepperVisual.valueStyle(colors, enabled: enabled),
          ),
        ],
      ],
    );
  }

  Widget _buildHelp(MSXColors colors) {
    if (_hasError) {
      return Text(
        widget.errorText!,
        key: MSXStepper.errorKey,
        style: colors.textError.s12W400
            .copyWith(height: MSXStepperVisual.lineHeight),
      );
    }
    return Text(
      widget.helper!,
      key: MSXStepper.helperKey,
      style: MSXStepperVisual.helperStyle(colors, enabled: widget.enabled),
    );
  }
}
