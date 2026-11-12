import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_auth_transactions_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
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
        'MSXXCardTransactionDetailsPage 拉取卡片详情期间展示 MSXLogoLoadingIndicator',
        (tester) async {
      final repo = _PendingDetailXCardRepository();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardTransactionDetailsPage(
            cardNo: 'CARD_001',
            cardNumber: '409636******1210',
            repository: repo,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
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
  });
}
