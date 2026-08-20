import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';


final ThemeData darkThemeData =
    ThemeData.dark().copyWith(primaryColor: Colors.black);

extension MSXThemeModeExt on ThemeMode {
  MSXColors cvColors(BuildContext context) {
    switch (this) {
      case ThemeMode.system:
        return context.cvColors();
      case ThemeMode.light:
        return MSXColors.light();
      case ThemeMode.dark:
        return MSXColors.dark();
    }
  }
}

/// 基础颜色配置类
class MSXJCBaseColor {
  // ================= 品牌色 (Brand Colors) =================
  /// 品牌色 1 - 最浅色
  static const Color primary1 = Color(0xFFF9FFEA);
  /// 品牌色 2
  static const Color primary2 = Color(0xFFF0FFC7);
  /// 品牌色 3
  static const Color primary3 = Color(0xFFE2FF8E);
  /// 品牌色 4
  static const Color primary4 = Color(0xFFD4FF5E);
  /// 品牌色 5
  static const Color primary5 = Color(0xFFC8FF3D);
  /// 品牌色 6
  static const Color primary6 = Color(0xFFBCFF2F);
  /// 品牌色 7
  static const Color primary7 = Color(0xFF96CC26);
  /// 品牌色 8
  static const Color primary8 = Color(0xFF7AA61E);
  /// 品牌色 9
  static const Color primary9 = Color(0xFF5E8018);
  /// 品牌色 10
  static const Color primary10 = Color(0xFF394D0E);
  /// 品牌色 11 - 最深色
  static const Color primary11 = Color(0xFF263309);

  // ================= 功能色 - 红色 (Functional Colors - Red) =================
  /// 红色 1 - 最浅色
  static const Color red1 = Color(0xFFFFF1F0);
  /// 红色 2
  static const Color red2 = Color(0xFFFFDCDC);
  /// 红色 3
  static const Color red3 = Color(0xFFFFCCCA);
  /// 红色 4
  static const Color red4 = Color(0xFFFFB7B8);
  /// 红色 5
  static const Color red5 = Color(0xFFFC8D93);
  /// 红色 6
  static const Color red6 = Color(0xFFF0616D);
  /// 红色 7
  static const Color red7 = Color(0xFFC94756);
  /// 红色 8
  static const Color red8 = Color(0xFFA33142);
  /// 红色 9
  static const Color red9 = Color(0xFF7D1F30);
  /// 红色 10
  static const Color red10 = Color(0xFF571523);
  /// 红色 11 - 最深色
  static const Color red11 = Color(0xFF470715);
  /// 红色 12 - red6 20%透明
  static const Color red12 = Color(0x33F0616D);
  /// 红色 13 - red6 15%透明
  static const Color red13 = Color(0x26F0616D);

  // ================= 功能色 - 绿色 (Functional Colors - Green) =================
  /// 绿色 1 - 最浅色
  static const Color green1 = Color(0xFFE4F2EA);
  /// 绿色 2
  static const Color green2 = Color(0xFFBFE9D2);
  /// 绿色 3
  static const Color green3 = Color(0xFF8FD8B2);
  /// 绿色 4
  static const Color green4 = Color(0xFF64CC9A);
  /// 绿色 5
  static const Color green5 = Color(0xFF3FBF86);
  /// 绿色 6
  static const Color green6 = Color(0xFF1FB375);
  /// 绿色 7
  static const Color green7 = Color(0xFF118C5D);
  /// 绿色 8
  static const Color green8 = Color(0xFF076645);
  /// 绿色 9
  static const Color green9 = Color(0xFF01402C);
  /// 绿色 10
  static const Color green10 = Color(0xFF033123);
  /// 绿色 11 - 最深色
  static const Color green11 = Color(0xFF01261B);
  /// 绿色 12 - green6 20%透明
  static const Color green12 = Color(0x331FB375);
  /// 绿色 13 - green6 15%透明
  static const Color green13 = Color(0x261FB375);

