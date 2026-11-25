import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payee_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payer_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_result_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_purpose_step_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

import 'support/msx_global_transfer_test_support.dart';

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

  group('全球速汇 (Global Transfer) 页面与 Tab 通用 MSXLogoLoadingIndicator 加载效果测试', () {
    testWidgets(
        'MSXGlobalTransferPage 进入页面无全屏阻塞 Loading，立即渲染主界面并异步加载各模块数据且不提前闪现未认证横幅',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final currenciesCompleter = Completer<dynamic>();
      final balanceCompleter = Completer<dynamic>();
      final historyCompleter = Completer<dynamic>();
      final sendersCompleter = Completer<dynamic>();
      final receiversCompleter = Completer<dynamic>();
      final fieldParamsCompleter = Completer<dynamic>();

      final mockRepo = MockGlobalTransferRepository();
      mockRepo.onGetAvailableCurrencies = ([_]) => currenciesCompleter.future;
      mockRepo.onGetFundAccountBalances = ([_]) => balanceCompleter.future;
      mockRepo.onGetTransactionList = (_) => historyCompleter.future;
      mockRepo.onGetSenders = (_) => sendersCompleter.future;
      mockRepo.onGetReceivers = (_) => receiversCompleter.future;
      mockRepo.onGetFieldParams = ([_]) => fieldParamsCompleter.future;

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));

      await tester.pumpWidget(
        _buildHostApp(MSXGlobalTransferPage(controller: ctrl)),
      );
      await tester.pump();

      // 1. 首屏所有接口均未返回时：主界面步骤条、交易输入框与底部下一步按钮立即呈现，不被全屏 Loading 遮罩阻塞
      expect(ctrl.isLoading.value, isFalse);
      expect(find.byKey(const Key('transfer_send_input')), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);
      // 付款人列表仍在加载中，不提前闪出未认证 KYC 横幅
      expect(
        find.byKey(const Key('global_transfer_kyc_unauth_banner')),
        findsNothing,
      );
      // 仅底部正在加载的汇款记录 Tab 展示局部 MSXLogoLoadingIndicator
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // 2. 币种接口率先返回后：即使余额/历史记录/动态字段等次要接口仍未返回，默认币种已可用
      currenciesCompleter.complete({
        'currencies': [
          {
            'payoutCurrency': 'CAD',
            'currencyNameZh': '加元',
            'currencyNameEn': 'Canadian Dollar',
            'exchangeRate': '1.35',
          }
        ],
      });
      await tester.pump();
      expect(ctrl.selectedCurrency.value?['payoutCurrency'], 'CAD');

      // 3. 其余异步请求陆续完成（含空付款人列表）：局部 Loading 消失，随后正确显示未认证 KYC 横幅
      balanceCompleter.complete({
        'totalUsdtAmount': '1000.0000',
        'assets': [
          {'currency': 'usdt', 'walletBalance': '1000.00000000'},
        ],
      });
      historyCompleter.complete({'records': []});
      sendersCompleter.complete({'records': []});
      receiversCompleter.complete({'records': []});
      fieldParamsCompleter.complete({'fields': []});
      await tester.pumpAndSettle();

      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
      expect(
        find.byKey(const Key('global_transfer_kyc_unauth_banner')),
        findsOneWidget,
      );
    });

    testWidgets(
        'MSXGlobalTabsViewWidget 汇款历史、付款人、收款人三个 Tab 加载中均展示 MSXLogoLoadingIndicator',
        (tester) async {
      final mockRepo = MockGlobalTransferRepository();
      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await tester.pump();

      ctrl.historyList.clear();
      ctrl.allPayerList.clear();
      ctrl.allPayeeList.clear();
      ctrl.isHistoryLoading.value = true;
      ctrl.isPayerTabLoading.value = true;
      ctrl.isPayeeTabLoading.value = true;

      late TabController tabController;
      await tester.pumpWidget(
        _buildHostApp(
          DefaultTabController(
            length: 3,
            child: Builder(
              builder: (context) {
                tabController = DefaultTabController.of(context);
                return const Scaffold(
                  body: MSXGlobalTabsViewWidget(),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      // Tab 0: 转账历史
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // Tab 1: 付款人列表
      final sendersCompleter = Completer<dynamic>();
      mockRepo.onGetSenders = (_) => sendersCompleter.future;
      tabController.animateTo(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // Tab 2: 收款人列表
      final receiversCompleter = Completer<dynamic>();
      mockRepo.onGetReceivers = (_) => receiversCompleter.future;
      tabController.animateTo(2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets(
        'MSXGlobalTabsViewWidget 已完成首次加载后，切换 Tab 静默刷新且保留当前页码，不闪烁 MSXLogoLoadingIndicator',
        (tester) async {
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.transactionListResponse = {'records': [], 'total': 0};
      mockRepo.sendersResponse = {'records': [], 'total': 10};
      mockRepo.receiversResponse = {'records': [], 'total': 0};

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await tester.pumpAndSettle();

      // 模拟用户曾将付款人列表翻到第 2 页
      ctrl.payerCurrentPage.value = 2;

      late TabController tabController;
      await tester.pumpWidget(
        _buildHostApp(
          DefaultTabController(
            length: 3,
            child: Builder(
              builder: (context) {
                tabController = DefaultTabController.of(context);
                return const Scaffold(
                  body: MSXGlobalTabsViewWidget(),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      // 挂起切换 Tab 后的静默刷新请求，校验不会展示局部 MSXLogoLoadingIndicator，且保留第 2 页页码
      final sendersCompleter = Completer<dynamic>();
      mockRepo.onGetSenders = (params) {
        expect(params?['pageNum'], 2);
        return sendersCompleter.future;
      };
      tabController.animateTo(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(ctrl.isPayerTabLoading.value, isFalse);
      expect(ctrl.payerCurrentPage.value, 2);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);

      sendersCompleter.complete({'records': [], 'total': 10});
      await tester.pumpAndSettle();
    });

    testWidgets('MSXPurposeStepWidget 动态字段加载中展示带 key 的 MSXLogoLoadingIndicator',
        (tester) async {
      final mockRepo = MockGlobalTransferRepository();
      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await tester.pump();
      ctrl.commonFields.clear();
      ctrl.isFieldParamsLoading.value = true;

      await tester.pumpWidget(
        _buildHostApp(
          const Scaffold(
            body: SingleChildScrollView(
              child: MSXPurposeStepWidget(),
            ),
          ),
        ),
      );
      await tester.pump();

      final finder = find.byKey(const Key('purpose_fields_loading'));
      expect(finder, findsOneWidget);
      expect(tester.widget(finder), isA<MSXLogoLoadingIndicator>());
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets(
        'MSXGlobalTransferPayerKycPage 与 MSXGlobalTransferPayeeKycPage 拉取动态字段期间展示 MSXLogoLoadingIndicator',
        (tester) async {
      final payerFieldsCompleter = Completer<dynamic>();
      final mockPayerRepo = MockGlobalTransferRepository()
        ..onGetFieldParams = ([_]) => payerFieldsCompleter.future;

      await tester.pumpWidget(
        _buildHostApp(
          MSXGlobalTransferPayerKycPage(repository: mockPayerRepo),
        ),
      );
      await tester.pump();

      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      final payeeFieldsCompleter = Completer<dynamic>();
      final mockPayeeRepo = MockGlobalTransferRepository()
        ..onGetFieldParams = ([_]) => payeeFieldsCompleter.future;

      await tester.pumpWidget(
        _buildHostApp(
          MSXGlobalTransferPayeeKycPage(repository: mockPayeeRepo),
        ),
      );
      await tester.pump();

      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('全球速汇顶部步骤组件 - 浅色与深色双主题适配测试', () {
    testWidgets(
        'MSXGlobalTransferPage、MSXTwoStepProgressWidget 与结果页顶部步骤条双主题色值校验（圆底 #D7DADF/#33373D，圆内文字/对勾 #F2F4F6/#0D0E0F）',
        (tester) async {
      final controller = MSXGlobalTransferController(
        repository: MockGlobalTransferRepository(),
      );
      Get.put(controller);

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
                    home: MSXGlobalTransferPage(controller: controller),
                  ),
                );
              },
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      void expectMainStepsPalette({
        required Color expectedActiveBg,
        required Color expectedInactiveBg,
        required Color expectedCircleText,
      }) {
        final circle0 = tester.widget<Container>(
          find.byKey(const Key('global_transfer_top_step_circle_0')),
        );
        final circle1 = tester.widget<Container>(
          find.byKey(const Key('global_transfer_top_step_circle_1')),
        );
        final circle2 = tester.widget<Container>(
          find.byKey(const Key('global_transfer_top_step_circle_2')),
        );
        expect((circle0.decoration as BoxDecoration).color, expectedActiveBg);
        expect((circle1.decoration as BoxDecoration).color, expectedInactiveBg);
        expect((circle2.decoration as BoxDecoration).color, expectedInactiveBg);

        final rightLine0 = tester.widget<Container>(
          find.byKey(const Key('global_transfer_top_step_right_line_0')),
        );
        expect(rightLine0.color, expectedInactiveBg);

        final text1 = tester.widget<Text>(
          find.descendant(
            of: find.byKey(const Key('global_transfer_top_step_circle_0')),
            matching: find.text('1'),
          ),
        );
        final text2 = tester.widget<Text>(
          find.descendant(
            of: find.byKey(const Key('global_transfer_top_step_circle_1')),
            matching: find.text('2'),
          ),
        );
        final text3 = tester.widget<Text>(
          find.descendant(
            of: find.byKey(const Key('global_transfer_top_step_circle_2')),
            matching: find.text('3'),
          ),
        );
        expect(text1.style?.color, expectedCircleText);
        expect(text2.style?.color, expectedCircleText);
        expect(text3.style?.color, expectedCircleText);
      }

      expect(Get.isDarkMode, isFalse);
      expectMainStepsPalette(
        expectedActiveBg: MSXColors.light().textFirst,
        expectedInactiveBg: const Color(0xFFD7DADF),
        expectedCircleText: const Color(0xFFF2F4F6),
      );

      switchTheme(true);
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectMainStepsPalette(
        expectedActiveBg: MSXColors.dark().textFirst,
        expectedInactiveBg: const Color(0xFF33373D),
        expectedCircleText: const Color(0xFF0D0E0F),
      );

      controller.goToStep(2);
      await tester.pumpAndSettle();
      final checkIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const Key('global_transfer_top_step_circle_0')),
          matching: find.byIcon(Icons.check),
        ),
      );
      expect(checkIcon.color, const Color(0xFF0D0E0F));

      await tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.dark(),
          child: MaterialApp(
            locale: const Locale('zh', 'CN'),
            theme: MSXJCThemeData.dark,
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(
              body: Column(
                children: [
                  const MSXTwoStepProgressWidget(currentStep: 1),
                  Expanded(
                    child: MSXGlobalTransferResultPage(
                      merchantOrderNo: '',
                      initialDetail: const {'status': 'processing'},
                      repository: MockGlobalTransferRepository(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final kycCircle2 = tester.widget<Container>(
        find.byKey(const Key('global_transfer_kyc_step_circle_2')),
      );
      expect(
        (kycCircle2.decoration as BoxDecoration).color,
        const Color(0xFF33373D),
      );
      final kycText2 = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('global_transfer_kyc_step_circle_2')),
          matching: find.text('2'),
        ),
      );
      expect(kycText2.style?.color, const Color(0xFF0D0E0F));

      final resultCheckIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const Key('global_transfer_result_step_circle_0')),
          matching: find.byIcon(Icons.check),
        ),
      );
      expect(resultCheckIcon.color, const Color(0xFF0D0E0F));
    });

    testWidgets(
        'MSXGlobalTabsViewWidget 底部付款人列表与收款人列表右上角更多按钮、状态文字及未通过原因背景（dark #361B06 / light #FEF2F2）双主题适配',
        (tester) async {
      final mockRepo = MockGlobalTransferRepository()
        ..sendersResponse = {
          'records': [
            {
              'id': 'payer-pass',
              'senderFirstName': 'Alice',
              'senderLastName': 'Smith',
              'payoutCurrency': 'USD',
              'mobileNumber': '13800000001',
              'status': 'pass_audit',
            },
            {
              'id': 'payer-reject',
              'senderFirstName': 'Bob',
              'senderLastName': 'Lee',
              'payoutCurrency': 'USD',
              'mobileNumber': '13800000002',
              'status': 'rejected',
              'reasons': ['证件不清晰'],
            },
          ],
        }
        ..receiversResponse = {
          'records': [
            {
              'id': 'payee-pass',
              'receiverFirstName': 'Charlie',
              'receiverLastName': 'Wang',
              'receiverBankAccountNumber': '6222021001123456',
              'receiverBankName': 'Test Bank',
              'payoutCurrency': 'CAD',
              'mobileNumber': '13900000001',
              'status': 'pass_audit',
            },
            {
              'id': 'payee-reject',
              'receiverFirstName': 'Daisy',
              'receiverLastName': 'Chen',
              'receiverBankAccountNumber': '6222021001654321',
              'receiverBankName': 'Test Bank',
              'payoutCurrency': 'CAD',
              'mobileNumber': '13900000002',
              'status': 'rejected',
              'reasons': ['账号信息有误'],
            },
          ],
        };
      Get.put(MSXGlobalTransferController(repository: mockRepo));
      await tester.pump();

      late TabController tabController;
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
                    home: DefaultTabController(
                      length: 3,
                      child: Builder(
                        builder: (context) {
                          tabController = DefaultTabController.of(context);
                          return const Scaffold(
                            body: Column(
                              children: [
                                MSXGlobalTabsWidget(),
                                Expanded(child: MSXGlobalTabsViewWidget()),
                              ],
                            ),
                          );
                        },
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

      void expectListTheme({
        required Color expectedMoreBg,
        required Color expectedMoreText,
        required Color expectedReasonBg,
        required Color expectedApprovedText,
        required Color expectedRejectedText,
      }) {
        final moreFinder = find.text('更多').first;
        final moreText = tester.widget<Text>(moreFinder);
        expect(moreText.style?.color, expectedMoreText);
        final moreContainer = tester.widget<Container>(
          find.ancestor(of: moreFinder, matching: find.byType(Container)).first,
        );
        expect(
            (moreContainer.decoration as BoxDecoration).color, expectedMoreBg);

        final approvedText = tester.widget<Text>(find.text('通过').first);
        expect(approvedText.style?.color, expectedApprovedText);

        final rejectedText = tester.widget<Text>(find.text('未通过').first);
        expect(rejectedText.style?.color, expectedRejectedText);

        final reasonTitleFinder = find.text('未通过原因：').first;
        final reasonContainer = tester.widget<Container>(
          find
              .ancestor(of: reasonTitleFinder, matching: find.byType(Container))
              .first,
        );
        expect(
          (reasonContainer.decoration as BoxDecoration).color,
          expectedReasonBg,
        );
      }

      // 切换到 Tab 1: 付款人列表
      tabController.animateTo(1);
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectListTheme(
        expectedMoreBg: const Color(0xFFF2F4F6),
        expectedMoreText: MSXColors.light().textFirst,
        expectedReasonBg: const Color(0xFFFEF2F2),
        expectedApprovedText: MSXColors.light().textSuccess,
        expectedRejectedText: MSXColors.light().textError,
      );

      switchTheme(true);
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectListTheme(
        expectedMoreBg: const Color(0xFF33373D),
        expectedMoreText: Colors.white,
        expectedReasonBg: const Color(0xFF361B06),
        expectedApprovedText: MSXColors.dark().textSuccess,
        expectedRejectedText: MSXColors.dark().textError,
      );

      // 切回浅色并切换到 Tab 2: 收款人列表
      switchTheme(false);
      await tester.pumpAndSettle();
      tabController.animateTo(2);
      await tester.pumpAndSettle();
      expectListTheme(
        expectedMoreBg: const Color(0xFFF2F4F6),
        expectedMoreText: MSXColors.light().textFirst,
        expectedReasonBg: const Color(0xFFFEF2F2),
        expectedApprovedText: MSXColors.light().textSuccess,
        expectedRejectedText: MSXColors.light().textError,
      );

      switchTheme(true);
      await tester.pumpAndSettle();
      expectListTheme(
        expectedMoreBg: const Color(0xFF33373D),
        expectedMoreText: Colors.white,
        expectedReasonBg: const Color(0xFF361B06),
        expectedApprovedText: MSXColors.dark().textSuccess,
        expectedRejectedText: MSXColors.dark().textError,
      );
    });
  });
}
