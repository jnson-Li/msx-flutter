import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_views/msx_futures_subsidy_view.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_trade_page_banner_utils.dart';
import 'package:msx/msx_widgets/msx_trade_banner_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  group('底部交易页（现货 + 合约）轮播图展示与未登录态兼容测试', () {
    test('MSXTradePageBannerUtils 在现货(1)与合约(2)场景均拉取对应轮播图且不会被历史已读缓存永久屏蔽',
        () async {
      final requestedCoordinates = <int>[];
      final utils = MSXTradePageBannerUtils(
        bannerFetcher: ({required int actType, required int coordinate}) async {
          expect(actType, 2);
          requestedCoordinates.add(coordinate);
          return <MSXHomeBannerModel>[
            MSXHomeBannerModel.fromJson(<String, dynamic>{
              'id': 101,
              'subTitle': '现货合约活动标题-$coordinate',
              'content': '未登录也可查看的轮播图内容',
              'isNeedLogin': 0,
              'link': '/activity',
            }),
          ];
        },
      );

      final spotBanners = await utils.getBannerList(1);
      final futuresBanners = await utils.getBannerList(2);

      expect(requestedCoordinates, <int>[4, 3]);
      expect(spotBanners, isNotNull);
      expect(spotBanners!.length, 1);
      expect(spotBanners.first.bannerId, '101');
      expect(spotBanners.first.subTitle, '现货合约活动标题-4');

      expect(futuresBanners, isNotNull);
      expect(futuresBanners!.length, 1);
      expect(futuresBanners.first.bannerId, '101');
      expect(futuresBanners.first.subTitle, '现货合约活动标题-3');

      await utils.closeAllBanner(2, futuresBanners);
      final reloadedFuturesBanners = await utils.getBannerList(2);
      expect(reloadedFuturesBanners, isNotEmpty);
    });

    testWidgets('MSXFuturesSubisidyView 在未登录/无补贴横幅及有算力补贴时均正常渲染合约页轮播图组件',
        (tester) async {
      var closedAll = false;
      final banners = <MSXHomeBannerModel>[
        MSXHomeBannerModel.fromJson(<String, dynamic>{
          'bannerId': 'futures-banner-1',
          'subTitle': '合约交易轮播活动',
          'content': '参与立享手续费返还',
          'dayBannerWid': '',
          'nightBannerWide': '',
          'isNeedLogin': 0,
        }),
      ];

      await tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            theme: MSXJCThemeData.light,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              Lt.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(
              body: MSXFuturesSubisidyView(
                isShowFutureSubsidy: true,
                bannerList: banners,
                trailingClose: () {
                  closedAll = true;
                },
                onBannerClick: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(MSXTradeBannerWidget), findsOneWidget);
      expect(find.text('合约交易轮播活动'), findsOneWidget);
      expect(find.text('参与立享手续费返还'), findsOneWidget);

      await tester.tap(
        find
            .descendant(
              of: find.byType(MSXTradeBannerWidget),
              matching: find.byType(GestureDetector),
            )
            .last,
      );
      await tester.pump();
      expect(closedAll, isTrue);
    });
  });
}
