import 'package:flutter/material.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';

typedef AnnouncementClickCallback = void Function(
    MSXNotificationPopularActivityModel activity);

/// 公告Widget（已按产品要求隐藏，不再展示）
class MSXTradeAnnouncementWidget extends StatefulWidget {
  final List<MSXNotificationPopularActivityModel> announcements;
  final VoidCallback? onClose;
  final AnnouncementClickCallback? onAnnouncementClickCallback;

  const MSXTradeAnnouncementWidget({
    super.key,
    required this.announcements,
    this.onClose,
    this.onAnnouncementClickCallback,
  });

  @override
  State<MSXTradeAnnouncementWidget> createState() =>
      MSXTradeAnnouncementWidgetState();
}

class MSXTradeAnnouncementWidgetState
    extends State<MSXTradeAnnouncementWidget> {
  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
