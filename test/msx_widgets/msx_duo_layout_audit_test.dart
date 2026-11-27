import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_pages/msx_main_trade_page.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_un_login_top_view.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_body_layout.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_subtitle.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_page_layout.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    final font = FontLoader('Switzer')
      ..addFont(rootBundle.load('fonts/Switzer-Regular.otf'));
    await font.load();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
  });

  // 普通手机不应额外收窄；Duo 的父子 SafeArea 只能扣减一次左右边距，
  // 顶部和底部保留给页面原有逻辑处理，不引入高度变化。
  for (final page in ['home', 'trade', 'kline']) {
    testWidgets('$page 普通iPhone宽度与嵌套安全区边界', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final width in [320.0, 375.0, 390.0, 430.0, 466.0]) {
        await tester.binding.setSurfaceSize(Size(width, 900));
        for (final padding in [
          const EdgeInsets.only(top: 24, bottom: 34),
          if (width == 466) ...[
            const EdgeInsets.only(top: 24, right: 84, bottom: 34),
            const EdgeInsets.only(top: 24, left: 64, right: 20, bottom: 34),
          ],
        ]) {
          MediaQueryData? nestedData;
          final content = SafeArea(
            top: false,
            bottom: false,
            child: Builder(builder: (context) {
              nestedData = MediaQuery.of(context);
              return const SizedBox.expand(key: ValueKey('content'));
            }),
          );
          final layout = page == 'home'
              ? MSXHomeBodyLayout(child: content)
              : page == 'trade'
                  ? MSXMainTradeLayout(child: content)
                  : MSXKlinePageLayout(child: content);
          await tester.pumpWidget(MaterialApp(
              home: MediaQuery(
            data: MediaQueryData(
                size: Size(width, 900), padding: padding, viewPadding: padding),
            child: Scaffold(body: layout),
          )));
          final rect = tester.getRect(find.byKey(const ValueKey('content')));
          expect(rect.left, padding.left);
          expect(rect.right, width - padding.right);
          expect(rect.height, 900);
          expect(nestedData!.padding.left, 0);
          expect(nestedData!.padding.right, 0);
          expect(nestedData!.padding.top, 24);
          expect(nestedData!.padding.bottom, 34);
          expect(tester.takeException(), isNull);
        }
      }
    });
  }

  testWidgets('K线长标题在安全区内不重叠收藏分享，普通iPhone保留原宽度', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var backTaps = 0;
    for (final width in [320.0, 390.0, 466.0, 951.0]) {
      final expanded = width == 951;
      final size = Size(width, expanded ? 669 : 844);
      tester.view.physicalSize = size;
      for (final padding in [
        if (width < 466) EdgeInsets.zero,
        if (width >= 466) const EdgeInsets.only(right: 84),
        if (width >= 466) const EdgeInsets.only(left: 64),
      ]) {
        double? computedWidth;
        await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
          data: MediaQueryData(
              size: size, padding: padding, viewPadding: padding),
          child: Builder(builder: (context) {
            computedWidth = msxKlineTitleWidth(context);
            return Scaffold(
                body: MSXKlinePageLayout(
              child: Column(children: [
                MSXJCAppBar(
                  spaceBar: false,
                  isDark: false,
                  titleLeft: true,
                  titleWidth: computedWidth,
                  onWillPop: () {
                    backTaps++;
                    return false;
                  },
                  titleWidget: const Column(
                    key: ValueKey('pair-title'),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('VERYLONGTOKENNAME/USDT',
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      MSXRwaKlineSubtitleRow(
                        sessionLoading: false,
                        session: SizedBox(key: ValueKey('session'), width: 24),
                        nameLoading: false,
                        name: 'Apple',
                      ),
                    ],
                  ),
                  actions: const [
                    SizedBox(key: ValueKey('favorite'), width: 48, height: 32),
                    SizedBox(width: 24, height: 32),
                  ],
                )
              ]),
            ));
          }),
        )));
        final title = tester.getRect(find.byKey(const ValueKey('pair-title')));
        final action = tester.getRect(find.byKey(const ValueKey('favorite')));
        final back =
            tester.getRect(find.byKey(const ValueKey('msx-app-bar-back')));
        final firstLine = tester.getRect(find.text('VERYLONGTOKENNAME/USDT'));
        final secondLine =
            tester.getRect(find.byKey(const ValueKey('session')));
        expect(firstLine.left, padding.left + (expanded ? 88 : 52));
        expect(secondLine.left, firstLine.left);
        expect(back.size, const Size(44, 44));
        expect(title.left, greaterThanOrEqualTo(back.right + 8));
        expect(title.right, lessThanOrEqualTo(action.left - 8));
        expect(computedWidth, width - padding.horizontal - 140);
        final beforeTap = backTaps;
        await tester.tapAt(back.bottomRight - const Offset(2, 2));
        await tester.pump();
        expect(backTaps, beforeTap + 1);
        expect(tester.takeException(), isNull);
      }
    }
  });

  // 检查未登录促销区主图、文案与单登录入口在常见机宽下不溢出。
  testWidgets('普通iPhone促销区保持居中，窄屏长文案与登录入口不溢出', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [320.0, 375.0, 390.0, 430.0, 466.0]) {
      await tester.binding.setSurfaceSize(Size(width, 900));
      await tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            theme: ThemeData(fontFamily: 'Switzer'),
            locale: const Locale('en'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: const Scaffold(
              body: MSXHomeBodyLayout(child: MSXHomeUnLoginTopView()),
            ),
          ),
        ),
      );
      await tester.pump();
      final body = tester.getRect(find.byType(MSXHomeUnLoginTopView));
      expect(body.width, width);
      final gift = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName.endsWith(
                  'msx_home_hero_figma_v2.png',
                ),
      );
      final giftRect = tester.getRect(gift);
      expect(giftRect.center.dx, body.center.dx);
      expect(giftRect.top, body.top);
      expect(giftRect.width, width);
      for (final element in find
          .descendant(
            of: find.byType(MSXHomeUnLoginTopView),
            matching: find.byType(RichText),
          )
          .evaluate()) {
        final rect = tester.getRect(find.byWidget(element.widget));
        expect(rect.left, greaterThanOrEqualTo(body.left));
        expect(rect.right, lessThanOrEqualTo(body.right));
        expect(rect.bottom, lessThanOrEqualTo(body.bottom));
      }
      final buttons = find.descendant(
        of: find.byType(MSXHomeUnLoginTopView),
        matching: find.byType(InkWell),
      );
      expect(buttons, findsOneWidget);
      final login = tester.getRect(buttons.first);
      expect(login.left, greaterThanOrEqualTo(body.left));
      expect(login.right, lessThanOrEqualTo(body.right));
      expect(login.top, greaterThan(giftRect.bottom));
      expect(login.bottom, lessThanOrEqualTo(body.bottom));
      expect(login.height, 48);
      expect(tester.takeException(), isNull);
    }
  });
}
