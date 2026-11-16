import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_purpose_step_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_transfer_trade_widget.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_result_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_pagination_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'support/msx_global_transfer_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.put(
      MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
    );
  });

  group('全球速汇最后一步双结果页（转账记录已生成 & 转账详情）与回退第一步测试', () {
    testWidgets('第一页（转账记录已生成）与第二页（转账详情）UI还原、同款成功Icon、详情跳转及“我知道了”回退第一步测试',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.transactionDetailResponse = {
        'merchantOrderNo': 'TXN202507040001',
        'senderName': 'Kong Xin',
        'receiverName': 'Liam Tremblay',
        'receiverBankAccountNumber': '5392187645239017',
        'receiverBankName': 'JPMorgan Chase Bank',
        'sendAmount': '100',
        'sendCurrency': 'USD',
        'transferAmount': '140',
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.4',
        'fee': '6',
        'status': 'processing',
        'purposeOfRemittance': '2',
        'createTime': '2025-07-04 16:08:52',
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      testCtrl.goToStep(4);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferResultPage(
            merchantOrderNo: 'TXN202507040001',
            repository: mockRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证第一页（速汇转账记录已生成.png）顶部 3 步流程指示器全部为已完成对勾状态
      expect(find.text('全球速汇'), findsOneWidget);
      expect(find.text('币种汇率'), findsOneWidget);
      expect(find.text('汇款信息'), findsOneWidget);
      expect(find.text('生成转账记录'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNWidgets(3));

      // 2. 验证处理中图标使用 assets/images/xcard/pending.svg
      bool hasPendingSvg = false;
      for (final element in tester.elementList(find.byType(SvgPicture))) {
        final svg = element.widget as SvgPicture;
        final loader = svg.bytesLoader;
        if (loader is SvgAssetLoader &&
            loader.assetName.contains('assets/images/xcard/pending.svg')) {
          hasPendingSvg = true;
        }
      }
      expect(hasPendingSvg, isTrue);

      // 3. 验证第一页标题、副标题与汇款摘要卡片全部内容
      expect(find.text('转账记录已生成'), findsOneWidget);
      expect(find.text('汇款正在处理中，\n可在转账记录中查看最新状态。'), findsOneWidget);
      expect(find.text('汇款摘要'), findsOneWidget);
      expect(find.text('汇款金额'), findsOneWidget);
      expect(find.text('100 USD'), findsOneWidget);
      expect(find.text('预计到账金额'), findsOneWidget);
      expect(find.text('140 AUD'), findsOneWidget);
      expect(find.text('交易汇率'), findsOneWidget);
      expect(find.text('1 USD = 1.4 AUD'), findsOneWidget);
      expect(find.text('手续费'), findsOneWidget);
      expect(find.text('6 USD'), findsOneWidget);
      expect(find.text('状态'), findsOneWidget);
      expect(find.text('处理中'), findsOneWidget);
      expect(find.text('金额、汇率及手续费均为示例，实际以报价为准。'), findsOneWidget);
      expect(find.text('查看本次转账详情'), findsOneWidget);
      expect(find.text('返回全球速汇'), findsOneWidget);
      expect(find.text('查看转账记录'), findsOneWidget);

      // 4. 点击“查看本次转账详情”按钮跳转到第二页（速汇汇款处理APP.png）
      final viewDetailBtn =
          find.byKey(const Key('view_this_transfer_detail_btn'));
      await tester.ensureVisible(viewDetailBtn);
      await tester.pumpAndSettle();
      await tester.tap(viewDetailBtn);
      await tester.pumpAndSettle();

      expect(find.byType(MSXGlobalTransferDetailPage), findsOneWidget);
      expect(find.text('转账详情'), findsOneWidget);
      expect(find.text('处理中'), findsOneWidget);
      expect(find.text('汇款处理中，请耐心等待'), findsOneWidget);

      // 验证第二页同样使用 assets/images/xcard/pending.svg 处理中图标
      bool detailHasPendingSvg = false;
      for (final element in tester.elementList(find.byType(SvgPicture))) {
        final svg = element.widget as SvgPicture;
        final loader = svg.bytesLoader;
        if (loader is SvgAssetLoader &&
            loader.assetName.contains('assets/images/xcard/pending.svg')) {
          detailHasPendingSvg = true;
        }
      }
      expect(detailHasPendingSvg, isTrue);

      // 验证第二页 11 项平铺交易明细
      expect(find.text('付款人'), findsOneWidget);
      expect(find.text('Kong Xin'), findsOneWidget);
      expect(find.text('收款人'), findsOneWidget);
      expect(find.text('Liam Tremblay'), findsOneWidget);
      expect(find.text('收款人账号'), findsOneWidget);
      expect(find.text('5392-1876-4523-9017'), findsOneWidget);
      expect(find.text('收款银行'), findsOneWidget);
      expect(find.text('JPMorgan Chase Bank'), findsOneWidget);
      expect(find.text('1 USD = 1.4 AUD'), findsOneWidget);
      expect(find.text('交易参考号'), findsOneWidget);
      expect(find.text('TXN202507040001'), findsOneWidget);
      expect(find.byKey(const Key('copy_reference_no_btn')), findsOneWidget);
      expect(find.text('汇款用途'), findsOneWidget);
      expect(find.text('生活费用'), findsOneWidget);
      expect(find.text('交易日期'), findsOneWidget);
      expect(find.text('2025-07-04 16:08:52'), findsOneWidget);
      expect(find.text('我知道了'), findsOneWidget);

      // 5. 点击第二页底部的“我知道了”按钮，重置步骤并回到全球速汇第一步页面
      await tester.tap(find.byKey(const Key('detail_know_it_btn')));
      await tester.pumpAndSettle();

      expect(testCtrl.currentStep.value, 1);
      expect(find.byType(MSXGlobalTransferPage), findsOneWidget);
      expect(find.byType(MSXTransferTradeWidget), findsOneWidget);
    });

    testWidgets('第一页点击“返回全球速汇”与“查看转账记录”按钮均重置并回到全球速汇第一步页面', (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));

      // 场景 A：点击“返回全球速汇”
      testCtrl.goToStep(4);
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          locale: const Locale('zh'),
          home: MSXGlobalTransferResultPage(
            merchantOrderNo: 'TXN001',
            repository: mockRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('back_to_global_transfer_btn')));
      await tester.pumpAndSettle();

      expect(testCtrl.currentStep.value, 1);
      expect(find.byType(MSXGlobalTransferPage), findsOneWidget);

      // 场景 B：点击“查看转账记录”
      testCtrl.goToStep(4);
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          locale: const Locale('zh'),
          home: MSXGlobalTransferResultPage(
            merchantOrderNo: 'TXN002',
            repository: mockRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('view_transfer_history_btn')));
      await tester.pumpAndSettle();

      expect(testCtrl.currentStep.value, 1);
      expect(testCtrl.activeTabIndex.value, 0);
      expect(find.byType(MSXGlobalTransferPage), findsOneWidget);
    });
  });

  group('MSXGlobalTransferController & Strings - 边界、竞态与契约修复回归测试', () {
    tearDown(() => MSXAppInfoManager().appInfo = null);

    test('fetchHistory 异常时不误置 hasMoreHistory=false，重试可正常恢复分页', () async {
      final mockRepo = MockGlobalTransferRepository();
      bool shouldFail = true;
      mockRepo.onGetTransactionList = (params) async {
        if (shouldFail) throw Exception('network timeout');
        return {
          'records': [
            {'merchantOrderNo': 'ORD_1001', 'sendAmount': '50.00'}
          ]
        };
      };
      final ctrl = MSXGlobalTransferController(repository: mockRepo);
      await ctrl.fetchHistory(refresh: false);
      expect(ctrl.historyLoadError.value, isTrue);
      expect(ctrl.hasMoreHistory.value, isTrue);

      shouldFail = false;
      await ctrl.fetchHistory(refresh: false);
      expect(ctrl.historyLoadError.value, isFalse);
      expect(ctrl.historyList.length, 1);
    });
  });

  group('全球速汇底部三栏 Tab 列表分页参数对齐 Web 端与 MSXPaginationWidget 交互测试', () {
    late MockGlobalTransferRepository mockRepo;
    late MSXGlobalTransferController testCtrl;

    setUp(() {
      Get.reset();
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh');
      mockRepo = MockGlobalTransferRepository();
      testCtrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
    });

    // 验证转账记录 Tab 分页参数对齐 Web TransferHistory.jsx（pageNum + pageSize: 5），支持按 total 计算总页数与翻页替换
    test(
        '转账记录列表默认按 pageNum=1, pageSize=5 请求，解析 total 并支持 loadHistoryPage 翻页与边界拦截',
        () async {
      mockRepo.onGetTransactionList = (params) async {
        final page = params['pageNum'] as int? ?? 1;
        return {
          'total': 12,
          'records': [
            {
              'merchantOrderNo': 'ORD_P${page}_1',
              'transactionNumber': 'TX_P${page}_1',
              'sendAmount': '100.00',
              'sendCurrency': 'USD',
              'payoutAmount': '720.00',
              'payoutCurrency': 'CNY',
              'status': 'completed',
            },
          ],
        };
      };

      await testCtrl.fetchHistory(refresh: true);

      expect(
        mockRepo.lastTransactionListParams,
        equals({'pageNum': 1, 'pageSize': 5}),
      );
      expect(testCtrl.historyCurrentPage.value, 1);
      expect(testCtrl.historyTotalCount.value, 12);
      // ceil(12 / 5) = 3 页
      expect(testCtrl.historyTotalPages.value, 3);
      expect(testCtrl.historyList.length, 1);
      expect(testCtrl.historyList.first['merchantOrderNo'], 'ORD_P1_1');

      // 翻到第 2 页：请求 pageNum=2, pageSize=5，并替换当前页列表数据
      await testCtrl.loadHistoryPage(2);
      expect(
        mockRepo.lastTransactionListParams,
        equals({'pageNum': 2, 'pageSize': 5}),
      );
      expect(testCtrl.historyCurrentPage.value, 2);
      expect(testCtrl.historyList.first['merchantOrderNo'], 'ORD_P2_1');

      // 边界与重复页码拦截：越界页码（0、4）或重复当前页（2）不发起请求
      mockRepo.lastTransactionListParams = null;
      await testCtrl.loadHistoryPage(0);
      await testCtrl.loadHistoryPage(4);
      await testCtrl.loadHistoryPage(2);
      expect(mockRepo.lastTransactionListParams, isNull);
    });

    // 验证付款人/收款人底部 Tab 全量分页（pageSize: 5）与步骤内按币种过滤请求（pageSize: 100）互不干扰
    test(
        '付款人与收款人底部 Tab 使用 pageNum + pageSize=5 分页，且不与步骤内 filterByCurrency=true (pageSize=100) 互相污染',
        () async {
      testCtrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      mockRepo.onGetSenders = (params) async {
        final page = params?['pageNum'] as int? ?? 1;
        if (params?['payoutCurrency'] != null) {
          return {
            'total': 1,
            'records': [
              {'id': 901, 'status': 'pass_audit', 'senderName': 'StepPayer'}
            ],
          };
        }
        return {
          'total': 7,
          'records': [
            {
              'id': page * 10 + 1,
              'status': 'pass_audit',
              'senderName': 'PayerP$page'
            }
          ],
        };
      };
      mockRepo.onGetReceivers = (params) async {
        final page = params?['pageNum'] as int? ?? 1;
        if (params?['payoutCurrency'] != null) {
          return {
            'total': 1,
            'records': [
              {'id': 902, 'status': 'pass_audit', 'receiverName': 'StepPayee'}
            ],
          };
        }
        return {
          'total': 11,
          'records': [
            {
              'id': page * 100 + 1,
              'status': 'pass_audit',
              'receiverName': 'PayeeP$page',
            }
          ],
        };
      };

      // 1. 底部 Tab 全量拉取第 1 页（filterByCurrency: false）
      await testCtrl.fetchPayers(refresh: true, filterByCurrency: false);
      expect(
        mockRepo.lastSendersParams,
        equals({'pageNum': 1, 'pageSize': 5}),
      );
      expect(testCtrl.payerCurrentPage.value, 1);
      expect(testCtrl.payerTotalCount.value, 7);
      expect(testCtrl.payerTotalPages.value, 2);
      expect(testCtrl.allPayerList.first['senderName'], 'PayerP1');

      await testCtrl.fetchPayees(refresh: true, filterByCurrency: false);
      expect(
        mockRepo.lastReceiversParams,
        equals({'pageNum': 1, 'pageSize': 5}),
      );
      expect(testCtrl.payeeCurrentPage.value, 1);
      expect(testCtrl.payeeTotalCount.value, 11);
      expect(testCtrl.payeeTotalPages.value, 3);
      expect(testCtrl.allPayeeList.first['receiverName'], 'PayeeP1');

      // 2. 翻页至第 2 页
      await testCtrl.loadPayerPage(2);
      expect(
        mockRepo.lastSendersParams,
        equals({'pageNum': 2, 'pageSize': 5}),
      );
      expect(testCtrl.payerCurrentPage.value, 2);
      expect(testCtrl.allPayerList.first['senderName'], 'PayerP2');

      await testCtrl.loadPayeePage(2);
      expect(
        mockRepo.lastReceiversParams,
        equals({'pageNum': 2, 'pageSize': 5}),
      );
      expect(testCtrl.payeeCurrentPage.value, 2);
      expect(testCtrl.allPayeeList.first['receiverName'], 'PayeeP2');

      // 3. 步骤内按币种拉取（filterByCurrency: true）仍传 pageSize: 100 + payoutCurrency，且不重置底部 Tab 页码
      await testCtrl.fetchPayers(filterByCurrency: true);
      expect(
        mockRepo.lastSendersParams,
        equals({'pageNum': 1, 'pageSize': 100, 'payoutCurrency': 'AUD'}),
      );
      expect(testCtrl.payerCurrentPage.value, 2);
      expect(testCtrl.payerTotalPages.value, 2);
      expect(testCtrl.allPayerList.first['senderName'], 'PayerP2');

      await testCtrl.fetchPayees(filterByCurrency: true);
      expect(
        mockRepo.lastReceiversParams,
        equals({'pageNum': 1, 'pageSize': 100, 'payoutCurrency': 'AUD'}),
      );
      expect(testCtrl.payeeCurrentPage.value, 2);
      expect(testCtrl.payeeTotalPages.value, 3);
      expect(testCtrl.allPayeeList.first['receiverName'], 'PayeeP2');

      // 4. 退出登录 resetUserState 重置全部分页状态
      testCtrl.resetUserState();
      expect(testCtrl.historyCurrentPage.value, 1);
      expect(testCtrl.historyTotalPages.value, 1);
      expect(testCtrl.payerCurrentPage.value, 1);
      expect(testCtrl.payerTotalPages.value, 1);
      expect(testCtrl.payeeCurrentPage.value, 1);
      expect(testCtrl.payeeTotalPages.value, 1);
    });

    // 验证底部三个 Tab 均渲染与 XCard 相同的 MSXPaginationWidget，且点击页码可切换各 Tab 列表内容
    testWidgets(
        'MSXGlobalTabsViewWidget 三个 Tab 底部均展示 MSXPaginationWidget 并支持点击页码切换数据',
        (tester) async {
      mockRepo.onGetTransactionList = (params) async {
        final page = params['pageNum'] as int? ?? 1;
        return {
          'total': 6,
          'records': [
            {
              'merchantOrderNo': 'ORD_TAB_P$page',
              'transactionNumber': 'TX_TAB_P$page',
              'sendAmount': page == 1 ? '100.00' : '200.00',
              'sendCurrency': 'USD',
              'payoutAmount': page == 1 ? '720.00' : '1440.00',
              'payoutCurrency': 'CNY',
              'status': 'completed',
              'createTime': '2026-04-08 12:00:00',
            },
          ],
        };
      };
      mockRepo.onGetSenders = (params) async {
        final page = params?['pageNum'] as int? ?? 1;
        return {
          'total': 6,
          'records': [
            {
              'id': 100 + page,
              'status': 'pass_audit',
              'extData': {
                'senderFirstName': page == 1 ? 'Alice' : 'Charlie',
                'senderLastName': 'Payer',
                'senderCurrency': 'USD',
              },
            },
          ],
        };
      };
      mockRepo.onGetReceivers = (params) async {
        final page = params?['pageNum'] as int? ?? 1;
        return {
          'total': 6,
          'records': [
            {
              'id': 200 + page,
              'status': 'pass_audit',
              'extData': {
                'receiverFirstName': page == 1 ? 'Bob' : 'David',
                'receiverLastName': 'Payee',
                'receiverCurrency': 'CNY',
              },
            },
          ],
        };
      };

      await testCtrl.fetchHistory(refresh: true);
      await testCtrl.fetchPayers(refresh: true, filterByCurrency: false);
      await testCtrl.fetchPayees(refresh: true, filterByCurrency: false);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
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

      // 1. Tab 0（转账记录）：渲染 MSXPaginationWidget，点击页码 "2" 切换至第 2 页数据
      expect(find.byType(MSXPaginationWidget), findsOneWidget);
      expect(find.text('100.00 USD'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(testCtrl.historyCurrentPage.value, 2);
      expect(find.text('200.00 USD'), findsOneWidget);

      // 2. 切换至 Tab 1（付款人列表）：渲染 MSXPaginationWidget，点击页码 "2" 切换至第 2 页付款人
      await tester.tap(find.text('付款人列表'));
      await tester.pumpAndSettle();
      expect(find.byType(MSXPaginationWidget), findsOneWidget);
      expect(find.text('Alice Payer'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(testCtrl.payerCurrentPage.value, 2);
      expect(find.text('Charlie Payer'), findsOneWidget);

      // 3. 切换至 Tab 2（收款人列表）：渲染 MSXPaginationWidget，点击页码 "2" 切换至第 2 页收款人
      await tester.tap(find.text('收款人列表'));
      await tester.pumpAndSettle();
      expect(find.byType(MSXPaginationWidget), findsOneWidget);
      expect(find.text('Bob Payee'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(testCtrl.payeeCurrentPage.value, 2);
      expect(find.text('David Payee'), findsOneWidget);

      // 4. 回归验证：当 NestedScrollView 未吸顶时剩余可视高度小于 80px（如 h=76.8）时，三个 Tab 均不会发生 RenderFlex 底部溢出
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          home: Scaffold(
            body: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  MSXGlobalTabsWidget(),
                  SizedBox(
                    width: 402.0,
                    height: 76.8,
                    child: MSXGlobalTabsViewWidget(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('付款人列表'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('收款人列表'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    // 验证全球速汇转账记录列表项对齐 Web TransferHistory.jsx：
    // 1. 状态胶囊区分交易失败/已拒绝/银行支付中/交易成功/处理中；
    // 2. 转账失败或已拒绝且 error 非空时在交易日期下方展示红色“错误信息”及原因，空白时不展示；
    // 3. 失败/拒绝/成功状态即使携带 rfiInfos 也不展示顶部合规资料补充提示条；
    // 4. 补齐手续费行、汇率正向 3 位小数截断、参考号复制按钮及用途缺失兜底 '--'。
    testWidgets(
        'MSXGlobalTabsViewWidget 转账记录列表项对齐 Web 状态文案、失败错误信息行、合规横幅过滤及手续费汇率要素',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.transactionListResponse = {
        'records': [
          {
            'merchantOrderNo': 'ORD_FAILED_001',
            'sendAmount': '1200',
            'sendCurrency': 'USD',
            'transferAmount': '1650',
            'payoutCurrency': 'CAD',
            'exchangeRate': '1.37589',
            'fee': '12.5',
            'status': 'failed',
            'createTime': 1751616532000,
            'error': 'Bank account name mismatch with beneficiary record',
            'rfiInfos': [
              {'rfiId': 10, 'status': 'pending_check'}
            ],
          },
          {
            'merchantOrderNo': 'ORD_REJECTED_002',
            'sendAmount': '800',
            'sendCurrency': 'USD',
            'transferAmount': '1100',
            'payoutCurrency': 'AUD',
            'exchangeRate': '1.375',
            'status': 'rejected',
            'error': 'Compliance audit rejected',
            'rfiInfos': [
              {'rfiId': 11, 'status': 'rejected'}
            ],
          },
          {
            'merchantOrderNo': 'ORD_SUCCESS_003',
            'sendAmount': '500',
            'sendCurrency': 'USD',
            'transferAmount': '680',
            'payoutCurrency': 'CAD',
            'status': 'success',
            'error': '   ',
          },
        ],
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.fetchHistory(refresh: true);

      // 构造带中英文国际化委托的三页签测试宿主以验证转账记录卡片渲染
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

      // 1. 验证第一条 failed 记录：状态为“交易失败”，不展示 RFI 横幅，展示手续费、3 位截断汇率、复制按钮与红色错误信息
      expect(find.text('交易失败'), findsOneWidget);
      expect(
        find.byKey(const Key('history_rfi_banner_ORD_FAILED_001')),
        findsNothing,
      );
      expect(find.text('1 USD = 1.375 CAD'), findsOneWidget);
      expect(find.text('手续费'), findsAtLeastNWidgets(1));
      expect(find.text('12.5 USD'), findsOneWidget);
      expect(
        find.byKey(const Key('history_copy_ref_ORD_FAILED_001')),
        findsOneWidget,
      );
      expect(find.text('生活费用'), findsNothing);
      expect(find.text('错误信息'), findsAtLeastNWidgets(1));
      final errorValueFinder = find.text(
        'Bank account name mismatch with beneficiary record',
      );
      expect(errorValueFinder, findsOneWidget);
      final errorValueWidget = tester.widget<Text>(errorValueFinder);
      expect(errorValueWidget.style?.color, const Color(0xFFEF4444));

      // 2. 向下滚动列表验证第二条 rejected 记录与第三条 success 记录
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text('已拒绝'), findsOneWidget);
      expect(
        find.byKey(const Key('history_rfi_banner_ORD_REJECTED_002')),
        findsNothing,
      );
      expect(find.text('Compliance audit rejected'), findsOneWidget);
      expect(find.text('交易成功'), findsOneWidget);
    });

    testWidgets(
        'MSXGlobalTransferGoogleVerifySheet 输入6位谷歌验证码点击确认后在屏幕正中间展示通用 MSXLogoLoadingIndicator 加载效果',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      Get.put(MSXGlobalTransferController(repository: mockRepo));

      final confirmCompleter = Completer<void>();
      final sheetKey = GlobalKey<MSXGlobalTransferGoogleVerifySheetState>();

      late BuildContext hostContext;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Builder(
              builder: (ctx) {
                hostContext = ctx;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      showGlobalTransferGoogleVerifySheet(
        hostContext,
        sheetKey: sheetKey,
        isGoogleBound: true,
        repository: mockRepo,
        onConfirm: (_) => confirmCompleter.future,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);

      sheetKey.currentState!.fillCode('123456');
      await tester.pump();

      await tester.tap(find.byKey(const Key('google_2fa_confirm_btn')));
      await tester.pump();

      expect(
        find.byKey(const Key('google_2fa_submitting_loading')),
        findsOneWidget,
      );
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(
        tester.getCenter(find.byType(MSXLogoLoadingIndicator)),
        const Offset(400, 300),
      );

      confirmCompleter.complete();
      await tester.pump();
      await tester.pump();

      expect(
        find.byKey(const Key('google_2fa_submitting_loading')),
        findsNothing,
      );
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    });

    testWidgets(
        'MSXGlobalTransferResultPage 第三步转账成功页汇款摘要卡片及底部按钮浅色/深色双主题动态切换校验',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      Get.put(MSXGlobalTransferController(repository: mockRepo));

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
                    home: MSXGlobalTransferResultPage(
                      merchantOrderNo: '',
                      initialDetail: const {
                        'sendCurrency': 'USD',
                        'payoutCurrency': 'CAD',
                        'sendAmount': '100',
                        'transferAmount': '135',
                        'exchangeRate': '1.35',
                        'fee': '5',
                        'status': 'processing',
                      },
                      repository: mockRepo,
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      void expectResultPageTheme({
        required Color expectedCardBg,
        required Color expectedDetailBtnBg,
        required Color expectedBackBtnBg,
        required Color expectedHistoryBtnBg,
        required Color expectedBgFirst,
      }) {
        final summaryCard = tester.widget<Container>(
          find.byKey(const Key('global_transfer_remittance_summary_card')),
        );
        expect((summaryCard.decoration as BoxDecoration).color, expectedCardBg);

        final detailBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('view_this_transfer_detail_btn')),
        );
        expect(
          detailBtn.style?.backgroundColor?.resolve({}),
          expectedDetailBtnBg,
        );

        final backBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('back_to_global_transfer_btn')),
        );
        expect(backBtn.style?.backgroundColor?.resolve({}), expectedBackBtnBg);

        final historyBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('view_transfer_history_btn')),
        );
        expect(
          historyBtn.style?.backgroundColor?.resolve({}),
          expectedHistoryBtnBg,
        );
        expect(
          historyBtn.style?.foregroundColor?.resolve({}),
          expectedBgFirst,
        );
      }

      expect(Get.isDarkMode, isFalse);
      expectResultPageTheme(
        expectedCardBg: const Color(0xFFF7F8FA),
        expectedDetailBtnBg: const Color(0xFFEDEFF2),
        expectedBackBtnBg: const Color(0xFFF2F4F6),
        expectedHistoryBtnBg: MSXColors.light().textFirst,
        expectedBgFirst: MSXColors.light().bgFirst,
      );

      switchTheme(true);
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectResultPageTheme(
        expectedCardBg: const Color(0xFF1E2026),
        expectedDetailBtnBg: const Color(0xFF2B2E33),
        expectedBackBtnBg: const Color(0xFF2B2E33),
        expectedHistoryBtnBg: MSXColors.dark().textFirst,
        expectedBgFirst: MSXColors.dark().bgFirst,
      );
    });
  });
}
