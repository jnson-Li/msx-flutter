import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 高度档，对应 Size=40 / 32
enum MSXSearchSize {
  /// 40
  large,

  /// 32
  medium,
}

/// 由焦点和文案推导，对应 Status=默认 / 点击 / 输入中 / 输入完成
enum MSXSearchStatus {
  /// 默认：未聚焦且无文案
  idle,

  /// 点击：已聚焦但尚未输入
  focus,

  /// 输入中：已聚焦且有文案，展示清除
  searching,

  /// 输入完成：失焦且有文案
  completed,
}

/// 尺寸与间距，供渲染与单测共用
class MSXSearchVisual {
  const MSXSearchVisual({
    required this.height,
  });

  final double height;

  /// 内部搜索胶囊宽度，对应指南 358
  static const fieldWidth = 358.0;

  /// Figma 画板宽，含左右 16 页边距
  static const pageWidth = 390.0;

  static const pagePadding = MSXUIConstants.px_16;
  static const radius = MSXUIConstants.radius999;
  static const horizontalPadding = MSXUIConstants.px_12;
  static const iconGap = MSXUIConstants.spacing6;
  static const cancelGap = MSXUIConstants.spacing12;
  static const iconSize = MSXUIConstants.px_20;
  static const fontSize = MSXUIConstants.textSize14;
  static const lineHeight = 1.3;
  static const cursorWidth = MSXUIConstants.px_1_5;
  static const cursorHeight = MSXUIConstants.px_16;
  static const cursorRadius = MSXUIConstants.radius2;

  static const searchAsset = 'assets/images/icon/search.svg';
  static const scanAsset = 'assets/images/icon/scan.svg';
  static const clearAsset = 'assets/images/icon/circle_filled_error.svg';

  static MSXSearchVisual resolve(MSXSearchSize size) {
    switch (size) {
      case MSXSearchSize.large:
        return const MSXSearchVisual(height: MSXUIConstants.px_40);
      case MSXSearchSize.medium:
        return const MSXSearchVisual(height: MSXUIConstants.px_32);
    }
  }

  /// 焦点 + 是否有文案 → Status
  static MSXSearchStatus resolveStatus({
    required bool focused,
    required bool hasText,
  }) {
    if (focused) {
      return hasText ? MSXSearchStatus.searching : MSXSearchStatus.focus;
    }
    return hasText ? MSXSearchStatus.completed : MSXSearchStatus.idle;
  }

  static TextStyle valueStyle(MSXColors colors) {
    return colors.textFirst.s14W400.copyWith(height: lineHeight);
  }

  static TextStyle hintStyle(MSXColors colors) {
    return colors.textThird.s14W400.copyWith(height: lineHeight);
  }

  static TextStyle cancelStyle(MSXColors colors) {
    return colors.textThird.s14W400.copyWith(height: lineHeight);
  }
}

/// 设计系统 Search，还原 Figma 40/32、Cancel、Scan 与四态
///
/// 默认 Size=40、Cancel=False、Scan=False。提示与取消文案由调用方传入，
/// 组件不写 Search / Cancel。扫一扫仅在未输入时展示，输入中替换为清除。
class MSXSearch extends StatefulWidget {
  const MSXSearch({
    super.key,
    this.size = MSXSearchSize.large,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.hint,
    this.cancelText,
    this.showCancel = false,
    this.showScan = false,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onCancel,
    this.onScan,
  });

  final MSXSearchSize size;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? hint;
  final String? cancelText;
  final bool showCancel;
  final bool showScan;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VoidCallback? onCancel;
  final VoidCallback? onScan;

  static const rootKey = Key('msx_search');
  static const fieldKey = Key('msx_search_field');
  static const clearKey = Key('msx_search_clear');
  static const scanKey = Key('msx_search_scan');
  static const cancelKey = Key('msx_search_cancel');

  @override
  State<MSXSearch> createState() => _MSXSearchState();
}

