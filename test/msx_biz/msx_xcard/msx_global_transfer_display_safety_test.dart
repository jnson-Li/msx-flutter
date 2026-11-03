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
    testWidgets('汇款记录在 exchangeRate 缺失时展示 -- 且不拼接 null，存在时正常格式化',
        (tester) async {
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
              'merchantOrderNo': 'ORD_WITH_RATE',
              'sendAmount': '200',
              'sendCurrency': 'USD',
              'transferAmount': '277.78',
              'payoutCurrency': 'CAD',
              'exchangeRate': '1.3889',
              'status': 'completed',
            },
          ],
        };
      await Get.put(MSXGlobalTransferController(repository: fakeRepo))
          .fetchHistory(refresh: true);
      await tester.pumpWidget(_buildTabsHost());
      await tester.pumpAndSettle();

      expect(find.textContaining('null'), findsNothing);
      expect(find.text('1 USD = 1.388 CAD'), findsOneWidget);
    });

    testWidgets('付款人与收款人详情弹窗对银行账号与证件号码执行脱敏展示，不暴露完整明文', (tester) async {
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
                'senderBankAccountNumber': '12345678901234',
                'senderIdType': '1',
                'senderIdNumber': '110101199001011234',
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
                'receiverBankAccountNumber': '6222021234567890',
                'receiverIdType': '2',
                'receiverIdNumber': 'E12345678',
              },
            },
          ],
        };
      final ctrl = Get.put(MSXGlobalTransferController(repository: fakeRepo));
      await ctrl.fetchPayers(filterByCurrency: false);
      await ctrl.fetchPayees(filterByCurrency: false);

      // 唤起付款人详情弹窗，滚动至身份信息区校验卡号与身份证号脱敏
      await tester.pumpWidget(_buildTabsHost(initialIndex: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      await tester.drag(
          find.byType(SingleChildScrollView).last, const Offset(0, -350));
      await tester.pumpAndSettle();

      expect(find.text('1234-5678-9012-34'), findsNothing);
      expect(find.text('12345678901234'), findsNothing);
      expect(find.text('110101199001011234'), findsNothing);
      expect(find.text('110****234'), findsOneWidget);

      // 关闭付款人弹窗，切换至收款人页签校验银行账号与护照号脱敏
      Navigator.of(tester.element(find.text('付款人详情'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Tab).at(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      await tester.drag(
          find.byType(SingleChildScrollView).last, const Offset(0, -350));
      await tester.pumpAndSettle();

      expect(find.text('6222-0212-3456-7890'), findsNothing);
      expect(find.text('6222021234567890'), findsNothing);
      expect(find.text('E12345678'), findsNothing);
      expect(find.text('E12****678'), findsOneWidget);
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
