import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'dart:io';

class MSXFontWeightXT {
  static const FontWeight regular = FontWeight.w400;

  static const FontWeight medium = FontWeight.w500;

  static const FontWeight medium2 = FontWeight.w600;

  static const FontWeight bold = FontWeight.w700;

  static const FontWeight w400 = FontWeight.w400;

  static const FontWeight w500 = FontWeight.w500;

  static const FontWeight w600 = FontWeight.w600;

  static const FontWeight w700 = FontWeight.w700;

  /// 兼容 Android 汗渍没有 FontWeight w500 的情况
  static final FontWeight mediumCompact =
  Platform.isAndroid ? FontWeight.w600 : FontWeight.w500;
}

extension MSXJCTextStyleFontWeight on TextStyle {
  TextStyle regular() => copyWith(fontWeight: FontWeight.w400);

  TextStyle medium() => copyWith(fontWeight: FontWeight.w500);

  TextStyle semiBold() => copyWith(fontWeight: FontWeight.w600);

  TextStyle bold() => copyWith(fontWeight: FontWeight.w700);
}

extension MSXJCTypography on BuildContext {
  /// 导航栏标题 `fontSize`: `18`, `color`: `primary`, bold
  TextStyle h1() {
    return fontTextStyle(
        fontSize: 18,
        color: cvColors().textFirst,
        fontWeight: MSXFontWeightXT.medium);
  }

  /// `fontSize`: `16`, `color`: `primary`, medium, figma 字体16 用h2
  TextStyle h2() {
    return fontTextStyle(
        fontSize: 15,
        color: cvColors().textFirst,
        fontWeight: MSXFontWeightXT.medium);
  }

  TextStyle size16Color1D1D1F() {
    return fontTextStyle(
      fontSize: Platform.isAndroid ? 15 : 16,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  TextStyle size14Color646468() {
    return fontTextStyle(
      fontSize: Platform.isAndroid ? 14 : 15,
      color: cvColors().textIconRebateHints,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  TextStyle size14Color1d1d1f() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 14 : 15,
        color: cvColors().textFirst,
        fontWeight: MSXFontWeightXT.regular);
  }

  /// `fontSize`: `14`, `color`: `primary` regular, figma 字体14 用h3
  TextStyle h3() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 14 : 15,
        color: cvColors().textFirst,
        fontWeight: MSXFontWeightXT.regular);
  }

