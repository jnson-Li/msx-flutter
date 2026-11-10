import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_auth_transactions_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_cashback_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_auth_transactions_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_cashback_records_widget.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

Widget _buildHostApp({
  required Widget child,
  Locale locale = const Locale('zh', 'CN'),
}) {
  return MaterialApp(
    theme: ThemeData.light(),
    locale: locale,
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(
      body: SizedBox(
        width: 390,
        height: 844,
        child: child,
      ),
    ),
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    MSXAppInfoManager().appInfo = null;
  });

  tearDown(() {
    Get.reset();
    MSXAppInfoManager().appInfo = null;
  });

  group('XCard 卡授权交易 xcard_auth_status / xcard_auth_type 多语言词条校验', () {
    test('全部 11 种语言 ARB 与 MSXGlobalTransferStrings 词条严格对齐 Web 端', () async {
      final zhCn = await Lt.delegate.load(const Locale('zh', 'CN'));
      expect(zhCn.xcard_auth_status, '授权');
      expect(zhCn.xcard_auth_type, '授权');
      expect(zhCn.xcard_auth_transactions, '卡授权交易');

      final zhTw = await Lt.delegate.load(const Locale('zh', 'TW'));
      expect(zhTw.xcard_auth_status, '授權');
      expect(zhTw.xcard_auth_type, '授權');
      expect(zhTw.xcard_auth_transactions, '卡授權交易');

      final en = await Lt.delegate.load(const Locale('en'));
      expect(en.xcard_auth_status, 'Authorized');
      expect(en.xcard_auth_type, 'Authorization');
      expect(en.xcard_auth_transactions, 'Auth Transactions');

      final ja = await Lt.delegate.load(const Locale('ja'));
      expect(ja.xcard_auth_status, '承認済み');
      expect(ja.xcard_auth_type, '認証');

      final ko = await Lt.delegate.load(const Locale('ko'));
      expect(ko.xcard_auth_status, '승인됨');
      expect(ko.xcard_auth_type, '인증');

      final vi = await Lt.delegate.load(const Locale('vi'));
      expect(vi.xcard_auth_status, 'Đã ủy quyền');
      expect(vi.xcard_auth_type, 'Loại ủy quyền');

      final th = await Lt.delegate.load(const Locale('th'));
      expect(th.xcard_auth_status, 'ได้รับอนุมัติ');
      expect(th.xcard_auth_type, 'การอนุญาต');

      final es = await Lt.delegate.load(const Locale('es'));
      expect(es.xcard_auth_status, 'Autorizado');
      expect(es.xcard_auth_type, 'Autorización');

      final id = await Lt.delegate.load(const Locale('id'));
      expect(id.xcard_auth_status, 'Diotorisasi');
      expect(id.xcard_auth_type, 'Otorisasi');

      final ms = await Lt.delegate.load(const Locale('ms'));
      expect(ms.xcard_auth_status, 'Dibenarkan');
      expect(ms.xcard_auth_type, 'Kebenaran');

      final tr = await Lt.delegate.load(const Locale('tr'));
      expect(tr.xcard_auth_status, 'Yetkilendirildi');
      expect(tr.xcard_auth_type, 'Yetkilendirme');

      // 恢复默认中文 Locale
      await Lt.delegate.load(const Locale('zh', 'CN'));
      expect(MSXGlobalTransferStrings.tr(null, 'xcard_auth_status'), '授权');
      expect(MSXGlobalTransferStrings.tr(null, 'xcard_auth_type'), '授权');
    });
  });

  group('MSXXCardAuthTransactionsWidget 状态与交易类型展示对齐 Web 测试', () {
    testWidgets(
      '中文环境下 authorized 状态显示「授权」而非「卡授权交易」，auth 类型显示「授权」而非「Auth」',
      (tester) async {
        final repo = MSXXCardRepository(
          postHandler: ({
            required String path,
            Map<String, dynamic>? data,
          }) async {
            if (path == '/api/xcard/card/auth/transaction') {
              return <String, dynamic>{
                'list': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'amount': '19.99',
                    'currency': 'USD',
                    'merchantName': 'APPLE.COM/BILL',
                    'trade_no': 'TX_AUTH_001',
                    'card_number': '4096361234564002',
                    'type': 'auth',
                    'authorizedAmount': '19.99',
                    'authorizedCurrency': 'USD',
                    'fee': '0.50',
                    'feeCurrency': 'USD',
                    'settleAmount': '19.99',
                    'settleCurrency': 'USD',
                    'crossBoardFee': '0.20',
                    'crossBoardFeeCurrency': 'USD',
                    'settleDate': 1730851200000,
                    'transactionTime': 1730851200000,
                    'description': 'Subscription',
                    'status': 'authorized',
                  },
                ],
                'count': 1,
              };
            }
            return <String, dynamic>{'list': <dynamic>[], 'count': 0};
          },
        );
        Get.put(MSXXcardController(repository: repo));

        await tester.pumpWidget(
          _buildHostApp(
            locale: const Locale('zh', 'CN'),
            child: MSXXCardAuthTransactionsWidget(
              cardNo: 'CARD_AUTH_ZH',
              repository: repo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 状态标签与交易类型均应渲染为「授权」（共 2 处），不得出现「卡授权交易」或硬编码「Auth」
        expect(find.text('授权'), findsNWidgets(2));
        expect(find.text('卡授权交易'), findsNothing);
        expect(find.text('Auth'), findsNothing);
        expect(find.text('APPLE.COM/BILL'), findsOneWidget);
        expect(find.text('4096******4002'), findsOneWidget);
        expect(find.text('0.50 USD'), findsOneWidget);
        expect(find.text('0.2 USD'), findsOneWidget);
      },
    );

    testWidgets(
      '英文环境下 authorized 状态显示「Authorized」，auth 类型显示「Authorization」，并精确合并非 USD 跨境费',
      (tester) async {
        final repo = MSXXCardRepository(
          postHandler: ({
            required String path,
            Map<String, dynamic>? data,
          }) async {
            if (path == '/api/xcard/card/auth/transaction') {
              return <String, dynamic>{
                'list': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'amount': '100',
                    'currency': 'EUR',
                    'merchantName': 'AMAZON EU',
                    'trade_no': 'TX_AUTH_EN_001',
                    'card_number': '4096******4002',
                    'type': 'auth',
                    'authorizedAmount': '0.1',
                    'authorizedCurrency': 'USD',
                    'fee': '0',
                    'feeCurrency': 'USD',
                    'settleAmount': '10.1',
                    'settleCurrency': 'USD',
                    'crossBoardFee': '0.2',
                    'crossBoardFeeCurrency': 'USD',
                    'settleDate': 1730851200000,
                    'transactionTime': 1730851200000,
                    'status': 'authorized',
                  },
                ],
                'count': 1,
              };
            }
            return <String, dynamic>{'list': <dynamic>[], 'count': 0};
          },
        );
        Get.put(MSXXcardController(repository: repo));

        await tester.pumpWidget(
          _buildHostApp(
            locale: const Locale('en'),
            child: MSXXCardAuthTransactionsWidget(
              cardNo: 'CARD_AUTH_EN',
              repository: repo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Authorized'), findsOneWidget);
        expect(find.text('Authorization'), findsOneWidget);
        expect(find.text('Auth Transactions'), findsNothing);
        expect(find.text('Auth'), findsNothing);
        // 校验非 USD 币种下 Decimal 精确加法：0.1 + 0.2 = 0.3 USD，10.1 + 0.2 = 10.3 USD
        expect(find.text('0.3 USD'), findsOneWidget);
        expect(find.text('10.3 USD'), findsOneWidget);
      },
    );
  });

  group('MSXXCardCashbackRecordsWidget 交易类型文案对齐 Web 测试', () {
    testWidgets(
      '返现记录列表交易类型按 xcard_auth_type 与记录 type 字段解析，英文下显示 Authorization 而非状态词 Authorized',
      (tester) async {
        final repo = MSXXCardRepository(
          postHandler: ({
            required String path,
            Map<String, dynamic>? data,
          }) async {
            if (path == '/api/xcard/cashback/page') {
              return <String, dynamic>{
                'list': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'tradeNo': 'CB_001',
                    'cardNumber': '409636******4002',
                    'cashbackAmount': '1.25',
                    'cashbackCurrency': 'USD',
                    'tradeAmount': '125.00',
                    'tradeCurrency': 'USD',
                    'settleAmount': '125.00',
                    'settleCurrency': 'USD',
                    'tradeTime': 1730851200000,
                    'description': 'Cashback reward',
                  },
                  <String, dynamic>{
                    'tradeNo': 'CB_002',
                    'cardNumber': '409636******4002',
                    'type': 'Refund',
                    'cashbackAmount': '0.50',
                    'cashbackCurrency': 'USD',
                    'tradeAmount': '50.00',
                    'tradeCurrency': 'USD',
                    'settleAmount': '50.00',
                    'settleCurrency': 'USD',
                    'tradeTime': 1730851200000,
                    'description': 'Refund cashback',
                  },
                ],
                'count': 2,
              };
            }
            return <String, dynamic>{'list': <dynamic>[], 'count': 0};
          },
        );
        Get.put(MSXXcardController(repository: repo));
        Get.put(
          MSXXCardCashbackRecordsController(repository: repo),
          tag: 'CARD_CB_001',
        );

        await tester.pumpWidget(
          _buildHostApp(
            locale: const Locale('en'),
            child: const MSXXCardCashbackRecordsWidget(
              cardNo: 'CARD_CB_001',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('+1.25 USD'), findsOneWidget);
        expect(find.text('Authorization'), findsOneWidget);
        expect(find.text('Authorized'), findsNothing);
        expect(find.text('Refund'), findsOneWidget);
      },
    );
  });

  group('MSXXCardAuthTransactionsController 响应解包、分页与纯函数类型格式化测试', () {
    test(
      '支持外层 data 包裹、字符串 count 页数计算，并过滤列表中非 Map 脏元素',
      () async {
        final requestedPages = <int>[];
        final repo = MSXXCardRepository(
          postHandler: ({
            required String path,
            Map<String, dynamic>? data,
          }) async {
            requestedPages.add(data?['pageIndex'] as int? ?? 0);
            return <String, dynamic>{
              'code': 0,
              'data': <String, dynamic>{
                'count': '25',
                'list': <dynamic>[
                  <String, dynamic>{
                    'amount': '12.00',
                    'currency': 'USD',
                    'merchantName': 'NETFLIX',
                    'trade_no': 'TX_WRAP_01',
                    'card_number': '4096361234568899',
                    'type': 'auth',
                    'status': 'authorized',
                  },
                  null,
                  'invalid_non_map_element',
                  12345,
                ],
              },
            };
          },
        );

        final controller = MSXXCardAuthTransactionsController(repository: repo);
        controller.initLoad('CARD_WRAP_TEST');
        await Future<void>.delayed(Duration.zero);

        expect(controller.totalCount.value, 25);
        expect(controller.totalPages.value, 3);
        expect(controller.transactions.length, 1);
        expect(controller.transactions.first['merchant'], 'NETFLIX');
        expect(controller.transactions.first['cardNumber'], '4096******8899');

        // 边界页码与重复当前页不触发额外请求
        controller.loadPage(0);
        controller.loadPage(4);
        controller.loadPage(1);
        expect(requestedPages, const <int>[1]);

        // 合法翻页触发第 2 页请求
        controller.loadPage(2);
        await Future<void>.delayed(Duration.zero);
        expect(controller.currentPage.value, 2);
        expect(requestedPages, const <int>[1, 2]);
      },
    );

    test('formatTransactionType 不依赖 BuildContext 正确处理大小写 auth、空值与自定义类型', () {
      expect(
        MSXXCardAuthTransactionsController.formatTransactionType(
          'auth',
          authTypeLabel: 'Authorization',
        ),
        'Authorization',
      );
      expect(
        MSXXCardAuthTransactionsController.formatTransactionType(
          ' AUTH ',
          authTypeLabel: '授权',
        ),
        '授权',
      );
      expect(
        MSXXCardAuthTransactionsController.formatTransactionType(
          null,
          authTypeLabel: 'Authorization',
        ),
        '-',
      );
      expect(
        MSXXCardAuthTransactionsController.formatTransactionType(
          '',
          authTypeLabel: 'Authorization',
          emptyFallback: 'Authorization',
        ),
        'Authorization',
      );
      expect(
        MSXXCardAuthTransactionsController.formatTransactionType(
          'reversal',
          authTypeLabel: 'Authorization',
        ),
        'reversal',
      );
    });
  });
}
