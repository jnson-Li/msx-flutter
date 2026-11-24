import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_main_tips_warning_widget.dart';
import 'package:msx/msx_widgets/msx_trade_announcement_widget.dart';

void main() {
  group('交易页维护提示与滚动公告正常展示测试', () {
    testWidgets('MSXMainTipsWarningWidget 无内容时不展示，有接口内容时正常展示文案',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXMainTipsWarningWidget(content: null),
          ),
        ),
      );
      final offstageFinder = find.descendant(
        of: find.byType(MSXMainTipsWarningWidget),
        matching: find.byType(Offstage),
      );
      expect(
        tester.widget<Offstage>(offstageFinder).offstage,
        isTrue,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXMainTipsWarningWidget(
              content: '系统维护中，请稍后再试',
            ),
          ),
        ),
      );

      expect(
        tester.widget<Offstage>(offstageFinder).offstage,
        isFalse,
      );
      expect(find.text('系统维护中，请稍后再试'), findsOneWidget);
    });

    testWidgets('MSXTradeAnnouncementWidget 空列表时不展示，有公告数据时正常展示并响应关闭',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXTradeAnnouncementWidget(announcements: []),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(MSXTradeAnnouncementWidget)),
        Size.zero,
      );

      bool closed = false;
      final announcements = <MSXNotificationPopularActivityModel>[
        MSXNotificationPopularActivityModel(
          title: '公告一：系统升级通知',
          time: 1000,
          appClickUrl: 'https://msx.com/a',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXTradeAnnouncementWidget(
              announcements: announcements,
              onClose: () => closed = true,
            ),
          ),
        ),
      );

      expect(find.text('公告一：系统升级通知'), findsOneWidget);
      final infoSvg = tester.widget<SvgPicture>(
        find.byKey(const ValueKey('msx_trade_announcement_info_icon')),
      );
      expect(
        (infoSvg.bytesLoader as SvgAssetLoader).assetName,
        ImagesIconAsset.assetSvgCircleFilledInfo,
      );
      final closeSvg = tester.widget<SvgPicture>(
        find.descendant(
          of: find.byKey(const ValueKey('msx_trade_announcement_close_button')),
          matching: find.byType(SvgPicture),
        ),
      );
      expect(
        (closeSvg.bytesLoader as SvgAssetLoader).assetName,
        ImagesIconAsset.assetSvgClose,
      );
      await tester.tap(find.byType(InkWell));
      expect(closed, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('MSXTradeAnnouncementWidget 多条公告按 time 降序展示并每 6 秒自动轮播',
        (tester) async {
      final announcements = <MSXNotificationPopularActivityModel>[
        MSXNotificationPopularActivityModel(
          title: '较早公告',
          time: 1000,
        ),
        MSXNotificationPopularActivityModel(
          title: '最新公告',
          time: 2000,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXTradeAnnouncementWidget(announcements: announcements),
          ),
        ),
      );

      final pageView = tester.widget<PageView>(find.byType(PageView));
      final initialPage = pageView.controller!.page!;
      final widgetRect =
          tester.getRect(find.byType(MSXTradeAnnouncementWidget));
      final newestRect = tester.getRect(find.text('最新公告').first);
      expect(widgetRect.overlaps(newestRect), isTrue);

      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(milliseconds: 900));

      expect(pageView.controller!.page!, greaterThan(initialPage));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('MSXTradeAnnouncementWidget 从多条更新为单条时取消自动轮播定时器',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXTradeAnnouncementWidget(
              announcements: [
                MSXNotificationPopularActivityModel(title: '公告 A', time: 1000),
                MSXNotificationPopularActivityModel(title: '公告 B', time: 2000),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(PageView), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXTradeAnnouncementWidget(
              announcements: [
                MSXNotificationPopularActivityModel(title: '唯一公告', time: 3000),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(PageView), findsNothing);
      expect(find.text('唯一公告'), findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('MSXTradeAnnouncementWidget 点击公告回调返回排序后的当前条目', (tester) async {
      MSXNotificationPopularActivityModel? clicked;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXTradeAnnouncementWidget(
              announcements: [
                MSXNotificationPopularActivityModel(
                  title: '旧公告',
                  time: 100,
                )..id = '1',
                MSXNotificationPopularActivityModel(
                  title: '新公告',
                  time: 200,
                )..id = '2',
              ],
              onAnnouncementClickCallback: (item) => clicked = item,
            ),
          ),
        ),
      );

      await tester.tap(find.text('新公告').first);
      expect(clicked?.title, '新公告');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
    });
  });
}
