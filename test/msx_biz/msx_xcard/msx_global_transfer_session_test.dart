import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_transfer_trade_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payer_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payee_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_compliance_page.dart';
import 'support/msx_global_transfer_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.put(
      MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
    );
  });

  group('全球速汇 UI 假默认值清除、输入限制、币种切换同步与 2FA 错误透传测试', () {
    testWidgets(
        'MSXGlobalTransferPage 路由退出时销毁自建控制器，二次重新进入时再次触发 GET /ex/spot/balance/fundAccount/balances',
        (tester) async {
      Get.reset();
      int fundBalanceRequestCount = 0;
      String currentWalletBalance = '809.56000000';

      final mockRepo = MockGlobalTransferRepository()
        ..onGetFundAccountBalances = ([_]) async {
          fundBalanceRequestCount++;
          return {
            'assets': [
              {
                'currency': 'usdt',
                'walletBalance': currentWalletBalance,
              }
            ]
          };
        };

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('push_global_transfer_btn'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MSXGlobalTransferPage(
                        controllerBuilder: () =>
                            MSXGlobalTransferController(repository: mockRepo),
                      ),
                    ),
                  );
                },
                child: const Text('打开全球速汇'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 首次进入全球速汇页面：自动注册控制器并请求一次 fundAccount/balances
      expect(Get.isRegistered<MSXGlobalTransferController>(), isFalse);
      await tester.tap(find.byKey(const Key('push_global_transfer_btn')));
      await tester.pumpAndSettle();

      expect(Get.isRegistered<MSXGlobalTransferController>(), isTrue);
      expect(fundBalanceRequestCount, 1);
      expect(find.text('资金账户可用余额 \$809.56'), findsOneWidget);

      // 2. 点击左上角返回退出页面：页面 dispose 自动回收自建的 MSXGlobalTransferController
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
      expect(find.byType(MSXGlobalTransferPage), findsNothing);
      expect(Get.isRegistered<MSXGlobalTransferController>(), isFalse);

      // 3. 模拟资金账户划转后余额更新，再次进入全球速汇页面：必须重新触发 fundAccount/balances 并展示最新余额
      currentWalletBalance = '950.25000000';
      await tester.tap(find.byKey(const Key('push_global_transfer_btn')));
      await tester.pumpAndSettle();

      expect(Get.isRegistered<MSXGlobalTransferController>(), isTrue);
      expect(fundBalanceRequestCount, 2);
      expect(find.text('资金账户可用余额 \$950.25'), findsOneWidget);
    });

    test(
        'MSXGlobalTransferController 登出事件清空私有余额与在途请求，重新登录重新拉取 fundAccount/balances',
        () async {
      Get.reset();
      int balanceCallCount = 0;
      Completer<dynamic>? pendingLogoutRequest;

      final mockRepo = MockGlobalTransferRepository()
        ..sendersResponse = {
          'records': [
            {'id': 11, 'status': 'pass_audit', 'senderName': 'User A'}
          ]
        }
        ..receiversResponse = {
          'records': [
            {'id': 22, 'status': 'pass_audit', 'receiverName': 'Payee A'}
          ]
        }
        ..transactionListResponse = {
          'records': [
            {'merchantOrderNo': 'GT_ORDER_A1'}
          ]
        }
        ..onGetFundAccountBalances = ([_]) {
          balanceCallCount++;
          final pending = pendingLogoutRequest;
          if (pending != null) {
            return pending.future;
          }
          return Future<dynamic>.value({
            'assets': [
              {'currency': 'usdt', 'walletBalance': '512.80000000'}
            ]
          });
        };

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await ctrl.initData();
      expect(ctrl.accountBalance.value, '512.80');
      expect(ctrl.allPayerList, isNotEmpty);
      expect(ctrl.allPayeeList, isNotEmpty);
      expect(ctrl.historyList, isNotEmpty);

      // 发起一笔慢速余额请求后立即触发退出登录：私有状态清空且迟到响应不得写回
      pendingLogoutRequest = Completer<dynamic>();
      final staleFuture = ctrl.fetchAccountBalance();
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await Future<void>.delayed(Duration.zero);

      expect(ctrl.accountBalance.value, '0.00');
      expect(ctrl.payerList, isEmpty);
      expect(ctrl.allPayerList, isEmpty);
      expect(ctrl.payeeList, isEmpty);
      expect(ctrl.allPayeeList, isEmpty);
      expect(ctrl.historyList, isEmpty);

      pendingLogoutRequest.complete({
        'assets': [
          {'currency': 'usdt', 'walletBalance': '999.99000000'}
        ]
      });
      await staleFuture;
      expect(ctrl.accountBalance.value, '0.00');

      // 重新登录新账号：自动触发 initData 重新请求 fundAccount/balances
      pendingLogoutRequest = null;
      final countBeforeRelogin = balanceCallCount;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(balanceCallCount, greaterThan(countBeforeRelogin));
      expect(ctrl.accountBalance.value, '512.80');
    });
  });

  group('账号被挤下线 (401) 与切换新账号 (A -> B) 隔离回归测试', () {
    tearDown(() {
      MSXUserInfoCase().setUserInfoCase = null;
      MSXRequest().userInfo = null;
      Get.reset();
    });

    testWidgets(
      'MSXGlobalTransferPayeeKycPage: A 账号填写收款人信息期间被挤下线并切换 B 账号后，立即清空 A 账号残留表单、拦截串号提交并在登录页关闭后退回上级页',
      (tester) async {
        // 1. 模拟 A 账号登录态进入收款人 KYC 页面并填写表单与证件照
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');

        final mockRepo = MockGlobalTransferRepository();
        Map<String, dynamic>? submittedReceiverPayload;
        mockRepo.onAddReceiver = (data) async {
          submittedReceiverPayload = Map<String, dynamic>.from(data);
          return {'code': 0, 'msg': 'success'};
        };
        mockRepo.onUpsertReceiver = (data) async {
          submittedReceiverPayload = Map<String, dynamic>.from(data);
          return {'code': 0, 'msg': 'success'};
        };
        mockRepo.onGetFieldParams = ([_]) async => {
              'fieldParams': [
                {
                  'fieldName': 'receiverBankAccountNumber',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                },
                {
                  'fieldName': 'receiverBankName',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                },
                {
                  'fieldName': 'receiverFirstName',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                },
                {
                  'fieldName': 'receiverLastName',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                },
                {
                  'fieldName': 'receiverIdType',
                  'fieldUserType': 'receiver',
                  'fieldType': 'select',
                  'required': true,
                  'selectValues': [
                    {'valueId': '1', 'value': 'Passport'},
                  ],
                },
              ],
            };

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: MSXGlobalTransferPayeeKycPage(
              repository: mockRepo,
              arguments: const {
                'payoutCurrency': 'AUD',
                'payee': {
                  'id': 888,
                  'receiverBankAccountNumber': '6222000011112222',
                  'receiverBankName': 'ANZ Bank',
                  'receiverFirstName': 'Alice',
                  'receiverLastName': 'AccountA',
                  'receiverIdType': '1',
                  'cardPassportUrl': 'https://s3.example.com/a_passport.jpg',
                  'cardPersonUrl': 'https://s3.example.com/a_person.jpg',
                },
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('6222000011112222'), findsOneWidget);
        expect(find.text('Alice'), findsOneWidget);
        expect(find.text('AccountA'), findsOneWidget);

        // A 账号点击下一步进入步骤 2（照片上传页）
        await tester.tap(find.text('下一步'));
        await tester.pumpAndSettle();

        // 2. 模拟 A 账号被其他设备挤下线（401 清空 MSXUserInfoCase 与 MSXRequest，且尚未派发登录事件前尝试提交）
        MSXUserInfoCase().setUserInfoCase = null;
        MSXRequest().userInfo = null;

        await tester.tap(find.text('提交'));
        await tester.pumpAndSettle();

        // 验证：跨会话提交被严格拦截，绝不会把 A 账号的收款人信息提交到后端，且表单与步骤已被重置回步骤 1 空状态
        expect(submittedReceiverPayload, isNull);
        expect(find.text('6222000011112222'), findsNothing);
        expect(find.text('Alice'), findsNothing);
        expect(find.text('AccountA'), findsNothing);

        // 3. 验证路由栈场景：当 A 账号在收款人 KYC 页被 401 顶号压入 /login 页，切换 B 账号登录成功后关闭 /login 页时，
        // 历史 KYC 页面自动清空并退回上级页面，B 账号再次进入收款人页面时为全新空白表单
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');

        final navKey = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navKey,
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const Key('open_payee_kyc_btn'),
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<void>(
                          builder: (_) => MSXGlobalTransferPayeeKycPage(
                            repository: mockRepo,
                            arguments: const {'payoutCurrency': 'AUD'},
                          ),
                        ),
                      );
                    },
                    child: const Text('打开收款人KYC'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // A 账号打开收款人 KYC 页面并填入信息
        await tester.tap(find.byKey(const Key('open_payee_kyc_btn')));
        await tester.pumpAndSettle();

        final textFields = find.byType(TextFormField);
        await tester.enterText(textFields.at(0), '999988887777');
        await tester.enterText(textFields.at(1), 'Commonwealth Bank');
        await tester.enterText(textFields.at(2), 'AccountAFirstName');
        await tester.pump();
        expect(find.text('AccountAFirstName'), findsOneWidget);

        // 模拟 401 挤下线：清空 A 账号并在栈顶压入模拟登录页 `/login`
        MSXUserInfoCase().setUserInfoCase = null;
        MSXRequest().userInfo = null;
        navKey.currentState!.push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/login'),
            builder: (_) => const Scaffold(body: Center(child: Text('模拟登录页'))),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('模拟登录页'), findsOneWidget);

        // 模拟 B 账号在登录页完成登录：写入 B 账号信息、派发 MSXUserInfoUpdateEvent 与 MSXUserLoginStatusEvent，随后 loginPop 关闭登录页
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 20002, token: 'token_account_b');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 20002, token: 'token_account_b');
        eventBus.fire(MSXUserInfoUpdateEvent(accessToken: 'token_account_b'));
        eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
        await tester.pump();

        // 关闭栈顶登录页
        navKey.currentState!.pop();
        await tester.pumpAndSettle();

        // 验证：A 账号残留的 KYC 页面已在登录页弹出后自动退回上级页
        expect(find.byKey(const Key('open_payee_kyc_btn')), findsOneWidget);

        // B 账号再次点击进入收款人 KYC 页面时，页面完全空白，绝无 A 账号填写的残留数据
        await tester.tap(find.byKey(const Key('open_payee_kyc_btn')));
        await tester.pumpAndSettle();
        expect(find.text('999988887777'), findsNothing);
        expect(find.text('Commonwealth Bank'), findsNothing);
        expect(find.text('AccountAFirstName'), findsNothing);
      },
    );

    testWidgets(
      'MSXGlobalTransferPayerKycPage & MSXGlobalTransferCompliancePage & MSXTransferTradeWidget: 切换账号后清空付款人/合规表单与转账金额输入框',
      (tester) async {
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 10001, token: 'token_account_a');

        final mockRepo = MockGlobalTransferRepository();
        Map<String, dynamic>? submittedPayerPayload;
        Map<String, dynamic>? submittedRfiPayload;
        mockRepo.onUpsertSender = (data) async {
          submittedPayerPayload = Map<String, dynamic>.from(data);
          return {'code': 0};
        };
        mockRepo.onSubmitRfi = (data) async {
          submittedRfiPayload = Map<String, dynamic>.from(data);
          return {'code': 0};
        };
        mockRepo.onGetFieldParams = ([_]) async => {
              'fieldParams': [
                {
                  'fieldName': 'senderFirstName',
                  'fieldUserType': 'sender',
                  'fieldType': 'text',
                  'required': true,
                },
              ],
            };

        // 1. 验证付款人 KYC 页面在账号切换后立即清空 A 账号回显与录入内容
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: MSXGlobalTransferPayerKycPage(
              repository: mockRepo,
              arguments: const {
                'payoutCurrency': 'AUD',
                'payer': {
                  'id': 777,
                  'senderFirstName': 'PayerAccountA',
                  'cardPassportUrl': 'https://s3.example.com/payer_a.jpg',
                  'cardPersonUrl': 'https://s3.example.com/payer_a_person.jpg',
                },
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('PayerAccountA'), findsOneWidget);

        // 切换至 B 账号
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 20002, token: 'token_account_b');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 20002, token: 'token_account_b');
        eventBus.fire(MSXUserInfoUpdateEvent(accessToken: 'token_account_b'));
        await tester.pumpAndSettle();

        expect(find.text('PayerAccountA'), findsNothing);
        expect(submittedPayerPayload, isNull);

        // 2. 验证合规补充材料页面 (RFI) 在账号切换后立即清空 A 账号的 orderNo 与补充项，阻止跨账号提交
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: MSXGlobalTransferCompliancePage(
              repository: mockRepo,
              arguments: const {
                'orderNo': 'ORD_ACCOUNT_A_001',
                'rfiInfos': [
                  {
                    'rfiId': 'rfi_1',
                    'customerType': 'sender',
                    'rfiFieldInfo': {
                      'fieldName': 'sourceOfIncome',
                      'fieldTitle': '收入来源说明',
                      'fieldType': 'input',
                      'required': true,
                      'sorting': 1,
                    },
                  },
                ],
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'A账号工资流水');
        await tester.pump();
        expect(find.text('A账号工资流水'), findsOneWidget);

        // 模拟被挤下线或切换至 C 账号
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(userId: 30003, token: 'token_account_c');
        MSXRequest().userInfo =
            MSXUserInfoModel(userId: 30003, token: 'token_account_c');
        eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
        await tester.pumpAndSettle();

        expect(find.text('A账号工资流水'), findsNothing);
        expect(submittedRfiPayload, isNull);

        // 3. 验证 MSXTransferTradeWidget 在账号切换或 401 重置控制器时同步清空发送与接收金额输入框文本
        final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
        ctrl.selectedCurrency.value = {
          'payoutCurrency': 'AUD',
          'exchangeRate': '1.500',
          'feeRate': '1.0',
          'fixedFee': '1.00',
          'minQuota': '10',
          'maxQuota': '5000',
        };
        final sendCtrl = TextEditingController();
        final receiveCtrl = TextEditingController();
        addTearDown(() {
          sendCtrl.dispose();
          receiveCtrl.dispose();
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
                  sendController: sendCtrl,
                  receiveController: receiveCtrl,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('transfer_send_input')),
          '200.00',
        );
        await tester.pump();
        expect(sendCtrl.text, '200.00');
        expect(receiveCtrl.text, '300');

        // 触发登录态切换重置，验证输入框控制器文本同步清空
        eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
        await tester.pumpAndSettle();
        expect(ctrl.sendNumber.value, isEmpty);
        expect(ctrl.receiveNumber.value, isEmpty);
        expect(sendCtrl.text, isEmpty);
        expect(receiveCtrl.text, isEmpty);
      },
    );
  });
}
