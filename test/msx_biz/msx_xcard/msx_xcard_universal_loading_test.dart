import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_activation_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_auth_transactions_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_cashback_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_activation_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_auth_transactions_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_cashback_records_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_indicator.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_records_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_main_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'support/msx_global_transfer_test_support.dart';

/// 可挂起控制响应时序的 XCard 模拟仓库，用于断言页面与列表初始加载态通用 Logo 动画
class _ControllableXCardRepository extends MSXXCardRepository {
  _ControllableXCardRepository()
      : super(
          getHandler: ({required path, queryParameters}) async => null,
          postHandler: ({required path, data}) async => null,
        );

  final Completer<dynamic> cardListCompleter = Completer<dynamic>();
  final Completer<dynamic> cardTypeCompleter = Completer<dynamic>();
  final Completer<dynamic> transactionListCompleter = Completer<dynamic>();
  final Completer<dynamic> authTransactionCompleter = Completer<dynamic>();
  final Completer<dynamic> cashbackCompleter = Completer<dynamic>();

  @override
  Future<dynamic> getCardListV2(Map<String, dynamic> data) =>
      cardListCompleter.future;

  @override
  Future<dynamic> getCardType(Map<String, dynamic> data) =>
      cardTypeCompleter.future;

  @override
  Future<dynamic> cardOperationTransaction(Map<String, dynamic> data) =>
      transactionListCompleter.future;

  @override
  Future<dynamic> xcardCardAuthTransaction(Map<String, dynamic> data) =>
      authTransactionCompleter.future;

  @override
  Future<dynamic> getCardCashback(Map<String, dynamic> data) =>
      cashbackCompleter.future;
}

class _CountingAuthXCardRepository extends MSXXCardRepository {
  _CountingAuthXCardRepository({required this.onAuthFetch})
      : super(
          getHandler: ({required path, queryParameters}) async => null,
          postHandler: ({required path, data}) async => null,
        );

  final VoidCallback onAuthFetch;

  @override
  Future<dynamic> xcardCardAuthTransaction(Map<String, dynamic> data) async {
    onAuthFetch();
    return <String, dynamic>{'list': <dynamic>[], 'count': 0};
  }

  @override
  Future<dynamic> cardOperationTransaction(Map<String, dynamic> data) async {
    return <String, dynamic>{'list': <dynamic>[], 'count': 0};
  }

  @override
  Future<dynamic> getCardCashback(Map<String, dynamic> data) async {
    return <String, dynamic>{'list': <dynamic>[], 'count': 0};
  }
}

