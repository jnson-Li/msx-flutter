import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/generated/jc_assets.dart';

enum MSXNotificationTag {
  /// 跟单提醒
  copyTrading('COPY_TRADING');

  final String value;

  const MSXNotificationTag(this.value);

  static MSXNotificationTag? fromString(dynamic value) => MSXNotificationTag.values
      .firstOrNullWhere(
        (element) => element.value == value,
      );
}

enum MSXNotificationType {
  /// 系统
  system(1),

  /// 最新上线
  latestOnline(2),

  /// 热门活动
  popularActivity(3),

  /// 重要公告
  important(4);

  final int value;

  const MSXNotificationType(this.value);

  static MSXNotificationType? fromInt(dynamic value) => MSXNotificationType.values
      .firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXNotificationType.system:
        return context.l10n().notification_system;
      case MSXNotificationType.latestOnline:
        return context.l10n().notification_latest_online;
      case MSXNotificationType.popularActivity:
        return context.l10n().notification_popular_events;
      case MSXNotificationType.important:
        return context.l10n().notification_important_announcements;
    }
  }

  String iconPath(BuildContext context) {
    switch (this) {
      case MSXNotificationType.system:
        return MsximageAsset.assetSvgMsxIconsNotificationSystems;
      case MSXNotificationType.latestOnline:
        return MsximageAsset.assetSvgMsxIconsNotificationNewListings;
      case MSXNotificationType.popularActivity:
        return MsximageAsset.assetSvgMsxIconsNotificationPopularEvents;
      case MSXNotificationType.important:
        return MsximageAsset.assetSvgMsxIconsNotificationImportantAnnouncements;
    }
  }
}
