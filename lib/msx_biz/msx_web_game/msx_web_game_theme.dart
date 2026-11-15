import 'package:flutter/painting.dart';

/// WebGame 弹窗和页面配色，色值与 RN 的 `transferAuthModalTheme.ts`、`oauthModalTheme.ts` 一致。
///
/// 配色按页面最终主题（dark / light）取值，而不是按 App 主题：
/// 应用可通过 `extraInfo` 指定主题，因此页面与弹窗必须使用同一份配色。

/// 页面背景与标题栏配色，取自 RN `jsTheme` 的 bgColor、colorText、colorBorderHeader3、colorBgRh、colorIcon。
class MSXWebGamePageColors {
  const MSXWebGamePageColors({
    required this.background,
    required this.text,
    required this.closeBorder,
    required this.closeBackground,
    required this.icon,
    required this.loader,
  });

  final Color background;
  final Color text;
  final Color closeBorder;
  final Color closeBackground;
  final Color icon;
  final Color loader;

  static const dark = MSXWebGamePageColors(
    background: Color(0xFF000000),
    text: Color(0xFFFFFFFF),
    closeBorder: Color(0x29FFFFFF),
    closeBackground: Color(0x14FFFFFF),
    icon: Color(0xE6FFFFFF),
    loader: Color(0xFF4F46E5),
  );

  static const light = MSXWebGamePageColors(
    background: Color(0xFFFFFFFF),
    text: Color(0xFF000000),
    closeBorder: Color(0xFFD9D9D9),
    closeBackground: Color(0xFFF8F8F8),
    icon: Color(0xFF000000),
    loader: Color(0xFF4F46E5),
  );

  static MSXWebGamePageColors of(String theme) =>
      theme == 'light' ? light : dark;
}

/// OAuth 授权与隐私协议弹窗配色。
class MSXOAuthModalColors {
  const MSXOAuthModalColors({
    required this.overlay,
    required this.privacyCard,
    required this.privacyTitle,
    required this.privacyContent,
    required this.privacyCancelBg,
    required this.privacyCancelText,
    required this.privacyConfirmBg,
    required this.privacyConfirmText,
    required this.loader,
    required this.oauthCard,
    required this.oauthTitle,
    required this.oauthSubtitle,
    required this.oauthPermText,
    required this.oauthBullet,
    required this.oauthDescription,
    required this.oauthTip,
    required this.oauthCancelBg,
    required this.oauthCancelText,
    required this.oauthConfirmBg,
    required this.oauthConfirmText,
    required this.iconPlaceholderBg,
  });

  final Color overlay;
  final Color privacyCard;
  final Color privacyTitle;
  final Color privacyContent;
  final Color privacyCancelBg;
  final Color privacyCancelText;
  final Color privacyConfirmBg;
  final Color privacyConfirmText;
  final Color loader;
  final Color oauthCard;
  final Color oauthTitle;
  final Color oauthSubtitle;
  final Color oauthPermText;
  final Color oauthBullet;
  final Color oauthDescription;
  final Color oauthTip;
  final Color oauthCancelBg;
  final Color oauthCancelText;
  final Color oauthConfirmBg;
  final Color oauthConfirmText;
  final Color iconPlaceholderBg;

  static const dark = MSXOAuthModalColors(
    overlay: Color(0xB8000000),
    privacyCard: Color(0xFF1A1A1A),
    privacyTitle: Color(0xFFFFFFFF),
    privacyContent: Color(0xB8FFFFFF),
    privacyCancelBg: Color(0xFF333333),
    privacyCancelText: Color(0xFFFFFFFF),
    privacyConfirmBg: Color(0xFFBCFF2F),
    privacyConfirmText: Color(0xFF000000),
    loader: Color(0xFF000000),
    oauthCard: Color(0xFF1A1A1A),
    oauthTitle: Color(0xFFFFFFFF),
    oauthSubtitle: Color(0x8CFFFFFF),
    oauthPermText: Color(0xB8FFFFFF),
    oauthBullet: Color(0xFFBCFF2F),
    oauthDescription: Color(0x73FFFFFF),
    oauthTip: Color(0x73FFFFFF),
    oauthCancelBg: Color(0xFF333333),
    oauthCancelText: Color(0xFFFFFFFF),
    oauthConfirmBg: Color(0xFFBCFF2F),
    oauthConfirmText: Color(0xFF000000),
    iconPlaceholderBg: Color(0xFFBCFF2F),
  );

  static const light = MSXOAuthModalColors(
    overlay: Color(0x80000000),
    privacyCard: Color(0xFFFFFFFF),
    privacyTitle: Color(0xFF000000),
    privacyContent: Color(0xFF626262),
    privacyCancelBg: Color(0xFFF3F4F6),
    privacyCancelText: Color(0xFF626262),
    privacyConfirmBg: Color(0xFFB9F736),
    privacyConfirmText: Color(0xFFFFFFFF),
    loader: Color(0xFFFFFFFF),
    oauthCard: Color(0xFFFFFFFF),
    oauthTitle: Color(0xFF111111),
    oauthSubtitle: Color(0xFF666666),
    oauthPermText: Color(0xFF333333),
    oauthBullet: Color(0xFF55B813),
    oauthDescription: Color(0xFF999999),
    oauthTip: Color(0xFFAAAAAA),
    oauthCancelBg: Color(0xFFF3F4F6),
    oauthCancelText: Color(0xFF555555),
    oauthConfirmBg: Color(0xFF55B813),
    oauthConfirmText: Color(0xFFFFFFFF),
    iconPlaceholderBg: Color(0xFF55B813),
  );

  static MSXOAuthModalColors of(String theme) =>
      theme == 'light' ? light : dark;
}
