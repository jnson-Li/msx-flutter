import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_result_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';

/// 隔离真实网络请求的私有测试桩，未显式覆盖的方法由空 postHandler 拦截返回 null
class _FakeGlobalTransferRepository extends MSXGlobalTransferRepository {
  _FakeGlobalTransferRepository()
      : super(postHandler: ({required path, data, headers}) async => null);

  dynamic sendersResponse = {'records': []};
  dynamic receiversResponse = {'records': []};
  dynamic transactionListResponse = {'records': []};
  dynamic transactionDetailResponse;
  bool throwOnDetail = false;

  @override
  Future<dynamic> getClientSenders([Map<String, dynamic>? data]) async =>
      sendersResponse;

  @override
  Future<dynamic> getClientReceivers([Map<String, dynamic>? data]) async =>
      receiversResponse;

  @override
  Future<dynamic> getTransactionList(Map<String, dynamic> data) async =>
      transactionListResponse;

  @override
  Future<dynamic> getTransactionDetail(Map<String, dynamic> data) async {
    if (throwOnDetail) throw Exception('detail_network_error');
    return transactionDetailResponse;
  }
}

/// 构建带中英文委托的测试宿主容器
Widget _buildTestApp(Widget home) => MaterialApp(
      locale: const Locale('zh'),
      supportedLocales: const [Locale('zh'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    );

/// 构建速汇底部三页签测试宿主容器
Widget _buildTabsHost({int initialIndex = 0}) => _buildTestApp(
      Scaffold(
        body: DefaultTabController(
          initialIndex: initialIndex,
          length: 3,
          child: const Column(
            children: [
              MSXGlobalTabsWidget(),
              Expanded(child: MSXGlobalTabsViewWidget()),
            ],
          ),
        ),
      ),
    );

void main() {
  tearDown(Get.reset);

  group('全球速汇展示兜底安全与脱敏回归测试', () {
    test('公共汇率格式化与敏感信息按长度比例脱敏工具覆盖各长度区间及异常边界', () {
      // 1. 汇率统一按 1 sendCurrency = rate payoutCurrency 格式化，非法或缺失返回 --
      expect(
        MSXGlobalTransferController.formatExchangeRate(
          rawRate: '1.36',
          sendCurrency: 'USD',
          payoutCurrency: 'CAD',
        ),
        '1 USD = 1.36 CAD',
      );
      expect(
        MSXGlobalTransferController.formatExchangeRate(
          rawRate: '1.3889',
          sendCurrency: 'USD',
          payoutCurrency: 'CAD',
        ),
        '1 USD = 1.388 CAD',
      );
      expect(
        MSXGlobalTransferController.formatExchangeRate(
          rawRate: null,
          sendCurrency: 'USD',
          payoutCurrency: 'CAD',
        ),
        '--',
      );
      expect(
        MSXGlobalTransferController.formatExchangeRate(
          rawRate: '0',
          sendCurrency: 'USD',
          payoutCurrency: 'CAD',
        ),
        '--',
      );
      expect(
        MSXGlobalTransferController.formatExchangeRate(
          rawRate: '-1.36',
          sendCurrency: 'USD',
          payoutCurrency: 'CAD',
        ),
        '--',
      );

      // 2. 银行账号脱敏：≤10 位短账号、11~12 位账号及长卡号均只暴露末尾必要位，绝不明文返回
      expect(MSXGlobalTransferController.maskBankAccount(''), '--');
      expect(MSXGlobalTransferController.maskBankAccount('--'), '--');
      expect(MSXGlobalTransferController.maskBankAccount('9'), '****');
      expect(MSXGlobalTransferController.maskBankAccount('1234'), '****4');
      expect(MSXGlobalTransferController.maskBankAccount('123456'), '****56');
      expect(
          MSXGlobalTransferController.maskBankAccount('87654321'), '****4321');
      expect(MSXGlobalTransferController.maskBankAccount('6222029999'),
          '****9999');
      expect(MSXGlobalTransferController.maskBankAccount('123456789012'),
          '****9012');
      expect(MSXGlobalTransferController.maskBankAccount('1234-5678-9012-34'),
          '****1234');
      expect(MSXGlobalTransferController.maskBankAccount('6222021234567890'),
          '****7890');

      // 3. 证件号码脱敏：5~8 位短证件号仅保留首尾各 1 位，9~12 位保留首尾各 2 位，>12 位保留首尾各 3 位
      expect(MSXGlobalTransferController.maskIdNumber(''), '--');
      expect(MSXGlobalTransferController.maskIdNumber('AB'), '****');
      expect(MSXGlobalTransferController.maskIdNumber('A123'), '****3');
      expect(MSXGlobalTransferController.maskIdNumber('HK1234'), 'H****4');
      expect(MSXGlobalTransferController.maskIdNumber('P1234567'), 'P****7');
      expect(MSXGlobalTransferController.maskIdNumber('E12345678'), 'E1****78');
      expect(MSXGlobalTransferController.maskIdNumber('110101199001011234'),
          '110****234');
    });

    testWidgets(
        '汇款记录列表、结果页摘要卡片与转账详情页三处共用同一汇率方向（1 send = rate payout），数值互相印证',
        (tester) async {
      // 500 USD * 1.36 = 680 CAD，验证列表、结果页与详情页三处均展示 '1 USD = 1.36 CAD'
      final fakeRepo = _FakeGlobalTransferRepository()
        ..transactionListResponse = {
          'records': [
            {
              'merchantOrderNo': 'ORD_NO_RATE',
              'sendAmount': '500',
              'sendCurrency': 'USD',
              'transferAmount': '680',
              'payoutCurrency': 'CAD',
              'exchangeRate': null,
              'status': 'processing',
            },
            {
              'merchantOrderNo': 'ORD_USD_CAD_500',
              'sendAmount': '500',
              'sendCurrency': 'USD',
              'transferAmount': '680',
              'payoutCurrency': 'CAD',
              'exchangeRate': '1.36',
              'status': 'completed',
            },
            {
              'merchantOrderNo': 'ORD_WITH_RATE',
              'sendAmount': '200',
              'sendCurrency': 'USD',
              'transferAmount': '277.78',
              'payoutCurrency': 'CAD',
              'exchangeRate': '1.3889',
              'status': 'completed',
            },
          ],
        }
        ..transactionDetailResponse = {
          'merchantOrderNo': 'ORD_USD_CAD_500',
          'sendAmount': '500',
          'sendCurrency': 'USD',
          'transferAmount': '680',
          'payoutCurrency': 'CAD',
          'exchangeRate': '1.36',
          'fee': '5.00',
          'status': 'completed',
        };
      await Get.put(MSXGlobalTransferController(repository: fakeRepo))
          .fetchHistory(refresh: true);
      await tester.pumpWidget(_buildTabsHost());
      await tester.pumpAndSettle();

      // 1. 汇款历史列表校验（滚动列表覆盖全部卡片）
      expect(find.textContaining('null'), findsNothing);
      expect(find.text('1 USD = 1.36 CAD'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(find.text('1 USD = 1.388 CAD'), findsOneWidget);
      expect(find.textContaining('1 CAD = USD'), findsNothing);

      // 2. 汇款结果页摘要卡片校验
      await tester.pumpWidget(_buildTestApp(MSXGlobalTransferResultPage(
        merchantOrderNo: 'ORD_USD_CAD_500',
        repository: fakeRepo,
      )));
      await tester.pumpAndSettle();

      expect(find.text('500 USD'), findsOneWidget);
      expect(find.text('680 CAD'), findsOneWidget);
      expect(find.text('1 USD = 1.36 CAD'), findsOneWidget);

      // 3. 跳转转账详情页校验：方向与结果页及列表完全一致，不取倒数
      final detailBtn = find.byKey(const Key('view_this_transfer_detail_btn'));
      await tester.ensureVisible(detailBtn);
      await tester.pumpAndSettle();
      await tester.tap(detailBtn);
      await tester.pumpAndSettle();

      expect(find.byType(MSXGlobalTransferDetailPage), findsOneWidget);
      expect(find.text('1 USD = 1.36 CAD'), findsOneWidget);
      expect(find.textContaining('1 CAD = USD'), findsNothing);
    });

    testWidgets(
        '付款人与收款人列表及详情弹窗对 ≤10 位短银行账号、长账号与短/长证件号码均执行脱敏展示，不暴露完整明文',
        (tester) async {
      final fakeRepo = _FakeGlobalTransferRepository()
        ..sendersResponse = {
          'records': [
            {
              'id': 11,
              'status': 'pass_audit',
              'extData': {
                'senderFirstName': 'Alice',
                'senderLastName': 'Wang',
                'senderCurrency': 'USD',
                'senderBankName': 'Citibank',
                // 8 位短银行账号（≤10 位）与 7 位短证件号（5~8 位）
                'senderBankAccountNumber': '87654321',
                'senderIdType': '1',
                'senderIdNumber': 'P123456',
              },
            },
          ],
        }
        ..receiversResponse = {
          'records': [
            {
              'id': 22,
              'status': 'pass_audit',
              'extData': {
                'receiverFirstName': 'Tom',
                'receiverLastName': 'Chen',
                'receiverCurrency': 'CAD',
                'receiverBankName': 'RBC',
                // 10 位短银行账号（≤10 位）与 9 位护照号
                'receiverBankAccountNumber': '6222029999',
                'receiverIdType': '2',
                'receiverIdNumber': 'E12345678',
              },
            },
          ],
        };
      final ctrl = Get.put(MSXGlobalTransferController(repository: fakeRepo));
      await ctrl.fetchPayers(filterByCurrency: false);
      await ctrl.fetchPayees(filterByCurrency: false);

      // 唤起付款人详情弹窗，校验列表卡片与弹窗内 8 位短账号及 7 位短证件号均已脱敏
      await tester.pumpWidget(_buildTabsHost(initialIndex: 1));
      await tester.pumpAndSettle();
      expect(find.text('87654321'), findsNothing);
      expect(find.text('****4321'), findsOneWidget);

      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      await tester.drag(
          find.byType(SingleChildScrollView).last, const Offset(0, -350));
      await tester.pumpAndSettle();

      expect(find.text('8765-4321'), findsNothing);
      expect(find.text('87654321'), findsNothing);
      expect(find.text('P123456'), findsNothing);
      expect(find.text('P****6'), findsOneWidget);

      // 关闭付款人弹窗，切换至收款人页签校验 10 位短账号与 9 位护照号脱敏
      Navigator.of(tester.element(find.text('付款人详情'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Tab).at(2));
      await tester.pumpAndSettle();
      expect(find.text('6222029999'), findsNothing);
      expect(find.text('****9999'), findsOneWidget);

      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      await tester.drag(
          find.byType(SingleChildScrollView).last, const Offset(0, -350));
      await tester.pumpAndSettle();

      expect(find.text('6222-0299-99'), findsNothing);
      expect(find.text('6222029999'), findsNothing);
      expect(find.text('E12345678'), findsNothing);
      expect(find.text('E1****78'), findsOneWidget);
    });

    testWidgets('汇款结果页与详情页在无快照且接口异常时展示 --，不回退到演示金额与汇率', (tester) async {
      final fakeRepo = _FakeGlobalTransferRepository()..throwOnDetail = true;
      await tester.pumpWidget(_buildTestApp(MSXGlobalTransferResultPage(
        merchantOrderNo: 'TXN_EMPTY_001',
        repository: fakeRepo,
      )));
      await tester.pumpAndSettle();

      expect(find.text('100 USD'), findsNothing);
      expect(find.text('140 AUD'), findsNothing);
      expect(find.text('1 USD = 1.4 AUD'), findsNothing);
      expect(find.text('6 USD'), findsNothing);
      expect(find.text('--'), findsAtLeastNWidgets(4));

      final detailBtn = find.byKey(const Key('view_this_transfer_detail_btn'));
      await tester.ensureVisible(detailBtn);
      await tester.pumpAndSettle();
      await tester.tap(detailBtn);
      await tester.pumpAndSettle();

      expect(find.byType(MSXGlobalTransferDetailPage), findsOneWidget);
      expect(find.text('100 USD'), findsNothing);
      expect(find.text('1 AUD = USD 0.7143'), findsNothing);
      expect(find.text('TXN_EMPTY_001'), findsOneWidget);
    });

    testWidgets('汇款结果页在详情接口异常时可正确回退展示控制器真实录入快照', (tester) async {
      final fakeRepo = _FakeGlobalTransferRepository()..throwOnDetail = true;
      Get.put(MSXGlobalTransferController(repository: fakeRepo))
        ..sendNumber.value = '250'
        ..receiveNumber.value = '340'
        ..feeAmount.value = '5.00'
        ..selectedCurrency.value = {
          'payoutCurrency': 'CAD',
          'exchangeRate': '1.36',
        };
      await tester.pumpWidget(_buildTestApp(MSXGlobalTransferResultPage(
        merchantOrderNo: 'TXN_SNAP_002',
        repository: fakeRepo,
      )));
      await tester.pumpAndSettle();

      expect(find.text('250 USD'), findsOneWidget);
      expect(find.text('340 CAD'), findsOneWidget);
      expect(find.text('1 USD = 1.36 CAD'), findsOneWidget);
      expect(find.text('5.00 USD'), findsOneWidget);
    });

    testWidgets('孟加拉国 2 位 ISO 代码为 BD，按 BD 与 BGD 均可匹配国家展示名称', (tester) async {
      late BuildContext capturedCtx;
      await tester.pumpWidget(_buildTestApp(Builder(builder: (ctx) {
        capturedCtx = ctx;
        return const SizedBox.shrink();
      })));

      final bangladesh = MSXKYCOptionsData.countryList
          .firstWhere((c) => c['standardCode'] == 'BGD');
      expect(bangladesh['code'], 'BD');
      expect(MSXKYCOptionsData.findCountryDisplayName(capturedCtx, 'BD'),
          '孟加拉国 (BGD)');
      expect(MSXKYCOptionsData.findCountryDisplayName(capturedCtx, 'BGD'),
          '孟加拉国 (BGD)');
    });
  });
}