Widget _buildHostApp(Widget home) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: home,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  group('XCard 激活页去除二次 Loading 与底部列表通用 Loading 测试', () {
    testWidgets(
        'MSXXCardActivationWidget 加载卡片类型期间不展示二次 MSXLogoLoadingIndicator，直接渲染默认卡片结构',
        (tester) async {
      final repo = _ControllableXCardRepository();
      final ctrl = Get.put(
        MSXXCardActivationController(
          repository: repo,
          authInfoFetcher: () async => null,
        ),
      );

      await tester.pumpWidget(
        _buildHostApp(
          Scaffold(
            body: MSXXCardActivationWidget(controller: ctrl),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      repo.cardTypeCompleter.complete(<String, dynamic>{
        'card_base_info': <dynamic>[],
        'card_ext_info': <dynamic>[],
      });
      await tester.pumpAndSettle();

      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    });

    testWidgets('XCard 交易记录、授权交易与返现记录列表加载时展示 MSXLogoLoadingIndicator，不展示原生小菊花',
        (tester) async {
      const cardNo = 'CARD_LIST_001';
      final repo = _ControllableXCardRepository();
      Get.put(
        MSXXCardTransactionRecordsController(repository: repo),
        tag: cardNo,
      );
      Get.put(
        MSXXCardAuthTransactionsController(repository: repo),
        tag: cardNo,
      );
      Get.put(
        MSXXCardCashbackRecordsController(repository: repo),
        tag: cardNo,
      );

      await tester.pumpWidget(
        _buildHostApp(
          const Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: MSXXCardTransactionRecordsWidget(cardNo: cardNo),
                ),
                Expanded(
                  child: MSXXCardAuthTransactionsWidget(cardNo: cardNo),
                ),
                Expanded(
                  child: MSXXCardCashbackRecordsWidget(cardNo: cardNo),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(MSXLogoLoadingIndicator), findsNWidgets(3));
      expect(find.byType(CircularProgressIndicator), findsNothing);

      repo.transactionListCompleter.complete(<String, dynamic>{'list': []});
      repo.authTransactionCompleter.complete(<String, dynamic>{'list': []});
      repo.cashbackCompleter.complete(<String, dynamic>{'list': []});
      await tester.pumpAndSettle();

      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    });

    testWidgets('XCard 底部 TabBarView 来回切换 Tab 时保活不销毁，不再重复触发 initLoad 与 Loading',
        (tester) async {
      const cardNo = 'CARD_KEEP_ALIVE_001';
      int authLoadCount = 0;
      final countingRepo = _CountingAuthXCardRepository(
        onAuthFetch: () => authLoadCount++,
      );
      Get.put(
        MSXXCardAuthTransactionsController(repository: countingRepo),
        tag: cardNo,
      );
      Get.put(
        MSXXCardTransactionRecordsController(repository: countingRepo),
        tag: cardNo,
      );
      Get.put(
        MSXXCardCashbackRecordsController(repository: countingRepo),
        tag: cardNo,
      );

      late TabController tabController;
      await tester.pumpWidget(
        _buildHostApp(
          DefaultTabController(
            length: 3,
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  tabController = DefaultTabController.of(context);
                  return const TabBarView(
                    children: [
                      MSXXCardAuthTransactionsWidget(cardNo: cardNo),
                      MSXXCardTransactionRecordsWidget(cardNo: cardNo),
                      MSXXCardCashbackRecordsWidget(cardNo: cardNo),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(authLoadCount, 1);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);

      // 切换至充提记录 Tab 再切回授权交易 Tab
      tabController.animateTo(1);
      await tester.pumpAndSettle();
      tabController.animateTo(0);
      await tester.pump();

      expect(authLoadCount, 1);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    });
  });

  group('MSXXcardMainPage - 骨架屏浅色/深色双主题适配测试', () {
    testWidgets('MSXAppTheme 浅色与深色模式动态切换时，骨架屏底色、高光扫光色及页面背景实时响应',
        (tester) async {
      final repo = _ControllableXCardRepository();
      final ctrl = MSXXcardController(
        repository: repo,
        isLoggedIn: () => true,
      );
      final themeNotifier = ValueNotifier<MSXAppThemeData>(
        MSXAppThemeData.light(),
      );
      addTearDown(themeNotifier.dispose);

      await tester.pumpWidget(
        ValueListenableBuilder<MSXAppThemeData>(
          valueListenable: themeNotifier,
          builder: (context, appTheme, _) {
            final isDark = appTheme.colors.bgFirst.computeLuminance() < 0.5;
            return MSXAppTheme(
              theme: appTheme,
              child: MaterialApp(
                locale: const Locale('zh', 'CN'),
                themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
                theme: ThemeData.light(),
                darkTheme: ThemeData.dark(),
                localizationsDelegates: Lt.localizationsDelegates,
                supportedLocales: Lt.supportedLocales,
                home: MSXXcardMainPage(controller: ctrl),
              ),
            );
          },
        ),
      );
      await tester.pump();

      Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, MSXColors.light().bgFirst);

      Skeletonizer skeletonizer = tester.widget<Skeletonizer>(
        find.byKey(MSXXcardMainPage.skeletonKey),
      );
      expect(skeletonizer.enabled, isTrue);
      ShimmerEffect shimmer = skeletonizer.effect as ShimmerEffect;
      expect(
        shimmer.colors,
        containsAll(<Color>[
          MSXXcardMainPage.lightSkeletonBaseColor,
          MSXXcardMainPage.lightSkeletonHighlightColor,
        ]),
      );

      Container cardBlock = tester.widget<Container>(
        find.byKey(MSXXcardMainPage.skeletonCardKey),
      );
      expect(
        (cardBlock.decoration as BoxDecoration).color,
        MSXXcardMainPage.lightSkeletonBaseColor,
      );
      expect(find.byKey(const Key('xcard_skeleton_action_0')), findsOneWidget);
      expect(find.byKey(const Key('xcard_skeleton_action_3')), findsOneWidget);

      themeNotifier.value = MSXAppThemeData.dark();
      await tester.pump();

      scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, MSXColors.dark().bgFirst);

      skeletonizer = tester.widget<Skeletonizer>(
        find.byKey(MSXXcardMainPage.skeletonKey),
      );
      expect(skeletonizer.enabled, isTrue);
      shimmer = skeletonizer.effect as ShimmerEffect;
      expect(
        shimmer.colors,
        containsAll(<Color>[
          MSXXcardMainPage.darkSkeletonBaseColor,
          MSXXcardMainPage.darkSkeletonHighlightColor,
        ]),
      );

      cardBlock = tester.widget<Container>(
        find.byKey(MSXXcardMainPage.skeletonCardKey),
      );
      expect(
        (cardBlock.decoration as BoxDecoration).color,
        MSXXcardMainPage.darkSkeletonBaseColor,
      );

      final divider = tester.widget<Container>(
        find.byKey(MSXXcardMainPage.skeletonDividerKey),
      );
      expect(divider.color, MSXXcardMainPage.darkSkeletonHighlightColor);
    });

    testWidgets(
        '未包裹 MSXAppTheme 时单独通过 ThemeData.dark() 仍正确识别深色骨架屏，且未登录静止态不持续扫光',
        (tester) async {
      final repo = _ControllableXCardRepository();
      final ctrl = MSXXcardController(
        repository: repo,
        isLoggedIn: () => false,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          theme: ThemeData.dark(),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXcardMainPage(
            showBackIcon: false,
            controller: ctrl,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, MSXColors.dark().bgFirst);

      final skeletonizer = tester.widget<Skeletonizer>(
        find.byKey(MSXXcardMainPage.skeletonKey),
      );
      expect(skeletonizer.enabled, isFalse);
      final cardBlock = tester.widget<Container>(
        find.byKey(MSXXcardMainPage.skeletonCardKey),
      );
      expect(
        (cardBlock.decoration as BoxDecoration).color,
        MSXXcardMainPage.darkSkeletonBaseColor,
      );
    });
  });

  group('MSXXCardTabsWidget - 底部 Tab 横贯全屏下划线双主题适配测试', () {
    testWidgets(
        'MSXAppTheme 浅色与深色模式动态切换时，Tab 底部横贯下划线在 #EBEDF1 与 #2B2E33 间实时切换（不依赖 Get.isDarkMode）',
        (tester) async {
      late void Function(bool isDark) switchTheme;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            bool isDark = false;
            return StatefulBuilder(
              builder: (context, innerSetState) {
                switchTheme = (bool nextDark) {
                  innerSetState(() {
                    isDark = nextDark;
                  });
                };
                final appTheme =
                    isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light();
                return MSXAppTheme(
                  theme: appTheme,
                  child: MaterialApp(
                    locale: const Locale('zh', 'CN'),
                    theme: isDark ? MSXJCThemeData.dark : MSXJCThemeData.light,
                    localizationsDelegates: Lt.localizationsDelegates,
                    supportedLocales: Lt.supportedLocales,
                    home: const DefaultTabController(
                      length: 3,
                      child: Scaffold(
                        body: MSXXCardTabsWidget(),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      void expectTabsTheme({
        required Color expectedBorderColor,
        required MSXColors expectedColors,
      }) {
        final container = tester.widget<Container>(
          find.byKey(MSXXCardTabsWidget.tabsContainerKey),
        );
        expect(container.constraints?.maxWidth, double.infinity);
        final border = (container.decoration as BoxDecoration).border as Border;
        expect(border.bottom.color, expectedBorderColor);
        expect(border.bottom.width, 1.0);

        final tabBar = tester.widget<TabBar>(find.byType(TabBar));
        expect(tabBar.labelColor, expectedColors.textFirst);
        expect(tabBar.unselectedLabelColor, expectedColors.textSecond);
        expect(
          (tabBar.indicator as FixedUnderlineTabIndicator).color,
          expectedColors.textFirst,
        );
      }

      expect(Get.isDarkMode, isFalse);
      expectTabsTheme(
        expectedBorderColor: const Color(0xFFEBEDF1),
        expectedColors: MSXColors.light(),
      );

      switchTheme(true);
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectTabsTheme(
        expectedBorderColor: const Color(0xFF2B2E33),
        expectedColors: MSXColors.dark(),
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          theme: ThemeData.dark(),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: const DefaultTabController(
            length: 3,
            child: Scaffold(
              body: MSXXCardTabsWidget(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expectTabsTheme(
        expectedBorderColor: const Color(0xFF2B2E33),
        expectedColors: MSXColors.dark(),
      );
    });

    testWidgets(
        'XCard 与全球速汇底部列表暂无数据统一使用 56x56 居中尺寸（高 220）及 MSXEmptyColorMapper 双主题图标配色',
        (tester) async {
      const cardNo = 'CARD_EMPTY_001';
      final xcardRepo = _ControllableXCardRepository();
      xcardRepo.transactionListCompleter
          .complete(<String, dynamic>{'list': []});
      xcardRepo.authTransactionCompleter
          .complete(<String, dynamic>{'list': []});
      xcardRepo.cashbackCompleter.complete(<String, dynamic>{'list': []});

      Get.put(
        MSXXCardTransactionRecordsController(repository: xcardRepo),
        tag: cardNo,
      );
      Get.put(
        MSXXCardAuthTransactionsController(repository: xcardRepo),
        tag: cardNo,
      );
      Get.put(
        MSXXCardCashbackRecordsController(repository: xcardRepo),
        tag: cardNo,
      );

      final gtCtrl = Get.put(
        MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
      );
      gtCtrl.historyList.clear();
      gtCtrl.allPayerList.clear();
      gtCtrl.allPayeeList.clear();
      gtCtrl.isHistoryLoading.value = false;
      gtCtrl.isPayerTabLoading.value = false;
      gtCtrl.isPayeeTabLoading.value = false;

      late void Function(bool isDark) switchTheme;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, outerSetState) {
            bool isDark = false;
            return StatefulBuilder(
              builder: (context, setState) {
                switchTheme = (bool nextDark) {
                  setState(() {
                    isDark = nextDark;
                  });
                };
                final appTheme =
                    isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light();
                return MSXAppTheme(
                  theme: appTheme,
                  child: MaterialApp(
                    locale: const Locale('zh', 'CN'),
                    theme: isDark ? MSXJCThemeData.dark : MSXJCThemeData.light,
                    localizationsDelegates: Lt.localizationsDelegates,
                    supportedLocales: Lt.supportedLocales,
                    home: const DefaultTabController(
                      length: 3,
                      child: Scaffold(
                        body: Column(
                          children: [
                            Expanded(
                              child: MSXXCardTransactionRecordsWidget(
                                cardNo: cardNo,
                              ),
                            ),
                            Expanded(
                              child: MSXGlobalTabsViewWidget(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      void expectEmptyPlaceholders(MSXColors expectedColors) {
        final placeholders = find.byType(MSXXCardEmptyListPlaceholder);
        expect(placeholders, findsAtLeastNWidgets(2));

        final svgs = tester
            .widgetList<SvgPicture>(
              find.descendant(
                of: placeholders,
                matching: find.byType(SvgPicture),
              ),
            )
            .toList();
        expect(svgs.length, greaterThanOrEqualTo(2));
        for (final svg in svgs) {
          expect(svg.width, 56);
          expect(svg.height, 56);
          final loader = svg.bytesLoader as SvgAssetLoader;
          expect(loader.assetName, 'assets/images/empty/order.svg');
          final mapper = loader.colorMapper as MSXEmptyColorMapper;
          expect(mapper.ink, expectedColors.textFirst);
          expect(mapper.paper, expectedColors.bgFirst);
          expect(mapper.mark, expectedColors.layerCard);
          expect(mapper.brand, expectedColors.primary);
        }
      }

      expectEmptyPlaceholders(MSXColors.light());

      switchTheme(true);
      await tester.pumpAndSettle();
      expectEmptyPlaceholders(MSXColors.dark());
    });
  });
}
