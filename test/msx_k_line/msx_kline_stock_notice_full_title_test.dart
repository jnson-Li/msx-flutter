import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';

void main() {
  const longTitle =
      '受美国感恩节及圣诞节假期影响，MSX 平台将对 2026 年美股代币现货及美股代币合约交易时间进行临时调整，请提前做好仓位管理';
  const fullContent =
      '尊敬的用户：\n受美国节假日休市影响，平台美股代币现货及合约交易时间调整如下：\n• 11月26日（周四）：全天休市\n• 11月27日（周五）：提前至次日 02:00 收盘';

  group('K 线页休市提醒横幅完整标题多行展示测试', () {
    testWidgets('窄屏下超长休市提醒标题自动换行完整展示，不限制单行且不使用 ellipsis 省略', (tester) async {
      const notice = MSXKlineStockNoticeItem(
        id: 21,
        title: longTitle,
        content: fullContent,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 260,
                child: MSXKlineStockNoticeBanner(
                  message: longTitle,
                  notice: notice,
                  isDarkOverride: false,
                ),
              ),
            ),
          ),
        ),
      );

      final textFinder = find.byKey(
        const ValueKey('msx_kline_stock_notice_text'),
      );
      expect(textFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(textFinder);
      expect(textWidget.data, longTitle);
      expect(textWidget.maxLines, isNull);
      expect(textWidget.overflow, isNot(TextOverflow.ellipsis));
      expect(textWidget.softWrap, isTrue);

      final renderParagraph = tester.renderObject<RenderParagraph>(textFinder);
      expect(renderParagraph.didExceedMaxLines, isFalse);
      expect(renderParagraph.size.height, greaterThan(20));

      // 验证多行标题下左右两个图标与标题顶部对齐（Row.crossAxisAlignment == CrossAxisAlignment.start）
      final bannerRow = tester.widget<Row>(
        find.descendant(
          of: find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
          matching: find.byType(Row),
        ),
      );
      expect(bannerRow.crossAxisAlignment, CrossAxisAlignment.start);
      final bannerTopY = tester
          .getTopLeft(
            find.byKey(const ValueKey('msx_kline_stock_notice_text')),
          )
          .dy;
      final warningTopY = tester
          .getTopLeft(
            find.byKey(const ValueKey('msx_kline_stock_notice_warning_icon')),
          )
          .dy;
      expect(warningTopY, bannerTopY);
      final closeIcon = find.descendant(
        of: find.byKey(const ValueKey('msx_kline_stock_notice_close_button')),
        matching: find.byType(SvgPicture),
      );
      expect(tester.getCenter(closeIcon).dy, bannerTopY + 9);
      expect(
        tester
            .getSize(
              find.byKey(const ValueKey('msx_kline_stock_notice_warning_icon')),
            )
            .height,
        18,
      );

      // 点击完整标题横幅后仍能正常弹出底部详情弹框
      await tester.tap(textFinder);
      await tester.pumpAndSettle();

      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsOneWidget,
      );
      final modalText = tester.widget<Text>(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
      );
      expect(modalText.data, fullContent);
    });
  });
}
