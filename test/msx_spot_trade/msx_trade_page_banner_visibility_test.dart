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
    test('MSXTradePageBannerUtils 在现货(1)与合约(2)场景均拉取对应轮播图且支持空结果兜底',
        () async {
      final requestedActTypes = <int>[];
      final requestedCoordinates = <int>[];
      final utils = MSXTradePageBannerUtils(
        bannerFetcher: ({required int actType, required int coordinate}) async {
          requestedActTypes.add(actType);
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

      expect(requestedActTypes, const <int>[2, 2]);
      expect(requestedCoordinates, const <int>[4, 3]);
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

      // fetcher 返回 null 时安全兜底为空列表
      final emptyUtils = MSXTradePageBannerUtils(
        bannerFetcher: ({required int actType, required int coordinate}) async =>
            null,
      );
      expect(await emptyUtils.getBannerList(1), isEmpty);
    });

    testWidgets('MSXFuturesSubisidyView 在无补贴横幅与有算力补贴时均正常渲染合约页轮播图组件',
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

      Widget buildTestApp({required bool isShowFutureSubsidy}) {
        return MSXAppTheme(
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
                isShowFutureSubsidy: isShowFutureSubsidy,
                bannerList: banners,
                trailingClose: () {
                  closedAll = true;
                },
                onBannerClick: (_) {},
              ),
            ),
          ),
        );
      }

      // 1. 无补贴横幅（isShowFutureSubsidy=false）：不渲染补贴视图，但轮播图正常展示
      await tester.pumpWidget(buildTestApp(isShowFutureSubsidy: false));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('msx_futures_subsidy_banner')),
        findsNothing,
      );
      expect(find.byType(MSXTradeBannerWidget), findsOneWidget);

      // 2. 开启补贴横幅（isShowFutureSubsidy=true）：补贴视图与轮播图同时渲染
      await tester.pumpWidget(buildTestApp(isShowFutureSubsidy: true));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('msx_futures_subsidy_banner')),
        findsOneWidget,
      );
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
