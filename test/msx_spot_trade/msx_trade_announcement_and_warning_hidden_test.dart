import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_main_tips_warning_widget.dart';
import 'package:msx/msx_widgets/msx_trade_announcement_widget.dart';

void main() {
  group('交易页维护提示与滚动公告隐藏测试', () {
    testWidgets('MSXMainTipsWarningWidget 传入非空维护文案时也不再渲染内容', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXMainTipsWarningWidget(
              content: '系统维护中，请稍后再试',
            ),
          ),
        ),
      );

      expect(find.text('系统维护中，请稍后再试'), findsNothing);
      expect(
        tester.getSize(find.byType(MSXMainTipsWarningWidget)),
        Size.zero,
      );
    });

    testWidgets('MSXTradeAnnouncementWidget 传入单条或多条公告时均不再渲染且无轮播定时器',
        (tester) async {
      final announcements = <MSXNotificationPopularActivityModel>[
        MSXNotificationPopularActivityModel(
          title: '公告一：系统升级通知',
          time: 1000,
          appClickUrl: 'https://msx.com/a',
        ),
        MSXNotificationPopularActivityModel(
          title: '公告二：新币上线活动',
          time: 2000,
          appClickUrl: 'https://msx.com/b',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXTradeAnnouncementWidget(
              announcements: announcements,
            ),
          ),
        ),
      );

      expect(find.text('公告一：系统升级通知'), findsNothing);
      expect(find.text('公告二：新币上线活动'), findsNothing);
      expect(
        tester.getSize(find.byType(MSXTradeAnnouncementWidget)),
        Size.zero,
      );
    });
  });
}
