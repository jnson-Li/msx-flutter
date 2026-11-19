import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import '../msx_state/msx_security_level_state.dart';
import '../msx_model/msx_security_score.dart';
export '../msx_model/msx_security_score.dart';

/// 安全等级文本组件方法
Widget buildSecurityLevelText(
  BuildContext context, {
  double fontSize = 10,
  FontWeight fontWeight = FontWeight.w400,
  bool isLabel = false,
  MSXSecurityLevelState? state,
}) {
  final securityLevel =
      (state ?? MSXSecurityLevelState.instance).snapshot?.score;
  if (securityLevel == null) {
    return Text('--', style: context.cvColors().textSecond.s12W400.copyWith(
      fontSize: fontSize, fontWeight: fontWeight));
  }
  final String text;
  final Color color;
  switch (securityLevelGrade(securityLevel)) {
    case MSXSecurityLevelGrade.low:
      text = isLabel ? context.l10n().tfa_low_safety : context.l10n().tfa_low;
      color = context.cvColors().textError;
      break;
    case MSXSecurityLevelGrade.middle:
      text = isLabel
          ? context.l10n().tfa_middle_safety
          : context.l10n().tfa_middle;
      color = context.cvColors().textWarning;
      break;
    case MSXSecurityLevelGrade.high:
      text = isLabel ? context.l10n().tfa_high_safety : context.l10n().tfa_high;
      color = context.cvColors().textSuccess;
      break;
  }
  return Text(text,
      style:
          color.s12W400.copyWith(fontSize: fontSize, fontWeight: fontWeight));
}

Color getSecurityLevelColor(BuildContext context,
    {int? securityLevel, MSXSecurityLevelState? state}) {
  securityLevel ??= (state ?? MSXSecurityLevelState.instance).snapshot?.score;
  if (securityLevel == null) return context.cvColors().textSecond;
  switch (securityLevelGrade(securityLevel)) {
    case MSXSecurityLevelGrade.low:
      return context.cvColors().textError;
    case MSXSecurityLevelGrade.middle:
      return context.cvColors().textWarning;
    case MSXSecurityLevelGrade.high:
      return context.cvColors().textSuccess;
  }
}
