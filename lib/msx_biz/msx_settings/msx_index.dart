import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_settings/msx_colors_settings/msx_up_down_colors_settings.dart';
import 'package:msx/msx_biz/msx_settings/msx_notification_settings/msx_notification_settings.dart';
import 'package:msx/msx_biz/msx_settings/msx_theme_mode/msx_theme_mode_page.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_settings/msx_notification_settings/msx_notifications_language_settingsPage.dart';

class MSXSettingsRouters {
  // 通知设置
  static const settingsNotificationPath = "/settings-notification";
  //  涨跌颜色设置
  static const colorsSettingsPath = "/up-down-colors-setting";
  //  主题模式设置
  static const themeModelPath = "/theme_model";
  // 通知设置语言
  static const notificationLangPath = "/settings-notification-language";

  // 通知设置语言
  static String settingsNotificationLanguagePath(String lang) {
    return "$notificationLangPath?lang=$lang";
  }

  static final routersList = [
    GoRoute(
      path: settingsNotificationPath,
      builder: (context, state) {
        return const MSXNotificationsSettingsPage();
      },
    ),
    GoRoute(
      path: notificationLangPath,
      builder: (BuildContext context, GoRouterState state) {
        final currentLang = state.queryParams['lang'] ?? "English";
        return MSXNotificationsLanguageSettingsPage(
          currentLang: currentLang,
        );
      },
    ),
    GoRoute(
      path: colorsSettingsPath,
      builder: (BuildContext context, GoRouterState state) {
        return const MSXUpDownColorSettingsPage();
      },
    ),
    GoRoute(
      path: themeModelPath,
      builder: (BuildContext context, GoRouterState state) {
        return const MSXThemeModePage();
      },
    ),
  ];
}