  // ================= 功能色 - 橙色 (Functional Colors - Orange) =================
  /// 橙色 1 - 最浅色
  static const Color orange1 = Color(0xFFFFF7ED);
  /// 橙色 2
  static const Color orange2 = Color(0xFFFFEDD5);
  /// 橙色 3
  static const Color orange3 = Color(0xFFFED7AA);
  /// 橙色 4
  static const Color orange4 = Color(0xFFFDBA74);
  /// 橙色 5
  static const Color orange5 = Color(0xFFFB923C);
  /// 橙色 6
  static const Color orange6 = Color(0xFFFF6F23);
  /// 橙色 7
  static const Color orange7 = Color(0xFFEA580C);
  /// 橙色 8
  static const Color orange8 = Color(0xFFC2410C);
  /// 橙色 9
  static const Color orange9 = Color(0xFF9A3412);
  /// 橙色 10
  static const Color orange10 = Color(0xFF7C2D12);
  /// 橙色 11 - 最深色
  static const Color orange11 = Color(0xFF431407);

  // ================= 中性色 (Neutral Colors) =================
  /// 灰色 1 - 白色
  static const Color gray1 = Color(0xFFFFFFFF);
  /// 灰色 2
  static const Color gray2 = Color(0xFFF7F7FA);
  /// 灰色 3
  static const Color gray3 = Color(0xFFEAEAED);
  /// 灰色 4
  static const Color gray4 = Color(0xFFDEDFE0);
  /// 灰色 5
  static const Color gray5 = Color(0xFFC3C3C7);
  /// 灰色 6
  static const Color gray6 = Color(0xFF8E8E92);
  /// 灰色 7
  static const Color gray7 = Color(0xFF57585C);
  /// 灰色 8
  static const Color gray8 = Color(0xFF38393D);
  /// 灰色 9 #18191B
  static const Color gray9 = Color(0xFF18191B);
  /// 灰色 10
  static const Color gray10 = Color(0xFF131516);
  /// 灰色 11
  static const Color gray11 = Color(0xFF070808);
  /// 灰色 12 #0D0E0F
  static const Color gray12 = Color(0xFF0D0E0F);
  /// 灰色 13 - 黑色
  static const Color gray13 = Color(0xFF0E0F11);
  /// 黑色
  static const Color black = Color(0xFF070808);

}

class MSXColors {
  // late Color appMain;

  //----------------------------------开始------------最新色值规范----------------------------------------------------

  // ================= static =================
  /// 双极模式黑色
  late Color colorBlack;
  /// 双极模式白色
  late Color colorWhite;

  // ================= background =================
  /// 整体页面背景
  late Color bgFirst;
  /// 次级页面背景
  late Color bgSecond;
  /// 次级页面背景2
  late Color bgSecondTwo;
  /// 下层模块背景
  late Color bgThird;
  /// 禁用/禁用按钮背景
  late Color bgDisable;
  /// 品牌色背景
  late Color bgBrand;
  /// 橙色背景
  late Color bgOrange;
  /// 主要反色背景
  late Color bgInversePrimary;
  /// 次要反色背景
  late Color bgInverseSecondary;
  /// 第三级反色背景
  late Color bgInverseTertiary;
  /// 下拉菜单背景
  late Color bgInverseDisable;
  /// 输入框背景
  late Color bgInput;
  /// 气泡背景
  late Color bgTooltip;
  /// 蒙版背景
  late Color bgMask;
  ///
  late Color bgQuaternary;


  // ================= text / icon =================
  /// 主题文字/图标色
  late Color textFirst;
  /// 次级文字/图标色
  late Color textSecond;
  /// 三级文字/图标色
  late Color textThird;
  /// 四级文字/图标禁用色
  late Color textDisable;
  /// 主题反色文字/图标色
  late Color textInverseMain;
  /// 次级反色文字/图标色
  late Color textInverseSecondary;
  /// 三级反色文字/图标色
  late Color textInverseTertiary;
  /// 红色文字/图标色
  late Color textError;
  /// 成功文字/图标色
  late Color textSuccess;
  /// 警告文字/图标色
  late Color textWarning;

  late Color textBrand;

  // ================= link =================
  /// 链接默认
  late Color linkNormal;
  /// 链接点击
  late Color linkClick;
  /// 链接禁用
  late Color linkDisable;

  // ================= border =================
  /// 分割线/表格
  late Color borderGutter;
  /// 分割线/边框 lineSubtle
  late Color borderSubtle;
  /// 边框 lineStrong
  late Color borderStrong;
  /// 输入框边框
  late Color borderInput;

  // ================= layer =================
  /// 弹窗背景
  late Color layerModel;
  /// 卡片背景
  late Color layerCard;
  /// 其他背景
  late Color layerBg;
  /// 下拉菜单选中
  late Color layerDropdown;
  /// tab选中项
  late Color layerActive;