  /// `fontSize`: `12`, `color`: `tertiary` regular, figma 字体12 用h4
  TextStyle h4() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 12 : 13,
        color: cvColors().textDisable,
        fontWeight: MSXFontWeightXT.regular,
    );
  }

  /// `fontSize`: `11`, `color`: `tertiary` regular, figma 字体11 用h5
  TextStyle h5() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 11 : 12,
        color: cvColors().textDisable,
        fontWeight: MSXFontWeightXT.regular);
  }

  /// `fontSize`: `10`, `color`: `tertiary` regular, figma 字体10 用h6
  TextStyle h6() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 10 : 11,
        color: cvColors().textDisable,
        fontWeight: MSXFontWeightXT.regular);
  }

  /// `fontSize`: `15`, `color`: `primary` mediu, figma 字体是15 用h7
  TextStyle h7() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 15 : 16,
        color: cvColors().textFirst,
        fontWeight: MSXFontWeightXT.medium);
  }

  TextStyle h8() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 13 : 14,
        color: cvColors().textDisable,
        fontWeight: MSXFontWeightXT.regular);
  }

  TextStyle h9() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 24 : 25,
        color: cvColors().textDisable,
        fontWeight: MSXFontWeightXT.medium);
  }

  TextStyle h10() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 17 : 18,
        color: cvColors().textDisable,
        fontWeight: MSXFontWeightXT.medium);
  }

  TextStyle h11() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 18 : 19,
        color: cvColors().textDisable,
        fontWeight: MSXFontWeightXT.medium);
  }

  /// `fontSize`: `26`, `color`: `primary` bold
  TextStyle boldNumber() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 26 : 27,
        color: cvColors().textFirst,
        fontWeight: MSXFontWeightXT.medium);
  }

  /// `fontSize`: `24`, `color`: `primary` medium
  TextStyle display1() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 24 : 25,
        color: cvColors().textFirst,
        fontWeight: MSXFontWeightXT.medium);
  }

  /// `fontSize`: `22`, `color`: `primary` medium
  TextStyle display2() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 22 : 23,
        color: cvColors().textFirst,
        fontWeight: MSXFontWeightXT.medium);
  }

  /// `fontSize`: `20`, `color`: `primary` medium
  TextStyle display3() {
    return fontTextStyle(
        fontSize: Platform.isAndroid ? 20 : 21,
        color: cvColors().textFirst,
        fontWeight: MSXFontWeightXT.medium);
  }

  TextStyle color3Size12() {
    return fontTextStyle(
        fontSize: 12,
        color: cvColors().textThird,
        fontWeight: MSXFontWeightXT.regular);
  }

  TextStyle color3Size14() {
    return fontTextStyle(
        fontSize: 14,
        color: cvColors().textThird,
        fontWeight: MSXFontWeightXT.regular);
  }

  /// `fontSize`: `9`, `color`: `primary` regular
  TextStyle font9() {
    return fontTextStyle(
      fontSize: 9,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  /// `fontSize`: `8`, `color`: `primary` regular
  TextStyle font8() {
    return fontTextStyle(
      fontSize: 8,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  /// `fontSize`: `10`, `color`: `primary` regular
  TextStyle font10() {
    return fontTextStyle(
      fontSize: 10,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  /// `fontSize`: `12`, `color`: `tertiary` regular, figma 字体12 用h4
  TextStyle font11() {
    return fontTextStyle(
        fontSize: 11,
        color: cvColors().textDisable,
        fontWeight: MSXFontWeightXT.regular);
  }

  /// `fontSize`: `12`, `color`: `tertiary` regular, figma 字体12 用h4
  TextStyle font12() {
    return fontTextStyle(
        fontSize: 12,
        color: cvColors().textDisable,
        fontWeight: MSXFontWeightXT.regular);
  }

  TextStyle font13() {
    return fontTextStyle(
      fontSize: 13,
      color: cvColors().textSecond,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  TextStyle font14Second() {
    return fontTextStyle(
      fontSize: 14,
      color: cvColors().textSecond,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  TextStyle font14() {
    return fontTextStyle(
      fontSize: 14,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  TextStyle font15() {
    return fontTextStyle(
      fontSize: 15,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  TextStyle font16() {
    return fontTextStyle(
      fontSize: 16,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  TextStyle font17() {
    return fontTextStyle(
      fontSize: 17,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  TextStyle font18() {
    return fontTextStyle(
      fontSize: 18,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.regular,
    );
  }

  /// `fontSize`: `19`, `color`: `primary` regular
  TextStyle font20() {
    return fontTextStyle(
      fontSize: 20,
      color: cvColors().textFirst,
      fontWeight: FontWeight.w500,
    );
  }

  TextStyle font21() {
    return fontTextStyle(
      fontSize: 21,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.medium,
    );
  }

  TextStyle font22() {
    return fontTextStyle(
      fontSize: 22,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.medium,
    );
  }

  TextStyle font24() {
    return fontTextStyle(
      fontSize: 24,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.medium,
    );
  }

  TextStyle font25() {
    return fontTextStyle(
      fontSize: 25,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.medium,
    );
  }

  TextStyle font26() {
    return fontTextStyle(
      fontSize: 26,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.medium,
    );
  }

  /// `fontSize`: `28`, `color`: `primary` bold
  TextStyle font28() {
    return fontTextStyle(
      fontSize: 28,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.medium,
    );
  }

  /// `fontSize`: `30`, `color`: `primary` regular
  TextStyle font30() {
    return fontTextStyle(
      fontSize: 30,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.medium,
    );
  }
  TextStyle font32() {
    return fontTextStyle(
      fontSize: 32,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.medium,
    );
  }
  /// `fontSize`: `64`, `color`: `primary` regular
  TextStyle font64() {
    return fontTextStyle(
      fontSize: 64,
      color: cvColors().textFirst,
      fontWeight: MSXFontWeightXT.medium,
    );
  }
  TextStyle fontTextStyle(
      {required double fontSize,
        required Color color,
        required FontWeight fontWeight}) {
    return TextStyle(
      fontSize: fontSize,
      color: color,
      fontFamily: "Switzer",
      fontFamilyFallback: const ['PingFang SC', 'Roboto'],
      fontWeight: fontWeight,
    );
  }
}
