import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';

///author: Wayne.x
class MSXAmountInputField extends StatefulWidget {
  final bool? autoFocus;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final int decimalPlace;
  final bool readOnly;
  final bool showCursor;
  final FocusNode? focusNode;
  final TextEditingController? controller;

  const MSXAmountInputField(
      {Key? key,
      this.initialValue,
      this.onChanged,
      this.hintText,
      this.autoFocus,
      this.decimalPlace = 4,
      this.controller,
      this.focusNode,
      this.readOnly = false,
      this.showCursor = false})
      : super(key: key);

  @override
  State<MSXAmountInputField> createState() => MSX_AmountInputFieldState();
}

class MSX_AmountInputFieldState extends State<MSXAmountInputField> {
  late TextEditingController _controller;
  double _fontSize = 44;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController(text: widget.initialValue ?? '');
    _controller.addListener(_formatAmount);
    _controller.addListener(_scrollToEnd);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_formatAmount);
    _controller.removeListener(_scrollToEnd);
    _controller.dispose();
    super.dispose();
  }

  /// 提供给外部调用的清空方法
  void clear() {
    _controller.clear();
    widget.onChanged?.call('');
    setState(() {}); // 触发重绘
  }

  void _formatAmount() {
    String original = _controller.text;
    // 如果以 "." 开头，自动补 0
    if (original.startsWith('.')) {
      original = '0$original';
    }

    // 保留数字和小数点
    String numeric = original.replaceAll(RegExp(r'[^\d.]'), '');

    // 保留第一个小数点，其余删除
    int firstDot = numeric.indexOf('.');
    if (firstDot >= 0) {
      numeric =
          numeric.substring(0, firstDot + 1) + numeric.substring(firstDot + 1).replaceAll('.', '');
    }

    if (numeric.startsWith('0') && numeric.length > 1 && !numeric.startsWith('0.')) {
      numeric = '0';
    }

    // 暂存是否是以 "." 结尾（用户刚输入）
    bool endsWithDot = numeric.endsWith('.') && !numeric.endsWith('..');

    List<String> parts = numeric.split('.');
    String integerPart = parts[0];
    String decimalPart = parts.length > 1 ? parts[1] : '';

    String formattedInteger = _formatWithComma(integerPart);

    if (decimalPart.length > widget.decimalPlace) {
      decimalPart = decimalPart.substring(0, widget.decimalPlace);
    }

    String formatted = '';
    if (decimalPart.isNotEmpty) {
      formatted = '$formattedInteger.$decimalPart';
    } else if (endsWithDot) {
      formatted = '$formattedInteger.';
    } else {
      formatted = formattedInteger;
    }

    if (formatted != original) {
      _controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }

    setState(() {
      _fontSize = (64 - (formatted.length - 4) * 1.5).clamp(18, 64);
    });

    if (widget.onChanged != null) {
      if (formatted != _controller.text) {
        _controller.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
      widget.onChanged!(formatted);
    }
  }

  String _formatWithComma(String s) {
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      int posFromRight = s.length - i;
      buffer.write(s[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      textAlignVertical: TextAlignVertical.center,
      // 文字垂直居中
      cursorHeight: _fontSize * 1,
      scrollController: _scrollController,
      focusNode: widget.focusNode,
      readOnly: widget.readOnly,
      showCursor: false,
      autofocus: widget.autoFocus ?? false,
      controller: _controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(
          fontSize: _fontSize,
          fontWeight: MSXFontWeightXT.w500,
          color: context.cvColors().textFirst),
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        hintText: widget.hintText ?? context.l10n().msx_pay_enter_amount,
        border: InputBorder.none,
        hintStyle: TextStyle(
          color: context.cvColors().textDisable, // 设置 hintText 的颜色
          fontSize: 64,
          fontWeight: MSXFontWeightXT.w500,
        ),
      ),
    );
  }
}

