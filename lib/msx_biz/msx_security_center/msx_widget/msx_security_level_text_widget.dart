import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// 安全等级文本组件方法
Widget buildSecurityLevelText(
  BuildContext context, {
  double fontSize = 10,
  FontWeight fontWeight = FontWeight.w400,
  bool isLabel = false,
}) {
  final securityLevel = MSXUserInfoManager().getUserInfo()?.securityLevel() ?? 0;

  if (securityLevel <= 1) {
    return Text(isLabel ? context.l10n().tfa_low_safety : context.l10n().tfa_low,
        style: context.cvColors().red.s12W400.copyWith(fontSize: fontSize, fontWeight: fontWeight));
  } else if (securityLevel < 4) {
    return Text(
      isLabel ? context.l10n().tfa_middle_safety : context.l10n().tfa_middle,
      style: context.cvColors().orange.s12W400.copyWith(fontSize: fontSize, fontWeight: fontWeight),
    );
  } else {
    return Text(
      isLabel ? context.l10n().tfa_high_safety : context.l10n().tfa_high,
      style: context.cvColors().green.s12W400.copyWith(fontSize: fontSize, fontWeight: fontWeight),
    );
  }
}

Color getSecurityLevelColor(BuildContext context, {int? securityLevel}) {
  if (securityLevel == null) {
    securityLevel = MSXUserInfoManager().getUserInfo()?.securityLevel() ?? 0;
  }
  if (securityLevel <= 1) {
    return context.cvColors().red;
  } else if (securityLevel < 4) {
    return context.cvColors().orange;
  } else {
    return context.cvColors().green;
  }
}
