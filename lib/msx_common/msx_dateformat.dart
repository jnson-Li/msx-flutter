import 'dart:math';

import 'package:msx/msx_common/msx_exact_money.dart';

import 'package:dartx/dartx.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_static_data.dart';

final defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

String formatTime(int millisecondsSinceEpoch) {
  final millisecondsString = "$millisecondsSinceEpoch";
  if (millisecondsString.length != 13) {
    return "--";
  }
  return defaultDft.format(DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch));
}

String countDownTimeFormat(int countDownSecond) {
  final hours = countDownSecond ~/ 3600;
  final minutes = countDownSecond % 3600 ~/ 60;
  final seconds = countDownSecond % 3600 % 60;
  return "${hours > 9 ? hours : '0$hours'}:${minutes > 9 ? minutes : '0$minutes'}:${seconds > 9 ? seconds : '0$seconds'}";
}

String formatAmountSeparator(String? num) {
  if (num != null) {
    var amountList = num.split(".");
    if (amountList.isNotEmpty) {
      var integerNum = "0";
      var decimalNum = "";
      if (amountList.length > 1) {
        integerNum = amountList[0];
        decimalNum = amountList[1];
      } else {
        integerNum = amountList[0];
      }
      var num = (double.tryParse(integerNum) ?? 0.0);
      final numberFormat = NumberFormat("##,##0", "en_US");
      var formatAmount = numberFormat.format(num);
      return "$formatAmount.$decimalNum";
    } else {
      return "0.0";
    }
  } else {
    return "0.0";
  }
}

/// 凑整模式
enum MSXRoundingMode {
  /// 向下取整
  floor,

  /// 向上取整
  ceil,

  /// 四舍五入
  round,

  /// 截取
  truncate;
}