  // ================= Brand & function =================
  /// 品牌色点击
  late Color primaryClick;
  /// 品牌色禁用
  late Color primaryDisable;
  /// 绿色点击
  late Color greenClick;
  /// 绿色禁用
  late Color greenDisable;
  /// 红色点击
  late Color redClick;
  /// 红色禁用
  late Color redDisable;
  /// 橙色点击
  late Color orangeClick;
  /// 橙色禁用
  late Color orangeDisable;

  // ================= JuPay & function =================
  // 灰色背景
  late Color grayBg;

  //----------------------------------结束------------最新色值规范----------------------------------------------------

  final Color green = const Color(0xFF1FB375);
  final Color greenA40 = const Color(0x661FB375);
  final Color greenA20 = const Color(0x331FB375);
  final Color greenA10 = const Color(0x1A1FB375);
  final Color greenA03 = const Color(0x081FB375);
  final Color greenA006 = const Color(0x021FB375);

  final Color red = const Color(0xFFF0616D);
  final Color redA40 = const Color(0x66F0616D);
  final Color redA20 = const Color(0x33F0616D);
  final Color redA10 = const Color(0x1AF0616D);
  final Color redA03 = const Color(0x08F0616D);
  final Color redA006 = const Color(0x02F0616D);


  final Color orange = const Color(0xFFF97316);
  final Color orangeA40 = const Color(0x66F97316);
  final Color orangeA20 = const Color(0x33F97316);
  final Color orangeA10 = const Color(0x1AF97316);
  final Color orangeA15 = const Color(0x26F97316);
  final Color orangeA03 = const Color(0x08F97316);
  final Color orangeA006 = const Color(0x02F97316);
  final Color gray04=const Color(0x0000000A);

  // MSX 品牌色
  /// 品牌色
  final Color main = const Color(0xFFBCFF2F);
  final Color mainA40 = const Color(0x66BCFF2F);
  final Color mainA20 = const Color(0x33BCFF2F);
  final Color mainA10 = const Color(0x1ABCFF2F);
  final Color mainA03 = const Color(0x08BCFF2F);
  final Color mainA006 = const Color(0x02BCFF2F);
  final Color main7 = const Color(0xFF96CC26);

  final Color yellow = const Color(0xFFBCFF2F);

  //icon
  late Color iconFillColor;

  //Divider
  late Color divideFirstLine;
  late Color divideSecondLine;
  late Color devideThiredLine;

  //Fill
  late Color fillFirstColor;
  late Color fillSecondColor;
  late Color fillThirdColor;
  late Color fillFourthColor;

  //Background
  late Color backgroundThird;

  /// 蒙版色
  late Color maskFirstColor;
  late Color maskSecondColor;

  /// Button
  late Color buttonDisabledColor;
  late Color buttonBorder;

  final Color white = const Color(0xFFFFFFFF);
  final Color black = const Color(0xFF2D2D2E);
  final Color blackA20 = const Color(0x33000000);
  final Color blue = const Color(0xFF238FDD);
  final Color blueA10 = const Color(0x1A238FDD);
  final Color purple = const Color(0xFF5C00F3);
  final Color purpleA10 = const Color(0x1A5C00F3);
  final Color textBlack = const Color(0xCC000000);
  final Color textWhite = const Color(0xFFFFFFFF);
  final Color textBlackA40 = const Color(0x66000000);
  final Color textWhiteA40 = const Color(0x66FFFFFF);
  final Color textWhiteA60 = const Color(0x99FFFFFF);
  final Color maskBackground = const Color(0x66000000);

  final Color toastBackground = const Color(0xBF000000);
  final Color blackShadow = const Color(0x0D000000);
  final Color popColor = const Color(0x00C4C4C4);
  final Color textIconCommonSecondary2 = const Color(0xFFFEFEFE);
  final Color textIconCommonPrimary2 = const Color(0xFF9E9FA1);

  final Color businessAuthenticationTextColor = const Color(0xFF00C87C);

  final Color businessAuthenticationStartColor = const Color(0xFFCCFFEB);
  final Color businessAuthenticationEndColor = const Color(0xFFE6FAF2);

  late Color textFirstWhiteBlack;
  late Color textSecondWhiteBlack;
  late Color textThirdWhiteBlack;
  late Color textPromptWhiteBlack;

