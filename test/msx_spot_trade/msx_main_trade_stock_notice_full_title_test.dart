import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_main_trade_page.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  group('底部交易 Tab 休市提醒完整标题多行展示测试', () {
    testWidgets('底部交易 Tab 顶部超长休市提醒标题自动换行完整展示，不使用 ... 省略', (tester) async {
      const longNoticeTitle = 'MSX 关于 2026 年冬令时及节假日期间美股代币现货与美股代币合约交易时间调整的公告通知';
      const noticeContent =
          '美国将于 2026 年 11 月 1 日（周日）结束夏令时。\n•常规交易（美股代币现货及合约）：22:30 - 次日 05:00';

      final fakeRepo = MSXKlineStockNoticeRepository(
        fetcher: () async => <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 30,
            'status': 1,
            'title': longNoticeTitle,
            'content': noticeContent,
          },
        ],
      );
      final symbolController = MSXSymbolChangeController();
      addTearDown(symbolController.dispose);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(320, 640)),
          child: MaterialApp(
            navigatorObservers: <NavigatorObserver>[defaultLifecycleObserver],
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              Lt.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(
              body: SizedBox(
                width: 300,
                child: MSXMainSpotTradePage(
                  openSpotDrawer: (Pair<MSXBizType, int> _) {},
                  symbolChangeController: symbolController,
                  stockNoticeRepository: fakeRepo,
                  tabPagesOverride: (context) => const <Widget>[
                    SizedBox(key: ValueKey('fake_spot_tab')),
                    SizedBox(key: ValueKey('fake_rwa_spot_tab')),
                    SizedBox(key: ValueKey('fake_rwa_futures_tab')),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFinder = find.byKey(
        const ValueKey('msx_kline_stock_notice_text'),
      );
      expect(textFinder, findsOneWidget);

      final bannerText = tester.widget<Text>(textFinder);
      expect(bannerText.data, longNoticeTitle);
      expect(bannerText.maxLines, isNull);
      expect(bannerText.overflow, isNot(TextOverflow.ellipsis));
      expect(bannerText.softWrap, isTrue);

      final renderParagraph = tester.renderObject<RenderParagraph>(textFinder);
      expect(renderParagraph.didExceedMaxLines, isFalse);

      // 验证左右两个图标顶部对齐
      final bannerRow = tester.widget<Row>(
        find.descendant(
          of: find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
          matching: find.byType(Row),
        ),
      );
      expect(bannerRow.crossAxisAlignment, CrossAxisAlignment.start);

      // 点击完整标题横幅弹出底部弹框
      await tester.tap(textFinder);
      await tester.pumpAndSettle();

      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsOneWidget,
      );
    });
  });
}
