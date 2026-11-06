import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

void main() {
  const sampleTitle = 'MSX 关于 2026 年冬令时美股代币及合约交易时间调整的通知';
  const sampleContent =
      '尊敬的用户：\n根据相关交易所假期休市安排及平台规则，平台将于近期进入休市期。\n一、休市与交易时间安排\n1、休市时间：自 2026 年 11 月 1 日起暂停交易。';

  group('MSXKlineStockNoticeBanner 点击与 Modal 弹出层交互测试', () {
    testWidgets('横幅完整展示标题（不使用 ellipsis 省略），点击横幅弹出底部弹框显示完整内容',
        (tester) async {
      const notice = MSXKlineStockNoticeItem(
        id: 3,
        title: sampleTitle,
        content: sampleContent,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXKlineStockNoticeBanner(
              message: notice.displayTitle,
              notice: notice,
              isDarkOverride: true,
            ),
          ),
        ),
      );

      // 验证横幅完整展示标题且不限制 maxLines、不使用 TextOverflow.ellipsis
      final bannerText = tester.widget<Text>(
        find.byKey(const ValueKey('msx_kline_stock_notice_text')),
      );
      expect(bannerText.data, sampleTitle);
      expect(bannerText.maxLines, isNull);
      expect(bannerText.overflow, isNot(TextOverflow.ellipsis));
      expect(bannerText.softWrap, isTrue);
      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsNothing,
      );

      // 点击横幅主体，弹出底部 Modal
      await tester.tap(
        find.byKey(const ValueKey('msx_kline_stock_notice_text')),
      );
      await tester.pumpAndSettle();

      // 验证底部弹窗标题、正文内容、右侧关闭按钮与底部确定按钮
      expect(find.text('休市提醒'), findsOneWidget);
      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsOneWidget,
      );
      final modalContentText = tester.widget<Text>(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
      );
      expect(modalContentText.data, sampleContent);
      expect(find.byKey(MSXModal.closeButtonKey), findsOneWidget);
      expect(find.byKey(MSXModal.confirmButtonKey), findsOneWidget);
      expect(find.text('确定'), findsOneWidget);

      // 点击底部「确定」按钮关闭弹框
      await tester.tap(find.byKey(MSXModal.confirmButtonKey));
      await tester.pumpAndSettle();

      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsNothing,
      );
    });

    testWidgets('点击底部弹框右上角关闭按钮可正常关闭弹框', (tester) async {
      const notice = MSXKlineStockNoticeItem(
        id: 9,
        title: sampleTitle,
        content: sampleContent,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXKlineStockNoticeBanner(
              message: notice.displayTitle,
              notice: notice,
              isDarkOverride: false,
            ),
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('msx_kline_stock_notice_text')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsOneWidget,
      );

      await tester.tap(find.byKey(MSXModal.closeButtonKey));
      await tester.pumpAndSettle();

      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsNothing,
      );
    });

    testWidgets('点击横幅右侧关闭按钮仅隐藏横幅，不会误触弹出底部弹框', (tester) async {
      bool closed = false;
      const notice = MSXKlineStockNoticeItem(
        id: 10,
        title: sampleTitle,
        content: sampleContent,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Column(
                  children: [
                    if (!closed)
                      MSXKlineStockNoticeBanner(
                        message: notice.displayTitle,
                        notice: notice,
                        onClose: () {
                          setState(() {
                            closed = true;
                          });
                        },
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('msx_kline_stock_notice_close_button')),
      );
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
        findsNothing,
      );
      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsNothing,
      );
    });

    testWidgets('后台返回富文本 HTML 内容时，弹窗自动清洗标签并保留段落换行展示', (tester) async {
      const htmlNotice = MSXKlineStockNoticeItem(
        id: 11,
        title: '本地验证休市标题',
        content:
            '<!DOCTYPE html>\n<html>\n<head><style>body{color:red;}</style></head>\n<body>\n<p>尊敬的用户：</p>\n<p>1、休市时间安排如下&nbsp;&amp;&nbsp;请提前做好准备。</p>\n</body>\n</html>',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXKlineStockNoticeBanner(
              message: htmlNotice.displayTitle,
              notice: htmlNotice,
            ),
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('msx_kline_stock_notice_text')),
      );
      await tester.pumpAndSettle();

      final modalContentText = tester.widget<Text>(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
      );
      expect(
        modalContentText.data,
        '尊敬的用户：\n1、休市时间安排如下 & 请提前做好准备。',
      );
    });
  });
}