  late Color textPrompt;
  late Color inputBackground;
  late Color splashColor;
  late Color highlightColor;
  late Color dialogBackground;
  late Color whiteBlack;
  late Color whiteBlackA80;
  late Color whiteBlackA60;
  late Color whiteBlackA40;
  late Color whiteBlackA20;
  late Color whiteBlackA8;
  late Color blackWhite;
  late Color blackWhiteA80;
  late Color blackWhiteA60;
  late Color blackWhiteA40;
  late Color blackWhiteA20;
  late Color blackWhiteA8;

  late Color backgroundCountDown;

  // 上涨颜色
  late Color positive;

  // 下跌颜色
  late Color negative;
  late Color positiveA10;
  late Color negativeA10;
  late Color positiveA20;
  late Color negativeA20;
  late Color positiveA40;
  late Color negativeA40;

  late Color backgroundButton;
  late Color textIconCommonQuaternary;
  late Color textIconCommonAuxiliary;

  late Color textIconBrandMain;
  late Color textIconBrandMainA40;
  late Color textIconBrandMainA20;
  late Color textIconBrandMainA10;

  late Color textIconBrandRed;
  late Color textIconBrandRedA40;
  late Color textIconBrandRedA20;
  late Color textIconBrandRedA10;

  late Color textIconBrandGreen;
  late Color textIconBrandGreenA40;
  late Color textIconBrandGreenA20;
  late Color textIconBrandGreenA10;

  final Color textIconStaticPrimaryWhite = const Color(0xFFFFFFFF);
  final Color textIconStaticPrimaryBlack = const Color(0xFF333333);
  final Color textIconStaticSecondaryWhite = const Color(0x99FFFFFF);
  final Color textIconStaticTertiaryWhite = const Color(0x66FFFFFF);
  final Color textIconStaticTertiaryButton = const Color(0xFF1E1E1E);
  final Color textIconStaticDisabledButtonText = const Color(0x33000000);
  final Color textIconStaticButtonText = const Color(0xFF333333);
  final Color textIconStaticPromptText = const Color(0xFF666666);
  final Color bgShareBlack = const Color(0xFF1D1D1F);
  final Color bgStaticTertiaryBlack = const Color(0xFF000000);
  final Color textIconRebateHints = const Color(0xFF646468);
  final Color textInvovationScanDesText = const Color(0xFF929296);
  final Color bgInvitationCode= const Color(0xFF1E1E20);
  final Color cryptoBg= const Color(0xFFF4F4F6);

  late Color bgCommonWhiteA5;
  late Color bgCommonWhiteA60;

  /// 四级背景色
  late Color bgCommonQuaternary;

  late Color bgButtonRed;
  late Color bgButtonGreen;
  late Color bgButtonGray;

  late Color bgTagYellow;
  late Color bgTagRed;
  late Color bgTagGreen;
  late Color bgTagGrey;

  late Color bgIconBg;
  late Color bgIconBgBlack;
  late Color bgInputBoxBg;

  late Color bgStaticPrimaryBlack;
  late Color bgStaticMask;
  late Color bgStaticToast;
  late Color bgStaticIcon;
  late Color bgStaticInputBoxHomePage;

  late Color bgChartGreen;
  late Color bgChartBlue;
  late Color bgChartPurple;
  late Color bgChartOrange;
  late Color bgChartSecondBlue;

  late Color bgStrokePrimaryLine;
  late Color bgStrokeTertiaryLine;
  late Color iconWhiteBlackBg;
  static final MSXColors _dark = MSXColors._darkInternal();
  static final MSXColors _light = MSXColors._lightInternal();

  void changeUpDownColors(bool greenUpRedDown) {
    if (greenUpRedDown) {
      positive = green;
      negative = red;
      positiveA10 = greenA10;
      negativeA10 = redA10;
      positiveA20 = greenA20;
      negativeA20 = redA20;
      positiveA40 = greenA40;
      negativeA40 = redA40;
    } else {
      positive = red;
      negative = green;
      positiveA10 = redA10;
      negativeA10 = greenA10;
      positiveA20 = redA20;
      negativeA20 = greenA20;
      positiveA40 = redA40;
      negativeA40 = greenA40;
    }
  }

