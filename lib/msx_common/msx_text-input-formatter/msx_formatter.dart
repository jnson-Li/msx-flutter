import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:flutter/services.dart';

import 'package:msx/msx_common/msx_text-input-formatter/msx_editor.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_filter.dart';

class MSXNumberTextInputFormatter extends TextInputFormatter {
  static final numberTester = RegExp(r'^0*([1-9][0-9]*)(\.([0-9]+))?$');

  /// Insert prefix after format.
  final String? prefix;

  /// Insert suffix after format.
  final String? suffix;

  /// Maximum value of integer.
  late final String? maxInteger;

  /// The maximum value of the decimal when the integer part reaches the maximum.
  late final String? maxDecimal;

  /// Maximum number of integer digits.
  late final int? integerDigits;

  /// Maximum number of decimal digits.
  late final int? decimalDigits;

  /// Decimal Separator: default is dot.
  final String decimalSeparator;

  /// Allow input of negative numbers?
  final bool allowNegative;

  /// Automatically insert decimal point.
  final bool insertDecimalPoint;

  /// Always add decimal digits.
  final bool insertDecimalDigits;

  /// 0. 后面补 0.0000这种形式
  final bool insertMissDecimalDigits;

  /// Allow to change decimal point position?
  final bool overrideDecimalPoint;

  /// Grouping of 2 or more digits with groupIntegerSeparator.
  final int? groupDigits;

  /// Grouping separator: default is comma.
  final String groupSeparator;

  MSXNumberTextInputFormatter({
    this.prefix,
    this.suffix,
    int? integerDigits,
    int? decimalDigits,
    String? maxValue,
    this.decimalSeparator = '.',
    this.groupDigits,
    this.groupSeparator = ',',
    this.allowNegative = false,
    this.overrideDecimalPoint = false,
    this.insertDecimalPoint = false,
    this.insertDecimalDigits = false,
    this.insertMissDecimalDigits = false,
  })  : assert(integerDigits == null || integerDigits > 0),
        assert(decimalDigits == null || decimalDigits >= 0),
        assert(decimalSeparator.length == 1),
        assert(groupDigits == null || groupDigits > 1),
        assert(groupSeparator.length == 1),
        assert(decimalSeparator != groupSeparator) {
    String? maxInteger;
    String? maxDecimal;

    if (maxValue != null) {
      var maxValues = numberTester.matchAsPrefix(maxValue);
      assert(maxValues != null && maxValues.groupCount > 0);
      maxInteger = maxValues?.group(1);
      maxDecimal = maxValues?.group(3);

      if (integerDigits != null) {
        if (maxInteger != null) {
          if (maxInteger.length <= integerDigits) {
            integerDigits = maxInteger.length;
          } else {
            maxInteger =
                maxInteger.substring(maxInteger.length - integerDigits);
          }
        }
      } else {
        integerDigits = maxInteger?.length;
      }

      if (decimalDigits != null) {
        if (maxDecimal != null) {
          if (maxDecimal.length > decimalDigits) {
            maxDecimal = maxDecimal.substring(0, decimalDigits);
          } else if (maxDecimal.length < decimalDigits) {
            maxDecimal += '0' * (decimalDigits - maxDecimal.length);
          }
        }
      }
    }

    this.maxInteger = maxInteger;
    this.maxDecimal = maxDecimal;
    this.integerDigits = integerDigits;
    this.decimalDigits = decimalDigits;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty == true) return newValue;

    MSXTextValueEditor state = MSXTextValueEditor(newValue);
    MSXTextNumberFilter(this, state)
      ..prepare({'removing': oldValue.text.length - 1 == newValue.text.length})
      ..filter();

    if (state.isNotEmpty) {
      if (prefix != null) {
        state.prefix(prefix!);
      }
      if (suffix != null) {
        state.suffix(suffix!);
      }
    }

    return state.finalize();
  }
}

class MSXCurrencyTextInputFormatter extends MSXNumberTextInputFormatter {
  MSXCurrencyTextInputFormatter({
    String? prefix,
    String? suffix,
    int? integerDigits,
    int decimalDigits = 2,
    String? maxValue,
    bool allowNegative = false,
    String decimalSeparator = '.',
    int groupDigits = 3,
    String groupSeparator = ',',
    bool overrideDecimalPoint = false,
    bool insertDecimalPoint = true,
    bool insertDecimalDigits = false,
  }) : super(
          prefix: prefix,
          suffix: suffix,
          integerDigits: integerDigits,
          decimalDigits: decimalDigits,
          maxValue: maxValue,
          allowNegative: allowNegative,
          decimalSeparator: decimalSeparator,
          groupDigits: groupDigits,
          groupSeparator: groupSeparator,
          overrideDecimalPoint: overrideDecimalPoint,
          insertDecimalPoint: insertDecimalPoint,
          insertDecimalDigits: insertDecimalDigits,
        );
}

class MSXPercentageTextInputFormatter extends MSXNumberTextInputFormatter {
  MSXPercentageTextInputFormatter({
    String? prefix,
    String? suffix,
    int integerDigits = 3,
    int decimalDigits = 0,
    bool allowNegative = false,
    String decimalSeparator = '.',
    int? groupDigits,
    String groupSeparator = ',',
    bool overrideDecimalPoint = false,
    bool insertDecimalPoint = false,
    bool insertDecimalDigits = true,
  })  : assert(integerDigits > 2),
        super(
          prefix: prefix,
          suffix: suffix,
          integerDigits: integerDigits,
          decimalDigits: decimalDigits,
          maxValue:
              '1${'0' * (integerDigits - 1)}${decimalDigits > 0 ? '.${'0' * decimalDigits}' : ''}',
          allowNegative: allowNegative,
          decimalSeparator: decimalSeparator,
          groupDigits: groupDigits,
          groupSeparator: groupSeparator,
          overrideDecimalPoint: overrideDecimalPoint,
          insertDecimalPoint: insertDecimalPoint,
          insertDecimalDigits: insertDecimalDigits,
        );
}

class MSXMaxValueTextInputFormatter extends TextInputFormatter {
  final String maxValue;

  final String? decimalSeparator;
  final String? groupingSeparator;

  MSXMaxValueTextInputFormatter(this.maxValue,
      {this.decimalSeparator, this.groupingSeparator});

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    // 输入按显示分隔符解析，余额按协议字符串解析，精确限制最后一个最小单位。
    Decimal? parse(String text) => msxMoneyInputDecimal(text,
        decimalSeparator: decimalSeparator ?? MSXAppInfoManager().decimalSeparator(),
        groupingSeparator: groupingSeparator ?? MSXAppInfoManager().groupSeparator());
    // 即使余额尚未就绪也允许清空输入，填写金额仍必须通过有效上限校验。
    if (newValue.text.isEmpty) return newValue;
    final max = msxMoneyDecimal(maxValue);
    if (max == null || max < Decimal.zero) return oldValue;
    final next = parse(newValue.text);
    if (next == null) return oldValue;
    final previous = parse(oldValue.text) ?? Decimal.zero;
    if (previous > max) return newValue;
    return next > max ? oldValue : newValue;
  }
}