class MSXAmountWithUnitField extends StatefulWidget {
  final String unit;
  final bool? autoFocus;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final int decimalPlace;
  final TextEditingController controller;
  final double width;
  final bool readOnly;
  final bool showCursor;
  final FocusNode? focusNode;
  final String? defaultText;
  final Color? unitColor;
  final Color? placeHolderColor;
  final TextAlign textAlign;
  final double textMaxFontSize;
  final double textMinFontSize;

  MSXAmountWithUnitField({
    Key? key,
    this.initialValue,
    this.onChanged,
    this.hintText,
    this.autoFocus,
    this.decimalPlace = 0,
    this.defaultText,
    this.focusNode,
    this.placeHolderColor,
    this.readOnly = false,
    this.showCursor = false,
    this.unitColor,
    this.textAlign = TextAlign.end,
    this.textMaxFontSize = 64,
    this.textMinFontSize = 25,
    required this.controller,
    required this.unit,
    required this.width,
  }) : super(key: key);

  @override
  State<MSXAmountWithUnitField> createState() => MSX_AmountWithUnitFieldState();
}

///author: Wayne.x
class MSX_AmountWithUnitFieldState extends State<MSXAmountWithUnitField> {
  final ScrollController _scrollController = ScrollController();

  double _textEnd = 0;
  double _fontSize = 0;
  double _cacheFontSize = 0;
  double _newFontSize = 0;
  double _textFileWidth = 39;
  bool _initLayout = false;
  double _maxTextFieldWidth = 0;
  double _minTextFieldWidth = 0;
  double _placeholderFontSize = 32;

  double _hintTextWidth = 39;
  double _unitTextWidth = 162;
  final _margin = 0.0;
  double _totalX = 0.0;
  double _initTotalX = 0.0;
  int _maxStringLength = 0;
  int _minStringLength = 0;

  bool _fontSizeChangedLayoutIng = false;
  double _xForMaxFont = 10;
  bool _notLayoutInputTextFiledJustFormat = false;