  MSXColors._darkInternal() {
    /* 新版本颜色值 */
    iconFillColor = const Color(0xFF9F9FA3);

    divideFirstLine = const Color(0xFF2E2E2E);
    divideSecondLine = const Color(0xFF2E2E2E);
    devideThiredLine = const Color(0xFF3C3C3C);

    buttonDisabledColor = const Color(0xFF2E2E2E);
    buttonBorder = const Color(0xFF2E2E2E);

    fillFirstColor = const Color(0xFF242424);
    fillSecondColor = const Color(0xFF282828);
    fillThirdColor = const Color(0xFF38383A);
    fillFourthColor = const Color(0xFF121212);

    backgroundThird = const Color(0xFF1E1E20);

    maskFirstColor = const Color(0x7F000000);
    maskSecondColor = const Color(0x33000000);

    //----------------------------------开始------------最新色值规范----------------------------------------------------
    // ================= static =================
    /// 双极模式黑色
    colorBlack = MSXJCBaseColor.gray11;
    /// 双极模式白色
    colorWhite = MSXJCBaseColor.gray1;

    // ================= background =================
    /// 整体页面背景
    bgFirst = MSXJCBaseColor.gray11;
    /// 次级页面背景
    bgSecond = MSXJCBaseColor.gray10;

    /// 次级页面背景
    bgSecondTwo = MSXJCBaseColor.gray12;
    /// 下层模块背景
    bgThird = MSXJCBaseColor.gray8;
    /// 禁用/禁用按钮背景
    bgDisable = MSXJCBaseColor.gray9;
    /// 品牌色背景
    bgBrand = MSXJCBaseColor.primary11;
    bgOrange = MSXJCBaseColor.orange11;
    /// 主要反色背景
    bgInversePrimary = MSXJCBaseColor.gray1;
    /// 次要反色背景
    bgInverseSecondary = MSXJCBaseColor.gray2;
    /// 第三级反色背景
    bgInverseTertiary = MSXJCBaseColor.gray4;
    /// 下拉菜单背景
    bgInverseDisable = MSXJCBaseColor.gray4;
    /// 输入框背景
    bgInput = MSXJCBaseColor.gray9;
    /// 气泡背景
    bgTooltip = MSXJCBaseColor.gray8;
    /// 蒙版背景
    bgMask = const Color(0xB3000000); // black 70% -- UI gray-9

    bgQuaternary = MSXJCBaseColor.orange11;


    // ================= text / icon =================
    /// 主要文字/图标色
    textFirst = MSXJCBaseColor.gray2;
    /// 次要文字/图标色
    textSecond = MSXJCBaseColor.gray3;
    /// 三级文字/图标色
    textThird = MSXJCBaseColor.gray6;
    /// 四级文字/图标色
    textDisable = MSXJCBaseColor.gray7;
    /// 主要文字/图标反色
    textInverseMain = MSXJCBaseColor.gray11;
    /// 次要文字/图标反色
    textInverseSecondary = MSXJCBaseColor.gray7;
    /// 三级文字/图标反色
    textInverseTertiary = MSXJCBaseColor.gray6;
    /// 错误文字/图标色
    textError = MSXJCBaseColor.red6;
    /// 成功文字/图标色
    textSuccess = MSXJCBaseColor.green6;
    /// 警告文字/图标色
    textWarning = MSXJCBaseColor.orange6;

    textBrand = MSXJCBaseColor.orange6;


    // ================= link =================
    /// 链接默认
    linkNormal = MSXJCBaseColor.primary7;
    /// 链接点击
    linkClick = MSXJCBaseColor.primary8;
    /// 链接禁用
    linkDisable = MSXJCBaseColor.primary9;

    // ================= border =================
    /// 分割线/水槽
    borderGutter = MSXJCBaseColor.gray1;
    /// 分割线/边框
    borderSubtle = MSXJCBaseColor.gray9;
    /// 边框
    borderStrong = MSXJCBaseColor.gray8;
    /// 输入框点击
    borderInput = MSXJCBaseColor.gray2;

    // ================= layer =================
    /// 弹窗背景
    layerModel = MSXJCBaseColor.gray11;
    /// 卡片背景
    layerCard = MSXJCBaseColor.gray10;
    /// 其他背景
    layerBg = MSXJCBaseColor.gray9;
    /// 下拉菜单选中
    layerDropdown = MSXJCBaseColor.gray8;
    /// tab选中项
    layerActive = MSXJCBaseColor.gray8;

    // ================= Brand & function =================
    /// 品牌色点击
    primaryClick = MSXJCBaseColor.primary8;
    /// 品牌色禁用
    primaryDisable = MSXJCBaseColor.primary9;

    /// 绿色点击
    greenClick = MSXJCBaseColor.green7;
    /// 绿色禁用
    greenDisable = MSXJCBaseColor.green8;

    /// 红色点击
    redClick = MSXJCBaseColor.red7;
    /// 红色禁用
    redDisable = MSXJCBaseColor.red8;
    /// 橙色点击
    orangeClick = MSXJCBaseColor.orange7;
    /// 橙色禁用
    orangeDisable = MSXJCBaseColor.orange8;

    // ================= JuPay & function =================
    grayBg = const Color(0xFF29292E);

    //----------------------------------结束------------最新色值规范----------------------------------------------------

    /* 老版本颜色值 */

    textPrompt = const Color(0x33FFFFFF);
    blackWhite = const Color(0xFFFFFFFF);
    blackWhiteA40 = const Color(0x66FFFFFF);
    blackWhiteA60 = const Color(0x99FFFFFF);
    blackWhiteA80 = const Color(0xCCFFFFFF);
    blackWhiteA8 = const Color(0x14FFFFFF);
    blackWhiteA20 = const Color(0x33FFFFFF);
    dialogBackground = const Color(0xF22D2D2E);
    inputBackground = const Color(0x08FFFFFF);
    textFirstWhiteBlack = const Color(0xCC000000);
    textPromptWhiteBlack = const Color(0x33000000);
    textSecondWhiteBlack = const Color(0x99000000);
    textThirdWhiteBlack = const Color(0x66000000);
    whiteBlack = const Color(0xFF000000);
    whiteBlackA20 = const Color(0x33000000);
    whiteBlackA40 = const Color(0x66000000);
    whiteBlackA60 = const Color(0x99000000);
    whiteBlackA8 = const Color(0x14000000);
    whiteBlackA80 = const Color(0xCC000000);
    backgroundCountDown = const Color(0xFF18181D);
    backgroundButton = const Color(0xFF161616);
    splashColor = const Color(0x08FFFFFF);
    highlightColor = const Color(0x08FFFFFF);

    ///  新的颜色

    textIconCommonQuaternary = const Color(0x33FFFFFF);
    textIconCommonAuxiliary = const Color.fromARGB(19, 144, 63, 63);

    textIconBrandMain = main;
    textIconBrandMainA40 = mainA40;
    textIconBrandMainA20 = mainA20;
    textIconBrandMainA10 = mainA10;

    textIconBrandRed = red;
    textIconBrandRedA40 = redA40;
    textIconBrandRedA20 = redA20;
    textIconBrandRedA10 = redA10;

    textIconBrandGreen = green;
    textIconBrandGreenA40 = greenA40;
    textIconBrandGreenA20 = greenA20;
    textIconBrandGreenA10 = greenA10;

    bgCommonWhiteA5 = const Color(0x0D121212);
    bgCommonWhiteA60 = const Color(0x99000000);

    bgCommonQuaternary = const Color(0xFF1E1E20);

    bgButtonRed = red;
    bgButtonGreen = green;
    bgButtonGray = const Color(0x14FFFFFF);

    bgTagYellow = mainA10;
    bgTagRed = redA10;
    bgTagGreen = greenA10;
    bgTagGrey = const Color(0x0DFFFFFF);

    bgIconBg = const Color(0x0DFFFFFF);
    bgIconBgBlack = const Color(0xFFF5F5F7);
    bgInputBoxBg = const Color(0x07FFFFFF);

    bgStaticPrimaryBlack = const Color(0xFF121212);
    bgStaticMask = const Color(0x66000000);
    bgStaticToast = const Color(0x99000000);
    bgStaticIcon = const Color(0xFFCCCCCC);
    bgStaticInputBoxHomePage = const Color(0x14FFFFFF);

    bgChartGreen = green;
    bgChartBlue = blue;
    bgChartPurple = purple;
    bgChartOrange = orange;
    bgChartSecondBlue = const Color(0xFF0075FF);

    bgStrokePrimaryLine = const Color(0x07FFFFFF);
    bgStrokeTertiaryLine = const Color(0xFF222222);
    iconWhiteBlackBg= const Color(0xFF000000);
    changeUpDownColors(true);
  }