class _MSXSearchState extends State<MSXSearch> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  var _ownsController = false;
  var _ownsFocus = false;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TextEditingController();
    _ownsFocus = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();
    _controller.addListener(_handleChange);
    _focusNode.addListener(_handleChange);
  }

  @override
  void didUpdateWidget(covariant MSXSearch oldWidget) {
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
      _focusNode.removeListener(_handleChange);
      if (_ownsFocus) {
        _focusNode.dispose();
      }
      _ownsFocus = widget.focusNode == null;
      _focusNode = widget.focusNode ?? FocusNode();
      _focusNode.addListener(_handleChange);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleChange);
    _focusNode.removeListener(_handleChange);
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

  bool get _hasText => _controller.text.isNotEmpty;

  bool get _hasHint => widget.hint != null && widget.hint!.isNotEmpty;

  bool get _hasCancelText =>
      widget.cancelText != null && widget.cancelText!.isNotEmpty;

  bool get _showCancel => widget.showCancel && _hasCancelText;

  MSXSearchStatus get _status => MSXSearchVisual.resolveStatus(
        focused: _focusNode.hasFocus,
        hasText: _hasText,
      );

  /// 清除只在输入中出现；扫一扫只在未输入时出现，二者互斥
  bool get _showClear => _status == MSXSearchStatus.searching;

  bool get _showScanIcon =>
      widget.showScan &&
      (_status == MSXSearchStatus.idle || _status == MSXSearchStatus.focus);

  void _onClear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  void _onCancel() {
    _controller.clear();
    _focusNode.unfocus();
    widget.onChanged?.call('');
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXSearchVisual.resolve(widget.size);

    // 整行：胶囊输入区 + 可选 Cancel，间距 12；热区覆盖整颗胶囊
    return Row(
      key: MSXSearch.rootKey,
      children: [
        Expanded(child: _buildField(colors, visual)),
        if (_showCancel) ...[
          const SizedBox(width: MSXSearchVisual.cancelGap),
          _buildCancel(colors),
        ],
      ],
    );
  }

  Widget _buildField(MSXColors colors, MSXSearchVisual visual) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focusNode.requestFocus(),
      child: Container(
        key: MSXSearch.fieldKey,
        height: visual.height,
        padding: const EdgeInsets.symmetric(
          horizontal: MSXSearchVisual.horizontalPadding,
        ),
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(MSXSearchVisual.radius),
        ),
        // 胶囊内：搜索图标、输入区、清除或扫一扫，间距 6
        child: Row(
          children: [
            _tintIcon(
              MSXSearchVisual.searchAsset,
              colors.textThird,
            ),
            const SizedBox(width: MSXSearchVisual.iconGap),
            Expanded(child: _buildEditor(colors)),
            if (_showClear) ...[
              const SizedBox(width: MSXSearchVisual.iconGap),
              _tintIcon(
                MSXSearchVisual.clearAsset,
                colors.textThird,
                onTap: _onClear,
                key: MSXSearch.clearKey,
              ),
            ],
            if (_showScanIcon) ...[
              const SizedBox(width: MSXSearchVisual.iconGap),
              _tintIcon(
                MSXSearchVisual.scanAsset,
                colors.textThird,
                onTap: widget.onScan,
                key: MSXSearch.scanKey,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEditor(MSXColors colors) {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      cursorWidth: MSXSearchVisual.cursorWidth,
      cursorHeight: MSXSearchVisual.cursorHeight,
      cursorRadius: const Radius.circular(MSXSearchVisual.cursorRadius),
      cursorColor: colors.textBrand,
      style: MSXSearchVisual.valueStyle(colors),
      textAlignVertical: TextAlignVertical.center,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        hintText: _hasHint ? widget.hint : null,
        hintStyle: MSXSearchVisual.hintStyle(colors),
      ),
    );
  }

  Widget _buildCancel(MSXColors colors) {
    return GestureDetector(
      key: MSXSearch.cancelKey,
      behavior: HitTestBehavior.opaque,
      onTap: _onCancel,
      child: Text(
        widget.cancelText!,
        style: MSXSearchVisual.cancelStyle(colors),
      ),
    );
  }

  Widget _tintIcon(
    String asset,
    Color color, {
    VoidCallback? onTap,
    Key? key,
  }) {
    Widget icon = SvgPicture.asset(
      asset,
      width: MSXSearchVisual.iconSize,
      height: MSXSearchVisual.iconSize,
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
    return SizedBox(
      key: key,
      width: MSXSearchVisual.iconSize,
      height: MSXSearchVisual.iconSize,
      child: icon,
    );
  }
}
