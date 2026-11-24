import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_auth_transactions_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_details_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_activation_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_indicator.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_transaction_details_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 用于挂起卡片详情请求的模拟仓库
class _PendingDetailXCardRepository extends MSXXCardRepository {
  _PendingDetailXCardRepository()
      : super(
          getHandler: ({required path, queryParameters}) async => null,
          postHandler: ({required path, data}) async => null,
        );

  final Completer<dynamic> cardDetailCompleter = Completer<dynamic>();

  @override
  Future<dynamic> cardDetailInfoV2(Map<String, dynamic> data) =>
      cardDetailCompleter.future;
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

  group('MSXXCardTransactionDetailsPage - 通用加载动画与双主题适配测试', () {
    testWidgets(
        'MSXXCardTransactionDetailsPage 去除全屏阻塞 Loading，优先预填首页缓存秒开并异步刷新详情',
        (tester) async {
      const cardNo = 'CARD_001';
      final repo = _PendingDetailXCardRepository();
      final mainCtrl = Get.put(
        MSXXcardController(
          repository: repo,
          isLoggedIn: () => true,
        ),
      );
      await tester.pump();
      mainCtrl.cardList.value = <Map<String, dynamic>>[
        <String, dynamic>{
          'card_no': cardNo,
          'cardNumber': '409636******1210',
          'organizationCode': 'Visa',
          'status': 'un_activated',
        },
      ];
      Get.put(
        MSXXCardAuthTransactionsController(repository: repo),
        tag: cardNo,
      );
      Get.put(
        MSXXCardTransactionRecordsController(repository: repo),
        tag: cardNo,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardTransactionDetailsPage(
            cardNo: cardNo,
            cardNumber: '409636******1210',
            repository: repo,
          ),
        ),
      );
      await tester.pump();

      // 详情接口仍在挂起中：不展示全屏阻塞 Loading，已通过首页缓存秒开渲染卡号、激活按钮与底部 Tab 栏
      final detailCtrl = Get.find<MSXXCardTransactionDetailsController>();
      expect(detailCtrl.isLoading.value, isFalse);
      expect(detailCtrl.cardInfo['status'], 'un_activated');
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('409636 ****** 1210'), findsOneWidget);
      expect(find.text('激活卡片'), findsOneWidget);
      expect(
        find.byKey(MSXXCardTransactionDetailsPage.tabsContainerKey),
        findsOneWidget,
      );
    });