extension MSXNumExt on num {
  /// 数字字符串格式化，[isNeedGroupSeparator] 是否需要千分位分隔符, [isNeedSign] 正数时是否显示‘+’
  /// [symbol] 为添加到正负号后的符号，例如传‘¥’返回结果为 +¥12.34
  ///
  /// 返回最小小数位为 [minDigits]，精度为 [scale]，凑整方式为 [mode] 的字符串
  String? toDecimalString(
      {int minDigits = 0,
      int scale = 18,
      String symbol = '',
      String? mDecimalSeparator,
      String? mGroupingSeparator,
      bool isNeedGroupSeparator = true,
      bool isNeedSign = false,
      MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    return toString().toDecimalString(
        minDigits: minDigits,
        scale: scale,
        mode: mode,
        isNeedGroupSeparator: isNeedGroupSeparator,
        isNeedSign: isNeedSign,
        symbol: symbol,
        mDecimalSeparator: mDecimalSeparator,
        mGroupingSeparator: mGroupingSeparator);
  }

  /// 数字转换为格式化缩写字符串
  /// 简体中文转换为 `亿` 或 `万`，繁体中文转换为 `億` 或 `萬`，精度为 1 位小数
  /// 其他语言根据数值大小转换为 `B` `M` `K`，精度为 1 位小数
  /// 其他情况按照标准格式化转换数字
  String? toAbbreviationString(
      {int minDigits = 0,
      int scale = 18,
      String? mDecimalSeparator,
      String? mGroupingSeparator,
      bool? isChineseLanguage,
      bool? isChineseLanguageSimple,
      bool isNeedGroupSeparator = true,
      bool isNeedSign = false,
      MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    final mIsChineseLanguage = isChineseLanguage ?? MSXAppInfoManager().languageIsChinese();
    if (mIsChineseLanguage) {
      // 简体用万/亿，繁体用萬/億。未传文种时仍用简体，避免旧调用方文案变化。
      final isSimpleCN = isChineseLanguageSimple ?? mIsChineseLanguage;
      if (abs() >= pow(10, 8)) {
        final value = this / pow(10, 8);
        return '${value.toDecimalString(scale: 1, isNeedGroupSeparator: isNeedGroupSeparator, isNeedSign: isNeedSign, mDecimalSeparator: mDecimalSeparator, mGroupingSeparator: mGroupingSeparator) ?? ''}${isSimpleCN ? "亿" : "億"}';
      } else if (abs() >= pow(10, 4)) {
        final value = this / pow(10, 4);
        return '${value.toDecimalString(scale: 1, isNeedGroupSeparator: isNeedGroupSeparator, isNeedSign: isNeedSign, mDecimalSeparator: mDecimalSeparator, mGroupingSeparator: mGroupingSeparator) ?? ''}${isSimpleCN ? "万" : "萬"}';
      } else {
        return toDecimalString(
            minDigits: minDigits,
            scale: scale,
            mode: mode,
            isNeedGroupSeparator: isNeedGroupSeparator,
            isNeedSign: isNeedSign,
            mDecimalSeparator: mDecimalSeparator,
            mGroupingSeparator: mGroupingSeparator);
      }
    } else {
      if (abs() >= pow(10, 9)) {
        final value = this / pow(10, 9);
        return '${value.toDecimalString(scale: 1, mDecimalSeparator: mDecimalSeparator, mGroupingSeparator: mGroupingSeparator, isNeedGroupSeparator: isNeedGroupSeparator, isNeedSign: isNeedSign) ?? ''}B';
      } else if (abs() >= pow(10, 6)) {
        final value = this / pow(10, 6);
        return '${value.toDecimalString(scale: 1, mDecimalSeparator: mDecimalSeparator, mGroupingSeparator: mGroupingSeparator, isNeedGroupSeparator: isNeedGroupSeparator, isNeedSign: isNeedSign) ?? ''}M';
      } else if (abs() >= pow(10, 3)) {
        final value = this / pow(10, 3);
        return '${value.toDecimalString(scale: 1, mDecimalSeparator: mDecimalSeparator, mGroupingSeparator: mGroupingSeparator, isNeedGroupSeparator: isNeedGroupSeparator, isNeedSign: isNeedSign) ?? ''}K';
      } else {
        return toDecimalString(
            minDigits: minDigits,
            scale: scale,
            mode: mode,
            isNeedGroupSeparator: isNeedGroupSeparator,
            isNeedSign: isNeedSign,
            mDecimalSeparator: mDecimalSeparator,
            mGroupingSeparator: mGroupingSeparator);
      }
    }
  }

  /// 数字转换为精准的格式化缩写字符串
  /// `zh_CN` 和 `zh_TW` 转换为 `亿` 或 `万`，精度为 1 位小数
  /// 其他语言根据数值大小转换为 `B` `M` `K`，精度为 1 位小数
  /// 其他情况按照标准格式化转换数字
  String? toPreciseAbbreviationString(BuildContext context,
      {int minDigits = 0,
      int scale = 18,
      MSXRoundingMode mode = MSXRoundingMode.truncate,
      bool isNeedGroupSeparator = true,
      bool isNeedSign = false}) {
    final lang = MSXAppInfoManager().appInfo?.lang ?? 'en';
    if (lang == 'zh_CN' || lang == 'zh_TW') {
      if (abs() >= pow(10, 8) && abs() % pow(10, 8) == 0) {
        final value = this / pow(10, 8);
        return '${value.toDecimalString(scale: 1, isNeedGroupSeparator: isNeedGroupSeparator, isNeedSign: isNeedSign) ?? ''}${context.l10n().hundred_million}';
      } else if (abs() >= pow(10, 4) && abs() % pow(10, 4) == 0) {
        final value = this / pow(10, 4);
        return '${value.toDecimalString(scale: 1, isNeedGroupSeparator: isNeedGroupSeparator, isNeedSign: isNeedSign) ?? ''}${context.l10n().ten_thousand}';
      } else {
        return toDecimalString(
            minDigits: minDigits,
            scale: scale,
            mode: mode,
            isNeedGroupSeparator: isNeedGroupSeparator,
            isNeedSign: isNeedSign);
      }
    } else {
      if (abs() >= pow(10, 9) && abs() % pow(10, 9) == 0) {
        final value = this / pow(10, 9);
        return '${value.toDecimalString(scale: 1, isNeedGroupSeparator: isNeedGroupSeparator, isNeedSign: isNeedSign) ?? ''}B';
      } else if (abs() >= pow(10, 6) && abs() % pow(10, 6) == 0) {
        final value = this / pow(10, 6);
        return '${value.toDecimalString(scale: 1, isNeedGroupSeparator: isNeedGroupSeparator, isNeedSign: isNeedSign) ?? ''}M';
      } else if (abs() >= pow(10, 3) && abs() % pow(10, 3) == 0) {
        final value = this / pow(10, 3);
        return '${value.toDecimalString(
              scale: 1,
              isNeedGroupSeparator: isNeedGroupSeparator,
              isNeedSign: isNeedSign,
            ) ?? ''}K';
      } else {
        return toDecimalString(
          minDigits: minDigits,
          scale: scale,
          mode: mode,
          isNeedGroupSeparator: isNeedGroupSeparator,
          isNeedSign: isNeedSign,
        );
      }
    }
  }