  MSXColors._lightInternal() {
    /* 新版本颜色值 */
    iconFillColor = const Color(0xFF525252);

    divideFirstLine = const Color(0xFFD2D2D7);
    divideSecondLine = const Color(0xFFE5E5E6);
    devideThiredLine = const Color(0xFFD2D2D7);

    buttonDisabledColor = const Color(0xFFD2D2D7);
    buttonBorder = const Color(0xFFE5E5E6);

    fillFirstColor = const Color(0xFFF8F8F8);
    fillSecondColor = const Color(0xFFF2F2F2);
    fillThirdColor = const Color(0xFFD9D9D9);
    fillFourthColor = const Color(0xFFFFFFFF);

    backgroundThird = const Color(0xFFF7F7F7);

    maskFirstColor = const Color(0x7F000000);
    maskSecondColor = const Color(0x33000000);

    //----------------------------------开始------------最新色值规范----------------------------------------------------
    
    // ================= static =================
    /// 双极模式黑色
    colorBlack = MSXJCBaseColor.gray11;
    /// 双极模式白色
    colorWhite = MSXJCBaseColor.gray1;

    // ================= background =================
    /// 整体页面背景
    bgFirst = MSXJCBaseColor.gray1;
    /// 次级页面背景
    bgSecond = MSXJCBaseColor.gray2;

    bgSecondTwo = MSXJCBaseColor.gray1;
    /// 下层模块背景
    bgThird = MSXJCBaseColor.gray4;
    /// 禁用/禁用按钮背景
    bgDisable = MSXJCBaseColor.gray3;
    /// 品牌色背景
    bgBrand = MSXJCBaseColor.primary1;
    bgOrange = MSXJCBaseColor.orange1;
    /// 主要反色背景
    bgInversePrimary = MSXJCBaseColor.gray11;
    /// 次要反色背景
    bgInverseSecondary = MSXJCBaseColor.gray9;
    /// 第三级反色背景
    bgInverseTertiary = MSXJCBaseColor.gray7;
    /// 下拉菜单背景
    bgInverseDisable = MSXJCBaseColor.gray8;
    /// 输入框背景
    bgInput = MSXJCBaseColor.gray2;
    /// 气泡背景
    bgTooltip = MSXJCBaseColor.gray8;
    /// 蒙版背景
    bgMask = const Color(0x59000000); // black 35%   //ui -gray-2;

    bgQuaternary = MSXJCBaseColor.orange1;

    // ================= text / icon =================
    /// 主题文字/图标色
    textFirst = MSXJCBaseColor.gray11;
    /// 次级文字/图标色
    textSecond = MSXJCBaseColor.gray7;
    /// 三级文字/图标色
    textThird = MSXJCBaseColor.gray6;
    /// 四级文字/图标禁用色
    textDisable = MSXJCBaseColor.gray5;
    /// 主题反色文字/图标色
    textInverseMain = MSXJCBaseColor.gray2;
    /// 次级反色文字/图标色
    textInverseSecondary = MSXJCBaseColor.gray5;
    /// 三级反色文字/图标色
    textInverseTertiary = MSXJCBaseColor.gray6;
    /// 红色文字/图标色
    textError = MSXJCBaseColor.red6;
    /// 成功文字/图标色
    textSuccess = MSXJCBaseColor.green6;
    /// 警告文字/图标色
    textWarning = MSXJCBaseColor.orange6;
    textBrand =  MSXJCBaseColor.orange6;

    // ================= link =================
    /// 链接默认
    linkNormal = MSXJCBaseColor.primary7;
    /// 链接点击
    linkClick = MSXJCBaseColor.primary8;
    /// 链接禁用
    linkDisable = MSXJCBaseColor.primary3;

    // ================= border =================
    /// 分割线/表格
    borderGutter = MSXJCBaseColor.gray2;
    /// 分割线/边框
    borderSubtle = MSXJCBaseColor.gray3;
    /// 边框
    borderStrong = MSXJCBaseColor.gray4;
    /// 输入框边框
    borderInput = MSXJCBaseColor.gray9;

    // ================= layer =================
    /// 弹窗背景
    layerModel = MSXJCBaseColor.gray1;
    /// 卡片背景
    layerCard = MSXJCBaseColor.gray2;
    /// 其他背景
    layerBg = MSXJCBaseColor.gray3;
    /// 下拉菜单背景
    layerDropdown = MSXJCBaseColor.gray4;
    /// tab 选中背景
    layerActive = MSXJCBaseColor.gray1;

    // ================= Brand & function =================
    /// 品牌色点击
    primaryClick = MSXJCBaseColor.primary8;
    /// 品牌色禁用
    primaryDisable = MSXJCBaseColor.primary3;
    /// 绿色点击
    greenClick = MSXJCBaseColor.green7;
    /// 绿色禁用
    greenDisable = MSXJCBaseColor.green3;
    /// 红色点击
    redClick = MSXJCBaseColor.red7;
    /// 红色禁用
    redDisable = MSXJCBaseColor.red3;
    ///橙色点击
    orangeClick = MSXJCBaseColor.orange7;
    /// 橙色禁用
    orangeDisable = MSXJCBaseColor.orange3;
    // ================= JuPay & function =================
    grayBg = const Color(0xFFEFEFF5);

    //----------------------------------结束------------最新色值规范----------------------------------------------------

    /* 老版本颜色值 */
    textPrompt = const Color(0x99000000);
    blackWhite = const Color(0xFF000000);
    blackWhiteA40 = const Color(0x66000000);
    blackWhiteA60 = const Color(0x99000000);
    blackWhiteA80 = const Color(0xCC000000);
    blackWhiteA8 = const Color(0x14000000);
    blackWhiteA20 = const Color(0x33000000);
    dialogBackground = const Color(0xF2FFFFFF);
    inputBackground = const Color(0x08000000);

    textFirstWhiteBlack = const Color(0xFFFFFFFF);
    textPromptWhiteBlack = const Color(0x33FFFFFF);
    textSecondWhiteBlack = const Color(0x99FFFFFF);
    textThirdWhiteBlack = const Color(0x66FFFFFF);
    whiteBlack = const Color(0xFFFFFFFF);
    whiteBlackA20 = const Color(0x33FFFFFF);
    whiteBlackA40 = const Color(0x66FFFFFF);
    whiteBlackA60 = const Color(0x99FFFFFF);
    whiteBlackA8 = const Color(0x14FFFFFF);
    whiteBlackA80 = const Color(0xCCFFFFFF);
    backgroundCountDown = const Color(0xFFF5F5F5);
    backgroundButton = const Color(0xFFF8F8F8);

    ///  新的颜色
    splashColor = const Color(0x08000000);
    highlightColor = const Color(0x08000000);


    textIconCommonQuaternary = const Color(0xFFCCCCCC);
    textIconCommonAuxiliary = const Color.fromARGB(255, 131, 111, 111);


    textIconBrandMain = main;
    textIconBrandMainA40 = mainA40;
    textIconBrandMainA20 = mainA20;
    textIconBrandMainA10 = mainA10;

    textIconBrandRed = red;
    textIconBrandRedA40 = redA40;
    textIconBrandRedA20 = redA20;
    textIconBrandRedA10 = redA10;

    textIconBrandGreen = green;
    textIconBrandGreenA40 = greenA40;
    textIconBrandGreenA20 = greenA20;
    textIconBrandGreenA10 = greenA10;

    bgCommonQuaternary = const Color(0xFFF9F9F9);

    bgCommonWhiteA5 = const Color(0x0DFFFFFF);
    bgCommonWhiteA60 = const Color(0x99FFFFFF);


    bgButtonRed = red;
    bgButtonGreen = green;
    bgButtonGray = const Color(0xFFEBEBEB);

    bgTagYellow = mainA10;
    bgTagRed = redA10;
    bgTagGreen = greenA10;
    bgTagGrey = const Color(0xFFF3F3F3);

    bgIconBg = const Color(0xFFF3F3F3);
    bgIconBgBlack = const Color(0xFF1D1D1F);
    bgInputBoxBg = const Color(0xFFF7F7F7);

    bgStaticPrimaryBlack = const Color(0xFF121212);
    bgStaticMask = const Color(0x66000000);
    bgStaticToast = const Color(0x99000000);
    bgStaticIcon = const Color(0xFFCCCCCC);
    bgStaticInputBoxHomePage = const Color(0x14FFFFFF);

    bgChartGreen = green;
    bgChartBlue = blue;
    bgChartPurple = purple;
    bgChartOrange = orange;
    bgChartSecondBlue = const Color(0xFF0075FF);

    bgStrokePrimaryLine = const Color(0xFFF7F7F7);
    bgStrokeTertiaryLine = const Color(0xFFEBEBEB);
    iconWhiteBlackBg= const Color(0xFFFFFFFF);

    changeUpDownColors(true);
  }

  factory MSXColors.light() => MSXColors._light;

  factory MSXColors.dark() => MSXColors._dark;
}