    testWidgets('交易详情页底部 Tab 横贯全屏下划线与顶部对称卡组织/MSX 品牌图在浅色与深色主题间动态切换',
        (tester) async {
      const cardNo = 'CARD_DETAIL_TAB_001';
      final instantRepo = MSXXCardRepository(
        getHandler: ({required path, queryParameters}) async =>
            <String, dynamic>{
          'list': <dynamic>[],
        },
        postHandler: ({required path, data}) async => <String, dynamic>{
          'card_no': cardNo,
          'cardNumber': '409636******1210',
          'status': 'normal',
          'list': <dynamic>[],
        },
      );
      Get.put(
        MSXXCardAuthTransactionsController(repository: instantRepo),
        tag: cardNo,
      );
      Get.put(
        MSXXCardTransactionRecordsController(repository: instantRepo),
        tag: cardNo,
      );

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
                    home: MSXXCardTransactionDetailsPage(
                      cardNo: cardNo,
                      cardNumber: '409636******1210',
                      repository: instantRepo,
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      void expectDetailTabsTheme({
        required Color expectedBorderColor,
        required MSXColors expectedColors,
        required String expectedBrandAsset,
        required String expectedMsxLogoAsset,
      }) {
        final container = tester.widget<Container>(
          find.byKey(MSXXCardTransactionDetailsPage.tabsContainerKey),
        );
        expect(container.constraints?.maxWidth, double.infinity);
        final decoration = container.decoration as BoxDecoration;
        expect(decoration.color, expectedColors.bgFirst);
        final border = decoration.border as Border;
        expect(border.bottom.color, expectedBorderColor);
        expect(border.bottom.width, 1.0);

        final brandImage = tester.widget<Image>(
          find.byKey(MSXXCardTransactionDetailsPage.brandLogoKey),
        );
        final msxLogoImage = tester.widget<Image>(
          find.byKey(MSXXCardTransactionDetailsPage.msxLogoKey),
        );
        expect((brandImage.image as AssetImage).assetName, expectedBrandAsset);
        expect(
          (msxLogoImage.image as AssetImage).assetName,
          expectedMsxLogoAsset,
        );

        final tabBar = tester.widget<TabBar>(
          find.descendant(
            of: find.byKey(MSXXCardTransactionDetailsPage.tabsContainerKey),
            matching: find.byType(TabBar),
          ),
        );
        expect(tabBar.labelColor, expectedColors.textFirst);
        expect(tabBar.unselectedLabelColor, expectedColors.textSecond);
        expect(
          (tabBar.indicator as FixedUnderlineTabIndicator).color,
          expectedColors.textFirst,
        );
      }

      expect(Get.isDarkMode, isFalse);
      expectDetailTabsTheme(
        expectedBorderColor: const Color(0xFFEBEDF1),
        expectedColors: MSXColors.light(),
        expectedBrandAsset: MsximageAsset.assetPngMsxXcardVisa,
        expectedMsxLogoAsset: MsximageAsset.assetPngMsxXcardLogo,
      );

      switchTheme(true);
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectDetailTabsTheme(
        expectedBorderColor: const Color(0xFF2B2E33),
        expectedColors: MSXColors.dark(),
        expectedBrandAsset: MsximageAsset.assetPngMsxXcardVisaDark,
        expectedMsxLogoAsset: MsximageAsset.assetPngMsxXcardLogoDark,
      );

      const mcCardNo = 'CARD_DETAIL_MC_001';
      final mcRepo = MSXXCardRepository(
        getHandler: ({required path, queryParameters}) async =>
            <String, dynamic>{'list': <dynamic>[]},
        postHandler: ({required path, data}) async => <String, dynamic>{
          'card_no': mcCardNo,
          'cardNumber': '520000******8888',
          'organizationCode': 'MasterCard',
          'status': 'normal',
          'list': <dynamic>[],
        },
      );
      Get.put(
        MSXXCardAuthTransactionsController(repository: mcRepo),
        tag: mcCardNo,
      );
      Get.put(
        MSXXCardTransactionRecordsController(repository: mcRepo),
        tag: mcCardNo,
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          theme: ThemeData.dark(),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardTransactionDetailsPage(
            cardNo: mcCardNo,
            cardNumber: '520000******8888',
            repository: mcRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expectDetailTabsTheme(
        expectedBorderColor: const Color(0xFF2B2E33),
        expectedColors: MSXColors.dark(),
        expectedBrandAsset: MsximageAsset.assetPngMsxXcardMastercardDark,
        expectedMsxLogoAsset: MsximageAsset.assetPngMsxXcardLogoDark,
      );
    });

    testWidgets(
        'MSXXCardTransactionDetailsPage 选中 Tab 字重为 w600，且未激活状态点击激活卡片按钮唤起 MSXXCardActivationBottomSheet 并支持成功后刷新',
        (tester) async {
      const cardNo = 'CARD_UNACTIVATED_001';
      const cardNumber = '400000******1234';
      int detailFetchCount = 0;
      int listFetchCount = 0;

      final repo = MSXXCardRepository(
        getHandler: ({required path, queryParameters}) async =>
            <String, dynamic>{'list': <dynamic>[]},
        postHandler: ({required path, data}) async {
          if (path.contains('v2/list')) {
            listFetchCount++;
            return <String, dynamic>{'list': <dynamic>[]};
          }
          detailFetchCount++;
          return <String, dynamic>{
            'card_no': cardNo,
            'cardNumber': cardNumber,
            'organizationCode': 'Visa',
            'status': 'un_activated',
          };
        },
      );

      Get.put(
        MSXXcardController(
          repository: repo,
          isLoggedIn: () => true,
        ),
      );
      Get.put(
        MSXXCardAuthTransactionsController(repository: repo),
        tag: cardNo,
      );
      Get.put(
        MSXXCardTransactionRecordsController(repository: repo),
        tag: cardNo,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardTransactionDetailsPage(
            cardNo: cardNo,
            cardNumber: cardNumber,
            repository: repo,
            activationKycCheck: (_) async => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 校验选中 Tab 字重已统一为 w600
      final tabBar = tester.widget<TabBar>(
        find.descendant(
          of: find.byKey(MSXXCardTransactionDetailsPage.tabsContainerKey),
          matching: find.byType(TabBar),
        ),
      );
      expect(tabBar.labelStyle?.fontWeight, FontWeight.w600);

      // 2. 点击“激活卡片”按钮唤起激活弹窗并回填正确卡号与卡编号
      final activateBtn = find.text('激活卡片');
      expect(activateBtn, findsOneWidget);
      await tester.tap(activateBtn);
      await tester.pumpAndSettle();

      final sheetFinder = find.byType(MSXXCardActivationBottomSheet);
      expect(sheetFinder, findsOneWidget);
      final sheet = tester.widget<MSXXCardActivationBottomSheet>(sheetFinder);
      expect(sheet.cardNo, cardNo);
      expect(sheet.cardNumber, cardNumber);

      // 3. 触发 onSuccess 回调，验证详情页与全局卡列表同步刷新
      final prevDetailCount = detailFetchCount;
      final prevListCount = listFetchCount;
      sheet.onSuccess();
      await tester.pumpAndSettle();

      expect(detailFetchCount, greaterThan(prevDetailCount));
      expect(listFetchCount, greaterThan(prevListCount));
    });
  });
}