  /// 针对极小数字小数位保留位数的处理
  String? toLengthDecimalString(
      {String symbol = '',
      bool isNeedSign = false,
      bool isNeedGroupSeparator = true,
      MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    const effectiveFloat = 4;
    final absValue = abs();
    var digit = 0;
    if (absValue >= 1) {
      digit = effectiveFloat - 2;
    } else if (absValue >= 0.1) {
      digit = effectiveFloat - 1;
    } else if (absValue >= 0.01) {
      digit = effectiveFloat;
    } else if (absValue >= 0.001) {
      digit = effectiveFloat - -1;
    } else if (absValue >= 0.0001) {
      digit = effectiveFloat - -2;
    } else if (absValue >= 0.00001) {
      digit = effectiveFloat - -3;
    } else if (absValue >= 0.000001) {
      digit = effectiveFloat - -4;
    } else if (absValue >= 0.0000001) {
      digit = effectiveFloat - -5;
    } else if (absValue >= 0.00000001) {
      digit = effectiveFloat - -6;
    } else if (absValue >= 0.000000001) {
      digit = effectiveFloat - -7;
    } else if (absValue >= 0.0000000001) {
      digit = effectiveFloat - -8;
    } else if (absValue >= 0.00000000001) {
      digit = effectiveFloat - -9;
    } else if (absValue >= 0.000000000001) {
      digit = effectiveFloat - -10;
    } else if (absValue >= 0.0000000000001) {
      digit = effectiveFloat - -11;
    } else if (absValue >= 0.00000000000001) {
      digit = effectiveFloat - -12;
    } else if (absValue >= 0.000000000000001) {
      digit = effectiveFloat - -13;
    } else if (absValue == 0) {
      return 0.toDecimalString(
          minDigits: 2, scale: 2, symbol: symbol, isNeedSign: isNeedSign, mode: mode);
    } else {
      digit = 18;
    }
    return toDecimalString(
        scale: digit,
        symbol: symbol,
        isNeedSign: isNeedSign,
        mode: mode,
        isNeedGroupSeparator: isNeedGroupSeparator);
  }

  ///格式化使用100%, 0.200001 -> 0.2
  String? toPercentsString({int scale = 18, MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    Decimal dV = Decimal.parse(toString());
    switch (mode) {
      case MSXRoundingMode.floor:
        dV = dV.floor(scale: scale);
        break;
      case MSXRoundingMode.ceil:
        dV = dV.ceil(scale: scale);
        break;
      case MSXRoundingMode.round:
        dV = dV.round(scale: scale);
        break;
      case MSXRoundingMode.truncate:
        dV = dV.truncate(scale: scale);
        break;
    }
    num n = pow(10, scale);
    dV = dV * Decimal.fromJson(n.toString());
    BigInt intPart = dV.toBigInt();

    double doubleV = intPart.toDouble() / n.toDouble();

    return doubleV.toDecimalString(scale: scale, mode: mode);
  }
}

extension MSXStringExt on String {
  ///去掉千分位分隔符
  String? removeGroupingSeparator({
    String? mGroupingSeparator,
  }) {
    final groupingSeparator = mGroupingSeparator ?? MSXAppInfoManager().groupSeparator();
    return replaceAll(groupingSeparator, '');
  }

  /// 格式化后的数字字符串转为 double 类型
  double? reverseFormat({
    String? mGroupingSeparator,
    String? mDecimalSeparator,
  }) {
    return removeGroupingSeparator(mGroupingSeparator: mGroupingSeparator)
        ?.doubleSubmit(mDecimalSeparator: mDecimalSeparator)
        .toDoubleOrNull();
  }

  /// 格式化的字符串转为正常字符串
  String? reverseFormatNormalString({
    String? mGroupingSeparator,
    String? mDecimalSeparator,
  }) {
    return removeGroupingSeparator(mGroupingSeparator: mGroupingSeparator)?.doubleSubmit() ?? '';
  }

  /// 数字字符串格式化，[isNeedGroupSeparator] 是否需要千分位分隔符, [isNeedSign] 正数时是否显示‘+’
  /// [symbol] 为添加到正负号后的符号，例如传‘¥’返回结果为 +¥12.34
  ///
  /// 返回最小小数位为 [minDigits]，精度为 [scale]，凑整方式为 [mode] 的字符串
  String? toDecimalString(
      {int minDigits = 0,
      int scale = 18,
      bool isNeedGroupSeparator = true,
      bool isNeedSign = false,
      String symbol = '',
      String? mDecimalSeparator,
      String? mGroupingSeparator,
      MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    final decimalSeparator =
        mDecimalSeparator ?? (MSXAppInfoManager().appInfo?.decimalSeparator ?? '.');
    final groupingSeparator =
        mGroupingSeparator ?? (MSXAppInfoManager().appInfo?.groupingSeparator ?? ',');
    Decimal? decimalValue = Decimal.tryParse(this);
    if (decimalValue != null) {
      final realScale = min(decimalValue.scale, scale);
      switch (mode) {
        case MSXRoundingMode.floor:
          decimalValue = decimalValue.floor(scale: realScale);
          break;
        case MSXRoundingMode.ceil:
          decimalValue = decimalValue.ceil(scale: realScale);
          break;
        case MSXRoundingMode.round:
          decimalValue = decimalValue.round(scale: realScale);
          break;
        case MSXRoundingMode.truncate:
          decimalValue = decimalValue.truncate(scale: realScale);
          break;
      }
      final intPart = decimalValue.toBigInt().abs();
      final intFormatValue = isNeedGroupSeparator
          ? intPart.toString().replaceAll(RegExp('\\B(?=(\\d{3})+\\b)'), groupingSeparator)
          : intPart.toString();
      if (realScale <= 0) {
        var formatValue =
            '${decimalValue < Decimal.zero ? '-$symbol' : isNeedSign ? '+$symbol' : symbol}$intFormatValue';
        if (minDigits > 0) {
          formatValue += decimalSeparator;
          for (var i = 0; i < minDigits; i++) {
            formatValue += '0';
          }
        }
        return formatValue;
      } else {
        final realScale = min(decimalValue.scale, scale);
        final decimalPart =
            (Decimal.one + decimalValue.abs() - intPart.toDecimal()).shift(realScale);

        var formatValue =
            '${decimalValue < Decimal.zero ? '-$symbol' : isNeedSign ? '+$symbol' : symbol}$intFormatValue${realScale == 0 ? '' : '$decimalSeparator${decimalPart.toString().substring(1)}'}';
        if (minDigits > realScale) {
          if (realScale == 0) {
            formatValue += decimalSeparator;
          }
          for (var i = 0; i < (minDigits - realScale); i++) {
            formatValue += '0';
          }
        }
        return formatValue;
      }
    }
    return null;
  }

  String? toTotalAssetDecimalString() {
    if (Decimal.tryParse(this) == Decimal.zero) {
      return toDecimalString(minDigits: 2);
    } else {
      return toDecimalString();
    }
  }

  String? toFixedString({int scale = 18, MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    Decimal dV = Decimal.parse(this);
    switch (mode) {
      case MSXRoundingMode.floor:
        dV = dV.floor(scale: scale);
        break;
      case MSXRoundingMode.ceil:
        dV = dV.ceil(scale: scale);
        break;
      case MSXRoundingMode.round:
        dV = dV.round(scale: scale);
        break;
      case MSXRoundingMode.truncate:
        dV = dV.truncate(scale: scale);
        break;
    }

    return dV.toStringAsFixed(scale);
  }

  ///格式化100%
  String? toPercentsString({int scale = 18, MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    Decimal? dV = Decimal.tryParse(this);
    if (dV == null) return null;
    switch (mode) {
      case MSXRoundingMode.floor:
        dV = dV.floor(scale: scale);
        break;
      case MSXRoundingMode.ceil:
        dV = dV.ceil(scale: scale);
        break;
      case MSXRoundingMode.round:
        dV = dV.round(scale: scale);
        break;
      case MSXRoundingMode.truncate:
        dV = dV.truncate(scale: scale);
        break;
    }
    num n = pow(10, scale);
    dV = dV * Decimal.fromJson(n.toString());
    BigInt intPart = dV.toBigInt();

    double doubleV = intPart.toDouble() / n.toDouble();

    return doubleV.toDecimalString(scale: scale, mode: mode);
  }

  /// double字符串提交时，小数点统一使用 `.`
  String doubleSubmit({
    String? mDecimalSeparator,
  }) {
    final decimalSeparator = mDecimalSeparator ?? MSXAppInfoManager().decimalSeparator();
    if (contains(decimalSeparator)) {
      final realString = replaceFirst(decimalSeparator, '.');
      if (Decimal.tryParse(realString) != null) {
        return realString;
      }
    }
    return this;
  }

  /// 数字转换为格式化缩写字符串
  String? toAbbreviationString(BuildContext context,
      {int minDigits = 0,
      int scale = 18,
      bool isNeedGroupSeparator = true,
      bool isNeedSign = false,
      MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    double? doubleValue = Decimal.tryParse(this)?.toDouble();
    return doubleValue?.toAbbreviationString(
        minDigits: minDigits,
        scale: scale,
        isNeedGroupSeparator: isNeedGroupSeparator,
        isNeedSign: isNeedSign,
        mode: mode);
  }

  /// 数字转换为精准的格式化缩写字符串
  String? toPreciseAbbreviationString(BuildContext context,
      {int minDigits = 0,
      int scale = 18,
      bool isNeedGroupSeparator = true,
      bool isNeedSign = false,
      MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    double? doubleValue = Decimal.tryParse(this)?.toDouble();
    return doubleValue?.toPreciseAbbreviationString(context,
        minDigits: minDigits,
        scale: scale,
        isNeedGroupSeparator: isNeedGroupSeparator,
        isNeedSign: isNeedSign,
        mode: mode);
  }

  /// 缩进展示
  /// 数值（价格）若小数位不低于8位且存在至少连续4个0，数值中的0缩进展示，如：0.00000001展示为：0.0{7}1，括号中的数值表示0的个数（包含括号外的0）
  /// 例如：0.00100001 展示为 0.0010{4}1  、0.0000100001  展示为0.0{4}10{4}1
  String? toIndentString({String? mDecimalSeparator, bool forceChange = false}) {
    try {
      if (!forceChange) {
        if (!MSXSpotTradeStaticData().showIndent) {
          return this;
        }
      }
      final decimalSeparator =
          mDecimalSeparator ?? (MSXAppInfoManager().appInfo?.decimalSeparator ?? '.');
      // 检查小数点后是否至少有8位
      if (contains(decimalSeparator) && split(decimalSeparator)[1].length >= 8) {
        String integerPart = split(decimalSeparator)[0];
        String decimalPart = split(decimalSeparator)[1];
        String noZeroDecimalPart = decimalPart;
        String tempZero = '';
        if (noZeroDecimalPart.endsWith('0')) {
          noZeroDecimalPart = noZeroDecimalPart.replaceAll(RegExp(r'0+$'), '');
          tempZero = decimalPart.replaceAll(noZeroDecimalPart, '');
        }
        // 查找连续的0
        RegExp regExp = RegExp(r'0{4,}');
        List<RegExpMatch> match = regExp.allMatches(noZeroDecimalPart).toList();
        if (match.isNotEmpty) {
          for (var element in match) {
            String zeros = element.group(0)!;
            int zeroCount = zeros.length;
            // 将连续的0替换为缩进格式
            String formattedZeros = '0{$zeroCount}';
            noZeroDecimalPart = noZeroDecimalPart.replaceFirst(zeros, formattedZeros);
          }
        }
        // 返回格式化后的结果
        return '$integerPart$decimalSeparator$noZeroDecimalPart$tempZero';
      }

      // 如果不符合条件，返回原始价格
      return this;
    } catch (e) {
      return this;
    }
  }

  ///去掉.后面的字符串 取第一个
  String? removeDecimal() {
    try {
      if (this.contains('.')) {
        return this.split('.').first; // 取小数点前部分
      }
      return this; // 没有小数点就原样返回
    } catch (e) {
      return null;
    }
  }
}

/// 格式化后的 0.00
/// 部分国家是 0,00
String zeroFormatted() => "0${MSXAppInfoManager().decimalSeparator()}00";

/// 强制LTR
String enforceLtrInText(String value) => Bidi.enforceLtrInText(value);

///获取百分比
String stringToPercentValue(String? value, {int? minDigits = 2, int? scale = 2}) {
  return '${(Decimal.tryParse((value ?? '0'))! * Decimal.fromInt(100)).toString().toDecimalString(minDigits: minDigits ?? 0, scale: scale ?? 18) ?? zeroFormatted}%';
}

///获取百分比
String numToPercentValue(num? value, {int? minDigits = 2, int? scale = 2}) {
  return stringToPercentValue(value?.toString() ?? '0');
}

String numToPercentValueNoScale(num? value) {
  return '${(Decimal.tryParse(value.toString())! * Decimal.fromInt(100)).toString().toDecimalString() ?? zeroFormatted}%';
}

String noTranslateTimeFormat(int time, {String newPattern = 'yyyy-MM-dd HH:mm:ss'}) {
  return DateFormat(newPattern, 'en').format(DateTime.fromMillisecondsSinceEpoch(time));
}

String noTranslateTimeFormatDateTime(DateTime time, {String newPattern = 'yyyy-MM-dd HH:mm:ss'}) {
  return DateFormat(newPattern, 'en').format(time);
}

DateFormat getDefaultFormat({String newPattern = 'yyyy-MM-dd HH:mm:ss'}) =>
    DateFormat(newPattern, 'en');


/// UI 输入使用项目配置的小数点与分组符，协议余额继续按标准十进制解析。
Decimal? msxLocalizedMoneyDecimal(String input) => msxMoneyInputDecimal(input,
    decimalSeparator: MSXAppInfoManager().decimalSeparator(),
    groupingSeparator: MSXAppInfoManager().groupSeparator());
