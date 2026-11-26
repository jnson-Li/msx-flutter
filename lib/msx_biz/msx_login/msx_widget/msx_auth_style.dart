import 'package:msx/msx_common/msx_common_export.dart';

/// 登录域使用已有输入/按钮色板，避免深色输入框落到页面背景色。
MSXCommonButton msxAuthButton(BuildContext context, String text,
    {Key? key,
    bool enable = true,
    VoidCallback? onTap,
    bool secondary = false,
    double height = MSXUIConstants.px_48}) {
  final colors = context.cvColors();
  return MSXCommonButton(text,
      key: key,
      height: height,
      enable: enable,
      onTap: onTap,
      borderRadius: 24,
      btnStyle: MSXCommonButtonStyle.black,
      enableBackgroundColor: secondary ? colors.bgInput : colors.btnPrimary,
      enableTextColor: secondary ? colors.textFirst : colors.textInverseMain,
      disableBackgroundColor: colors.bgInput,
      disableTextColor: colors.textDisable);
}