  @override
  void initState() {
    super.initState();
    _fontSize = widget.textMaxFontSize;
    _newFontSize = _fontSize;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.addListener(_scrollToEnd);

      if (widget.defaultText != null) {
        _formatAmount(initValue: widget.defaultText);
      }

      if (widget.hintText.isEmptyOrNull) {
        _hintTextWidth = 0;
      }

      if (widget.unit.isEmpty) {
        _unitTextWidth = 0;
        _notLayoutInputTextFiledJustFormat = true;
        widget.controller.addListener(_formatAmountAndCallBack);
      } else {
        _minTextFieldWidth = 1;
        widget.controller.addListener(_updateTextWidth);
      }

      if (!_initLayout) {
        _updateTextWidth();
      }
    });

    // _updateTextWidth();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_formatAmountAndCallBack);
    widget.controller.removeListener(_updateTextWidth);
    widget.controller.removeListener(_scrollToEnd);
    widget.controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _formatAmountAndCallBack() {
    _formatAmount();
    final text = widget.controller.text;
    if (widget.onChanged != null) {
      widget.onChanged?.call(text);
    }
  }

  void _updateTextWidth({bool justLayoutFontSize = false, double changeToNewFont = -1}) {
    _initLayout = true;
    if (_newFontSize != _fontSize || justLayoutFontSize) {
      _cacheFontSize = _fontSize;
      _fontSize = _newFontSize;
    }

    if (_unitTextWidth < 1 ||
        _hintTextWidth < 1 ||
        _cacheFontSize != _fontSize ||
        justLayoutFontSize) {
      final painter = TextPainter(
        text: TextSpan(
          text: widget.hintText ?? context.l10n().msx_pay_enter_amount,
          style: TextStyle(
            fontSize: _placeholderFontSize,
            fontWeight: MSXFontWeightXT.w700,
          ),
        ),
        maxLines: 1,
        textScaler: MediaQuery.of(context).textScaler,
        textDirection: TextDirection.ltr,
      )..layout();
      _hintTextWidth = painter.width;

      final painter2 = TextPainter(
        text: TextSpan(
          text: widget.unit,
          style: TextStyle(
            fontSize: _fontSize,
            fontWeight: MSXFontWeightXT.w700,
          ),
        ),
        maxLines: 1,
        textScaler: MediaQuery.of(context).textScaler,
        textDirection: TextDirection.ltr,
      )..layout();
      _unitTextWidth = painter2.width.ceil().toDouble();
      _unitTextWidth = _unitTextWidth > widget.width * 0.6 ? widget.width * 0.6 : _unitTextWidth;
      _maxTextFieldWidth = widget.width - _unitTextWidth - _margin;
      _cacheFontSize = _fontSize;
    }

    var text = widget.controller.text;
    if (text.isEmptyOrNull) {
      text = widget.hintText ?? context.l10n().msx_pay_enter_amount;
      if (widget.onChanged != null) {
        widget.onChanged?.call('');
      }
    } else {
      if (justLayoutFontSize == false) {
        _formatAmount();
      }
      text = widget.controller.text;
      if (widget.onChanged != null) {
        widget.onChanged?.call(text);
      }
    }
    final layoutText = text.replaceAll(RegExp(r'[137]'), '5');
    final painter = TextPainter(
      text: TextSpan(
        text: layoutText,
        style: TextStyle(
          fontSize: _fontSize,
          fontWeight: MSXFontWeightXT.w700,
        ),
      ),
      maxLines: 1,
      textScaler: MediaQuery.of(context).textScaler,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: 0, maxWidth: double.infinity);
    double textFieldWidth = 0.0;
    final offsetWidth = _fontSize == widget.textMaxFontSize ? 2 : 4;
    if (widget.controller.text.isNotNullOrEmpty) {
      textFieldWidth = (painter.width + offsetWidth) > _maxTextFieldWidth
          ? _maxTextFieldWidth
          : (painter.width + offsetWidth);
    } else {
      textFieldWidth =
          (painter.width + offsetWidth).clamp(_minTextFieldWidth, _maxTextFieldWidth).toDouble();
    }
    // special handler
    if (textFieldWidth > 0 && textFieldWidth < _maxTextFieldWidth) {
      textFieldWidth += 3.0;
    }

    double left = textFieldWidth + _margin;

    _totalX = (widget.width - _unitTextWidth - _margin - textFieldWidth) * 0.5;
    _totalX = _totalX > 0 ? _totalX : 0.0;

    // for check every phone safe distance for x
    if (justLayoutFontSize = true && changeToNewFont == widget.textMinFontSize) {
      if (_xForMaxFont < _totalX) {
        _xForMaxFont = _totalX + 5;
      } else {
        _xForMaxFont = 10;
      }
    }
    if (_totalX <= 1 && _fontSize != widget.textMinFontSize) {
      _newFontSize = (_fontSize - 1).clamp(widget.textMinFontSize, widget.textMaxFontSize);
      _maxStringLength = text.length;
      if (!_fontSizeChangedLayoutIng) {
        _fontSizeChangedLayoutIng = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _updateTextWidth(justLayoutFontSize: true, changeToNewFont: widget.textMinFontSize);
          _fontSizeChangedLayoutIng = false;
        });
      }
    } else if (_totalX > _xForMaxFont &&
        _fontSize != widget.textMaxFontSize &&
        text.length < _maxStringLength) {
      _newFontSize = (_fontSize + 1).clamp(widget.textMinFontSize, widget.textMaxFontSize);
      _minStringLength = text.length;
      if (!_fontSizeChangedLayoutIng) {
        _fontSizeChangedLayoutIng = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _updateTextWidth(justLayoutFontSize: true);
          _fontSizeChangedLayoutIng = false;
        });
      }
    }

    //

    setState(() {
      _textEnd = left;
      _textFileWidth = textFieldWidth;
    });
  }

  void _formatAmount({String? initValue = null}) {
    String original = widget.controller.text;
    if (initValue != null) {
      original = initValue;
    }
    String displayText = original;
    String numeric = original.replaceAll(RegExp(r'[^\d.]'), '');

    if (widget.decimalPlace == 0) {
      numeric = numeric.replaceAll('.', '');
    }

    if (numeric.startsWith('.')) {
      numeric = '0$numeric';
    }

    int firstDot = numeric.indexOf('.');
    if (firstDot >= 0) {
      numeric =
          numeric.substring(0, firstDot + 1) + numeric.substring(firstDot + 1).replaceAll('.', '');
    }

    if (numeric.startsWith('0') && numeric.length > 1 && !numeric.startsWith('0.')) {
      numeric = '0';
    }

    bool endsWithDot = numeric.endsWith('.') && !numeric.endsWith('..');

    List<String> parts = numeric.split('.');
    String integerPart = parts[0];
    String decimalPart = parts.length > 1 ? parts[1] : '';

    String formattedInteger = _formatWithComma(integerPart);

    if (decimalPart.length > widget.decimalPlace) {
      decimalPart = decimalPart.substring(0, widget.decimalPlace);
    }

    String formatted = '';
    if (decimalPart.isNotEmpty) {
      formatted = '$formattedInteger.$decimalPart';
    } else if (endsWithDot) {
      formatted = '$formattedInteger.';
    } else {
      formatted = formattedInteger;
    }

    if (formatted != displayText) {
      widget.controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }

    // setState(() {
    //   _fontSize = (MAX_FONT_SIZE - (formatted.length - 7) * 1.5)
    //       .clamp(MIN_FONT_SIZE, MAX_FONT_SIZE);
    // });
  }

  String _formatWithComma(String s) {
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      int posFromRight = s.length - i;
      buffer.write(s[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    if (_notLayoutInputTextFiledJustFormat == true) {
      return Container(
        width: widget.width,
        height: 52,
        // color: Colors.yellow,
        child: Center(
          child: TextField(
            scrollController: _scrollController,
            focusNode: widget.focusNode,
            showCursor: widget.showCursor,
            readOnly: widget.readOnly,
            controller: widget.controller,
            autofocus: widget.autoFocus ?? false,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
                fontSize: _fontSize,
                fontWeight: MSXFontWeightXT.w700,
                color: context.cvColors().textFirst,
                height: 1.2),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: widget.hintText ?? context.l10n().msx_pay_enter_amount,
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              hintStyle: TextStyle(
                  color: context.cvColors().textDisable, // 设置 hintText 的颜色
                  fontSize: _fontSize,
                  fontWeight: MSXFontWeightXT.w700),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center, // 确保 Row 水平居中
      children: [
        const Spacer(),
        Container(
          width: _textFileWidth,
          child: Center(
            child: TextField(
              scrollController: _scrollController,
              focusNode: widget.focusNode,
              showCursor: widget.showCursor,
              readOnly: widget.readOnly,
              cursorWidth: 2,
              cursorHeight: _fontSize * 0.8,
              controller: widget.controller,
              autofocus: widget.autoFocus ?? false,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(
                fontSize: _fontSize,
                fontWeight: MSXFontWeightXT.w700,
                color: context.cvColors().textFirst,
              ),
              textAlign: widget.textAlign,
              decoration: InputDecoration(
                hintText: widget.hintText ?? context.l10n().msx_pay_enter_amount,
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                hintStyle: TextStyle(
                    color: widget.placeHolderColor ??
                        context.cvColors().textFirst, // 设置 hintText 的颜色
                    fontSize: _fontSize,
                    fontWeight: MSXFontWeightXT.w500),
              ),
            ),
          ),
        ),
        const SizedBox(
          width: 4,
        ),
        Container(
          // color: Colors.lightBlue,
          child: Center(
              child: Text(
            widget.unit,
            style: TextStyle(
              color: widget.unitColor ?? context.cvColors().textDisable, // 设置 hintText 的颜色
              fontSize: _fontSize,
              fontWeight: MSXFontWeightXT.w500,
            ),
          )),
          // color: Colors.blue,
        ),
        const Spacer(),
      ],
    );
  }
}

///limit 20 input
