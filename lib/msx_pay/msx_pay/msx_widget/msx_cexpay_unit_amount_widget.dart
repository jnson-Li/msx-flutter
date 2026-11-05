import 'package:msx/msx_common/msx_common_export.dart';

class MSXPayUnitAmountWidget extends StatefulWidget {
  final TextEditingController controller;
  final double width;
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final String? unitText;
  final Color? unitColor;
  final Color hintColor;
  final FontWeight fontWeight;
  final int decimalPlace;
  final double maxFontSize;
  final bool showCursor;
  final Color? cursorColor;

  const MSXPayUnitAmountWidget(
      {super.key,
      required this.controller,
      required this.width,
      this.onChanged,
      this.hintText,
      this.unitText,
      this.unitColor,
      this.hintColor = Colors.grey,
      this.fontWeight = FontWeight.w500,
      this.decimalPlace = 4,
      this.maxFontSize = 64,
      this.showCursor = true,
      this.cursorColor});

  @override
  State<MSXPayUnitAmountWidget> createState() => MSX_JuPayUnitAmountWidgetState();
}

class MSX_JuPayUnitAmountWidgetState extends State<MSXPayUnitAmountWidget>
    with SingleTickerProviderStateMixin {
  String _displayText = '';
  late AnimationController _cursorController;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..repeat(reverse: true);

    _bindController(widget.controller);
  }

  void _bindController(TextEditingController controller) {
    _controller = controller;
    _controller.addListener(_onTextChanged);
  }

  void _unbindController() {
    _controller.removeListener(_onTextChanged);
  }

  void _onTextChanged() {
    _formatAmount();
    setState(() {
      _displayText = _controller.text;
    });
  }

  @override
  void didUpdateWidget(covariant MSXPayUnitAmountWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      _unbindController();
      _bindController(widget.controller);
    }
  }

  @override
  void dispose() {
    _unbindController();
    _cursorController.dispose();
    super.dispose();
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

    final bool hasDot = numeric.contains('.');
    final int maxDigits = 20;
    if (hasDot && numeric.length > maxDigits + 1) {
      numeric = numeric.substring(0, maxDigits + 1);
    } else if (!hasDot && numeric.length > maxDigits) {
      numeric = numeric.substring(0, maxDigits);
    }
    // int digitCount = 0;
    // int cutIndex = numeric.length;
    // for (int i = 0; i < numeric.length; i++) {
    //   if (numeric[i] != '.') {
    //     digitCount++;
    //     if (digitCount > maxDigits) {
    //       cutIndex = i;
    //       break;
    //     }
    //   }
    // }
    // if (digitCount > maxDigits) {
    //   numeric = numeric.substring(0, cutIndex);
    // }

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
    final displayText = _displayText.isEmpty ? widget.hintText ?? '' : _displayText;
    final displayColor = context.cvColors().textFirst;

    return Container(
      width: widget.width,
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              displayText,
              maxLines: 1,
              style: TextStyle(
                fontSize: widget.maxFontSize,
                color: displayColor,
                fontWeight: widget.fontWeight,
              ),
            ),

            /// 光标
            if (widget.showCursor)
              MSXBlinkingCursor(
                opacity: _cursorController,
                height: widget.maxFontSize * 0.75,
                color: widget.cursorColor ?? context.cvColors().main,
              ),
            Text(
              widget.unitText ?? '',
              style: TextStyle(
                fontSize: widget.maxFontSize,
                color: widget.unitColor ?? context.cvColors().textDisable,
                fontWeight: widget.fontWeight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MSXBlinkingCursor extends StatelessWidget {
  final Animation<double> opacity;
  final double height;
  final Color color;
  final double width;

  const MSXBlinkingCursor({
    super.key,
    required this.opacity,
    required this.height,
    required this.color,
    this.width = 2,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
        opacity: opacity,
        child: Container(
          margin: const EdgeInsets.fromLTRB(2, 5, 2, 0),
          width: 2,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(0.5), // = width / 2
          ),
        ));
  }
}
