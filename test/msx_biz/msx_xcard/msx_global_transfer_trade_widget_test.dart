import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_transfer_trade_widget.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_payee_step_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_payer_step_widget.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'support/msx_global_transfer_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.put(
      MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
    );
  });

  group('MSXGlobalTransferPage & MSXGlobalTabsWidget UI与手势测试', () {
    // 验证页面标题右侧已去除所有多余 icon
    testWidgets('MSXGlobalTransferPage 顶部标题右侧不包含任何操作 icon', (tester) async {
      Get.reset();
      Get.put(MSXGlobalTransferController(
          repository: MockGlobalTransferRepository()));

      await tester.pumpWidget(
        const MaterialApp(
          home: MSXGlobalTransferPage(),
        ),
      );

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.actions, isNull);
    });

    // 验证底部列表 Tab 区域支持与 XCard 一致的原生 TabBarView 左右滑动手势联动切换
    testWidgets(
        'MSXGlobalTabsWidget & MSXGlobalTabsViewWidget 支持原生 TabBarView 左右滑动手势联动',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {'records': []};
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  Expanded(child: MSXGlobalTabsViewWidget()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(testCtrl.activeTabIndex.value, 0);

      // 向左横向滑动 TabBarView -> 触发切换到第 1 个 Tab (付款人列表)
      await tester.fling(find.byType(TabBarView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
      expect(testCtrl.activeTabIndex.value, 1);

      // 再次向左横向滑动 -> 触发切换到第 2 个 Tab (收款人列表)
      await tester.fling(find.byType(TabBarView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
      expect(testCtrl.activeTabIndex.value, 2);

      // 向右横向滑动 -> 触发回退到第 1 个 Tab (付款人列表)
      await tester.fling(find.byType(TabBarView), const Offset(400, 0), 1000);
      await tester.pumpAndSettle();
      expect(testCtrl.activeTabIndex.value, 1);
    });

    // 验证汇款金额输入框配置了 TextInputAction.done 以及点击输入框外部/页面时支持自动收起软键盘
    testWidgets('MSXTransferTradeWidget 金额输入框包含 done 操作符与外部收起软键盘逻辑',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {'records': []};
      Get.put(MSXGlobalTransferController(repository: mockRepo));

      final sendCtrl = TextEditingController();
      final receiveCtrl = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXTransferTradeWidget(
              sendController: sendCtrl,
              receiveController: receiveCtrl,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFields =
          tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields.length, 2);

      // 验证两个输入框均配置了 textInputAction 为 done，且配置了 onTapOutside
      for (final tf in textFields) {
        expect(tf.textInputAction, TextInputAction.done);
        expect(tf.onTapOutside, isNotNull);
      }
    });

    // 验证付款人列表展示“更多”按钮及全量信息字段，点击可唤起详情弹窗
    testWidgets('MSXGlobalTabsViewWidget 付款人列表展示“更多”按钮及全量字段，点击呼出详情弹窗',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {
        'records': [
          {
            'id': 101,
            'status': 'pass_audit',
            'extData': {
              'senderFirstName': 'John',
              'senderLastName': 'Doe',
              'senderCurrency': 'USD',
              'senderMobileAreaCode': '+1',
              'senderMobileNumber': '123456789',
              'senderBankName': 'JPMorgan Chase',
              'senderBankAccountNumber': '12345678901234',
              'senderNationality': 'USA',
              'senderIdType': 'PASSPORT',
            }
          }
        ]
      };
      mockRepo.receiversResponse = {'records': []};
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.fetchPayers(filterByCurrency: false);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: DefaultTabController(
              initialIndex: 1,
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  Expanded(child: MSXGlobalTabsViewWidget()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证付款人姓名与信息
      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
      expect(find.text('+1 123456789'), findsOneWidget);
      expect(find.text('JPMorgan Chase'), findsOneWidget);
      // 验证脱敏银行账号: ****1234
      expect(find.text('****1234'), findsOneWidget);
      // 验证“更多”普通按钮存在
      expect(find.text('更多'), findsOneWidget);

      // 点击“更多”按钮
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();

      // 验证底部详情弹窗展示
      expect(find.text('付款人详情'), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('合规信息'), findsOneWidget);
      expect(find.text('KYC状态'), findsOneWidget);
      expect(find.text('银行信息'), findsOneWidget);
      expect(find.text('支付方式'), findsOneWidget);
      expect(find.text('银行转账'), findsOneWidget);
    });

    // 验证收款人列表展示“更多”按钮及全量信息字段，点击可唤起详情弹窗
    testWidgets('MSXGlobalTabsViewWidget 收款人列表展示“更多”按钮及全量字段，点击呼出详情弹窗',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {
        'records': [
          {
            'id': 201,
            'status': 'pass_audit',
            'extData': {
              'receiverFirstName': 'Bob',
              'receiverLastName': 'Lee',
              'receiverBankName': 'Bank of China',
              'receiverBankAccountNumber': '6222021234567890',
              'receiverCurrency': 'CNY',
              'receiverMobileAreaCode': '+86',
              'receiverMobileNumber': '13800000000',
              'swiftCode': 'BKCHCNBJ',
            }
          }
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.fetchPayees(filterByCurrency: false);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: DefaultTabController(
              initialIndex: 2,
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  Expanded(child: MSXGlobalTabsViewWidget()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证收款人姓名与信息
      expect(find.text('Bob Lee'), findsOneWidget);
      // 验证脱敏银行账号: ****7890
      expect(find.text('****7890'), findsOneWidget);
      expect(find.text('Bank of China'), findsOneWidget);
      expect(find.text('CNY'), findsOneWidget);
      expect(find.text('+86 13800000000'), findsOneWidget);
      expect(find.text('BKCHCNBJ'), findsOneWidget);
      // 验证“更多”普通按钮存在
      expect(find.text('更多'), findsOneWidget);

      // 点击“更多”按钮
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();

      // 验证底部详情弹窗展示
      expect(find.text('收款人详情'), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('合规信息'), findsOneWidget);
      expect(find.text('KYC状态'), findsOneWidget);
      expect(find.text('银行信息'), findsOneWidget);
      expect(find.text('支付方式'), findsOneWidget);
      expect(find.text('银行转账'), findsOneWidget);
    });

    // 验证按照设计稿渲染汇款信息页面收款人卡片、选中状态 icon、黑白修改按钮，以及上一步与下一步固定在底部且无Tab列表
    testWidgets(
        '汇款信息页面 (Step 3) 按照设计稿规范渲染收款人卡片、Icon16px 选中图标、黑白修改按钮及固定底部按钮，无底部 Tab',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {
        'records': [
          {'id': 101, 'status': 'pass_audit', 'senderFirstName': 'Sender'}
        ]
      };
      mockRepo.receiversResponse = {
        'records': [
          {
            'id': 201,
            'status': 'pass_audit',
            'extData': {
              'receiverFirstName': 'Xin',
              'receiverLastName': 'Kong',
              'receiverEmail': 'feixiang1699@gmail.com',
              'receiverMobileAreaCode': '+852',
              'receiverMobileNumber': '54001810',
            }
          },
          {
            'id': 202,
            'status': 'pass_audit',
            'extData': {
              'receiverFirstName': 'Xin',
              'receiverLastName': 'Kong',
              'receiverEmail': 'feixiang1699@gmail.com',
              'receiverMobileAreaCode': '+852',
              'receiverMobileNumber': '54001810',
            }
          },
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.initData();
      testCtrl.isLoading.value = false;
      testCtrl.sendNumber.value = '32.58';
      testCtrl.receiveNumber.value = '50';
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      await testCtrl.fetchPayees();

      // 直接切换到步骤三：收款人选择页面
      testCtrl.goToStep(3);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证顶部步骤条与卡片状态
      final svgFinders = find.byType(SvgPicture);
      bool hasCheckedIcon16 = false;
      for (final element in tester.elementList(svgFinders)) {
        final svg = element.widget as SvgPicture;
        final bytesLoader = svg.bytesLoader;
        if (bytesLoader is SvgAssetLoader) {
          if (bytesLoader.assetName.contains('checkbox_icon_16px.svg') ||
              bytesLoader.assetName.contains('Icon16px.svg')) {
            hasCheckedIcon16 = true;
          }
        }
      }
      // 1. 验证顶部步骤已完成对勾与收款人选中 16px 勾选状态
      expect(find.byIcon(Icons.check), findsAtLeastNWidgets(1));
      expect(hasCheckedIcon16, isTrue);

      // 2. 验证转账信息卡片：汇出金额、矢量右箭头与到账金额组合展示，不使用回退至中文字体的 Unicode 箭头字符
      expect(find.text('转账信息'), findsOneWidget);
      expect(
        find.textContaining('32.58 USD', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('50 AUD', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(MSXTransferSummaryArrow), findsOneWidget);

      // 3. 验证收款人卡片内容：姓名、邮箱、电话、通过状态标签
      expect(find.text('收款人'), findsOneWidget);
      expect(find.text('Xin Kong'), findsNWidgets(2));
      expect(find.text('feixiang1699@gmail.com'), findsNWidgets(2));
      expect(find.text('+852 54001810'), findsNWidgets(2));
      expect(find.text('通过'), findsNWidgets(2));

      // 4. 验证“修改”按钮存在
      expect(find.text('修改'), findsNWidgets(2));

      // 5. 验证“添加新收款人”按钮存在
      expect(find.text('添加新收款人'), findsOneWidget);

      // 6. 验证汇款信息页面底部不包含 Tab 列表
      expect(find.byType(MSXGlobalTabsWidget), findsNothing);
      expect(find.byType(MSXGlobalTabsViewWidget), findsNothing);

      // 7. 验证“上一步”和“下一步”按钮固定在底部
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 8. 点击“上一步”，成功回退到步骤二
      await tester.tap(find.text('上一步'));
      await tester.pumpAndSettle();
      expect(testCtrl.currentStep.value, 2);

      // 9. 再次点击“下一步”，验证流转回步骤三
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      expect(testCtrl.currentStep.value, 3);
    });

    // 验证当收款人/付款人为空时，对齐 `速汇当前币种收款人为空APP.png` 展示币种专属绿色提示与带 + 号的添加按钮
    testWidgets(
        '汇款信息页面当收款人或付款人为空时展示「请先添加{token}币种的收款人/付款人」品牌绿提示与「+ 添加新收款人/付款人」按钮',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {'records': []};

      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.initData();
      testCtrl.isLoading.value = false;
      testCtrl.sendNumber.value = '32.58';
      testCtrl.receiveNumber.value = '50';
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      await testCtrl.fetchPayers();
      await testCtrl.fetchPayees();

      // 1. 先验证步骤三：收款人为空时的渲染（对齐 `速汇当前币种收款人为空APP.png`）
      testCtrl.goToStep(3);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 验证标题与绿色提示文案“请先添加AUD币种的收款人”
      expect(find.text('收款人'), findsOneWidget);
      final payeeTipFinder =
          find.byKey(const Key('global_transfer_payee_empty_tip'));
      expect(payeeTipFinder, findsOneWidget);
      final payeeTipText = tester.widget<Text>(payeeTipFinder);
      expect(payeeTipText.data, '请先添加AUD币种的收款人');
      expect(payeeTipText.style?.color, const Color(0xFF95CD21));

      // 验证“+ 添加新收款人”胶囊按钮包含 Icons.add 与“添加新收款人”文案
      final addPayeeBtnFinder =
          find.byKey(const Key('global_transfer_add_new_payee_btn'));
      expect(addPayeeBtnFinder, findsOneWidget);
      expect(
        find.descendant(
          of: addPayeeBtnFinder,
          matching: find.byIcon(Icons.add),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: addPayeeBtnFinder,
          matching: find.text('添加新收款人'),
        ),
        findsOneWidget,
      );
      // 汇款信息页面不包含底部 Tab 列表
      expect(find.byType(MSXGlobalTabsWidget), findsNothing);

      // 切换币种至 CAD，验证提示动态更新为“请先添加CAD币种的收款人”
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'CAD'};
      await tester.pumpAndSettle();
      expect(find.text('请先添加CAD币种的收款人'), findsOneWidget);

      // 2. 验证步骤二：付款人为空时的渲染
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      testCtrl.goToStep(2);
      await tester.pumpAndSettle();

      expect(find.text('付款人'), findsOneWidget);
      final payerTipFinder =
          find.byKey(const Key('global_transfer_payer_empty_tip'));
      expect(payerTipFinder, findsOneWidget);
      final payerTipText = tester.widget<Text>(payerTipFinder);
      expect(payerTipText.data, '请先添加AUD币种的付款人');
      expect(payerTipText.style?.color, const Color(0xFF95CD21));

      final addPayerBtnFinder =
          find.byKey(const Key('global_transfer_add_new_payer_btn'));
      expect(addPayerBtnFinder, findsOneWidget);
      expect(
        find.descendant(
          of: addPayerBtnFinder,
          matching: find.byIcon(Icons.add),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: addPayerBtnFinder,
          matching: find.text('添加新付款人'),
        ),
        findsOneWidget,
      );
    });
  });

  group('MSXGlobalTransferController & Strings - 边界、竞态与契约修复回归测试', () {
    tearDown(() => MSXAppInfoManager().appInfo = null);

    testWidgets(
        'MSXTransferTradeWidget 在余额加载失败时展示 --，点击后重新请求恢复展示 walletBalance',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository()
        ..onGetFundAccountBalances =
            ([_]) async => throw Exception('spot_balance_timeout');
      await Get.put(MSXGlobalTransferController(repository: mockRepo))
          .fetchAccountBalance();
      final sendCtrl = TextEditingController(),
          recCtrl = TextEditingController();
      addTearDown(() {
        sendCtrl.dispose();
        recCtrl.dispose();
      });

      await tester.pumpWidget(MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: const [Locale('zh'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: MSXTransferTradeWidget(
            sendController: sendCtrl,
            receiveController: recCtrl,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('资金账户可用余额 --'), findsOneWidget);
      expect(find.text('资金账户可用余额 \$0.00'), findsNothing);

      // 恢复接口返回后点击重试，页面立即更新为 walletBalance (809.56)
      mockRepo.onGetFundAccountBalances = ([_]) async => {
            'assets': [
              {
                'currency': 'usdt',
                'totalAmount': '839.86000000',
                'walletBalance': '809.56000000',
              }
            ]
          };
      await tester.tap(find.text('资金账户可用余额 --'));
      await tester.pumpAndSettle();
      expect(find.text('资金账户可用余额 \$809.56'), findsOneWidget);
    });
  });

  group('全球速汇 UI 假默认值清除、输入限制、币种切换同步与 2FA 错误透传测试', () {
    testWidgets('MSXTransferTradeWidget 未加载币种时不展示假汇率/假手续费，且输入格式器拦截超两位小数与非法字符',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.fundAccountBalancesResponse = {
        'assets': [
          {'currency': 'usdt', 'walletBalance': '200.00000000'}
        ]
      };
      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await ctrl.initData();
      ctrl.selectedCurrency.value = null;

      final sendTextCtrl = TextEditingController();
      final receiveTextCtrl = TextEditingController();
      addTearDown(() {
        sendTextCtrl.dispose();
        receiveTextCtrl.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: SingleChildScrollView(
              child: MSXTransferTradeWidget(
                sendController: sendTextCtrl,
                receiveController: receiveTextCtrl,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证未选币种时绝不展示 1.527、98.01、99.19、AUD 等硬编码假数据，且仅目标法币带下拉箭头
      expect(find.textContaining('1.527'), findsNothing);
      expect(find.textContaining('98.01'), findsNothing);
      expect(find.textContaining('99.19'), findsNothing);
      expect(find.text('≈ --'), findsOneWidget);
      expect(find.text('0.00 USD'), findsNWidgets(2));
      expect(find.byIcon(Icons.arrow_drop_down), findsOneWidget);

      // 2. 配置币种后验证输入格式限制器与超额余额红字提示
      ctrl.currencies.value = [
        {
          'payoutCurrency': 'AUD',
          'currencyNameZh': '澳元',
          'exchangeRate': '1.500',
          'feeRate': '1.0',
          'fixedFee': '1.00',
          'minQuota': '10',
          'maxQuota': '5000',
        },
        {
          'payoutCurrency': 'EUR',
          'currencyNameZh': '欧元',
          'exchangeRate': '0.920',
          'feeRate': '1.0',
          'fixedFee': '1.00',
          'minQuota': '10',
          'maxQuota': '5000',
        },
      ];
      ctrl.selectedCurrency.value = ctrl.currencies.first;
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('transfer_send_input')), '12.345');
      expect(sendTextCtrl.text, '');

      await tester.enterText(
          find.byKey(const Key('transfer_send_input')), '.5');
      expect(sendTextCtrl.text, '0.5');

      await tester.enterText(
          find.byKey(const Key('transfer_send_input')), '300.00');
      await tester.pump();
      expect(receiveTextCtrl.text, '450');
      expect(
        find.text(
            MSXGlobalTransferStrings.tr(null, 'insufficient_xcard_balance')),
        findsOneWidget,
      );

      // 3. 打开币种弹窗搜索 EUR（无 flagcdn 外部链接且超主权币种 shortName 为空），点击切换后输入框即时同步新汇率金额
      await tester.tap(find.byKey(const Key('transfer_currency_selector')));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('token_select_search_input')), 'EUR');
      await tester.pumpAndSettle();

      final eurLogo = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_EUR')),
      );
      expect(eurLogo.shortName, '');
      expect(eurLogo.flagUrl, isNull);

      await tester.tap(find.byKey(const Key('token_select_item_EUR')));
      await tester.pumpAndSettle();
      expect(ctrl.selectedCurrency.value?['payoutCurrency'], 'EUR');
      expect(receiveTextCtrl.text, '276');
    });

    testWidgets(
        'MSXPayerStepWidget 与 MSXPayeeStepWidget 汇款信息添加付款人/收款人胶囊按钮双主题（dark #33373D 白字 / light #F2F4F6 黑字）及状态文字无背景色校验',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await tester.pump();

      ctrl.sendNumber.value = '100';
      ctrl.receiveNumber.value = '135';
      ctrl.selectedCurrency.value = {'payoutCurrency': 'CAD'};
      ctrl.payerList.assignAll([
        {
          'id': 'payer-1',
          'senderFirstName': 'Alice',
          'senderLastName': 'Smith',
          'mobileNumber': '13800000001',
          'status': 'pass_audit',
        },
        {
          'id': 'payer-2',
          'senderFirstName': 'Bob',
          'senderLastName': 'Lee',
          'mobileNumber': '13800000002',
          'status': 'rejected',
          'reason': '证件过期',
        },
      ]);
      ctrl.payeeList.assignAll([
        {
          'id': 'payee-1',
          'receiverFirstName': 'Charlie',
          'receiverLastName': 'Wang',
          'email': 'charlie@example.com',
          'mobileNumber': '13900000001',
          'status': 'pass_audit',
        },
      ]);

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
                    supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
                    localizationsDelegates: const [
                      GlobalMaterialLocalizations.delegate,
                      GlobalWidgetsLocalizations.delegate,
                      GlobalCupertinoLocalizations.delegate,
                    ],
                    home: const Scaffold(
                      body: SingleChildScrollView(
                        child: Column(
                          children: [
                            MSXPayerStepWidget(),
                            MSXPayeeStepWidget(),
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

      void expectAddButtonsTheme({
        required Color expectedBg,
        required Color expectedFg,
      }) {
        for (final key in const [
          Key('global_transfer_add_new_payer_btn'),
          Key('global_transfer_add_new_payee_btn'),
        ]) {
          final btnFinder = find.byKey(key);
          final container = tester.widget<Container>(
            find.descendant(of: btnFinder, matching: find.byType(Container)),
          );
          expect((container.decoration as BoxDecoration).color, expectedBg);
          final icon = tester.widget<Icon>(
            find.descendant(of: btnFinder, matching: find.byIcon(Icons.add)),
          );
          expect(icon.color, expectedFg);
          final text = tester.widget<Text>(
            find.descendant(of: btnFinder, matching: find.byType(Text)),
          );
          expect(text.style?.color, expectedFg);
        }
      }

      // 校验状态文字无彩色背景胶囊（直接位于卡片 Column 下，父级 Container 即为卡片自身 bgSecond）
      for (final elem in find.text('通过').evaluate()) {
        final parentContainer = tester.widget<Container>(
          find
              .ancestor(
                of: find.byElementPredicate((e) => identical(e, elem)),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (parentContainer.decoration as BoxDecoration).color,
          MSXColors.light().bgSecond,
        );
      }

      // Light 主题校验
      expect(Get.isDarkMode, isFalse);
      expectAddButtonsTheme(
        expectedBg: const Color(0xFFF2F4F6),
        expectedFg: MSXColors.light().textFirst,
      );

      // 切换 Dark 主题校验
      switchTheme(true);
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectAddButtonsTheme(
        expectedBg: const Color(0xFF33373D),
        expectedFg: Colors.white,
      );
    });
  });
}
