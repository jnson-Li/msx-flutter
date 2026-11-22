import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_token_select_sheet.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class _FakeEurLogoTransferRepository extends MSXGlobalTransferRepository {
  _FakeEurLogoTransferRepository({this.onlyInr = false});

  final bool onlyInr;
  @override
  Future<dynamic> getAvailableCurrencies([Map<String, dynamic>? data]) async {
    const retiredCurrency = {'payoutCurrency': ' inr '};
    if (onlyInr) return {'code': 0, 'data': [retiredCurrency]};
    return {
      'code': 0,
      'data': [
        retiredCurrency,
        {
          'payoutCurrency': 'EUR',
          'currencyNameEn': 'Euro',
          'currencyNameZh': '欧元',
          'country': 'EUR',
          'countryCode': 'EUR',
          'feeRate': '4',
          'fixedFee': '6',
          'minQuota': '10',
          'maxQuota': '100',
          'exchangeRate': '0.88510449',
        },
        {
          'payoutCurrency': 'XAF',
          'currencyNameEn': 'Central African CFA Franc',
          'currencyNameZh': '中非法郎',
          'countryCode': 'EU',
          'feeRate': '4',
          'fixedFee': '6',
          'minQuota': '10',
          'maxQuota': '10000',
          'exchangeRate': '605.120',
        },
        {
          'payoutCurrency': 'XOF',
          'currencyNameEn': 'West African CFA Franc',
          'currencyNameZh': '西非法郎',
          'feeRate': '4',
          'fixedFee': '6',
          'minQuota': '10',
          'maxQuota': '10000',
          'exchangeRate': '605.120',
        },
        {
          'payoutCurrency': 'XDR',
          'currencyNameEn': 'Special Drawing Rights',
          'currencyNameZh': '特别提款权',
          'feeRate': '4',
          'fixedFee': '6',
          'minQuota': '10',
          'maxQuota': '1000',
          'exchangeRate': '0.750',
        },
        {
          'payoutCurrency': 'AUD',
          'currencyNameEn': 'Australian Dollar',
          'currencyNameZh': '澳元',
          'country': 'AUS',
          'feeRate': '4',
          'fixedFee': '6',
          'minQuota': '10',
          'maxQuota': '100',
          'exchangeRate': '1.4210241',
        },
        {
          'payoutCurrency': 'BDT',
          'currencyNameEn': 'Bangladesh Taka',
          'currencyNameZh': '孟加拉塔卡',
          'country': 'BGD',
          'feeRate': '4',
          'fixedFee': '6',
          'minQuota': '11',
          'maxQuota': '10000',
          'exchangeRate': '124.10900864',
        },
        {
          'payoutCurrency': 'MNT',
          'currencyNameEn': 'Mongolian Tugrik',
          'currencyNameZh': '蒙古图格里克',
          'country': 'MNG',
          'feeRate': '4',
          'fixedFee': '6',
          'minQuota': '10',
          'maxQuota': '100',
          'exchangeRate': '3588.203',
        },
      ],
    };
  }

  @override
  Future<dynamic> getFundAccountBalances([
    Map<String, dynamic>? queryParameters,
  ]) async {
    return {
      'code': 200,
      'data': {
        'totalUsdtAmount': '1000.00',
        'assets': [
          {'currency': 'USDT', 'walletBalance': '1000.00'},
        ],
      },
    };
  }

  @override
  Future<dynamic> getClientSenders([Map<String, dynamic>? data]) async {
    return {'records': [], 'total': 0};
  }

  @override
  Future<dynamic> getClientReceivers([Map<String, dynamic>? data]) async {
    return {'records': [], 'total': 0};
  }

  @override
  Future<dynamic> getAvailableFieldParams([Map<String, dynamic>? data]) async {
    return {'fieldParams': []};
  }

  @override
  Future<dynamic> getFieldsTranslation([Map<String, dynamic>? data]) async {
    return <String, dynamic>{};
  }

  @override
  Future<dynamic> getTransactionList([Map<String, dynamic>? data]) async {
    return {'records': [], 'total': 0};
  }
}

Widget _buildHostApp({VoidCallback? onCurrencySelected}) {
  return MaterialApp(
    locale: const Locale('zh'),
    supportedLocales: const [Locale('zh'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(
      body: Builder(
        builder: (ctx) => Center(
          child: ElevatedButton(
            key: const Key('open_token_select_btn'),
            onPressed: () => showGlobalTokenSelectBottomSheet(
              ctx,
              onCurrencySelected: onCurrencySelected,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('全球速汇过滤 INR 并默认选择其余可用币种', () async {
    final controller = MSXGlobalTransferController(
      repository: _FakeEurLogoTransferRepository(),
    );
    await controller.fetchCurrencies();
    expect(controller.currencies, hasLength(7));
    expect(controller.selectedCurrency.value?['payoutCurrency'], 'EUR');
    controller.selectCurrency({'payoutCurrency': 'INR'});
    expect(controller.selectedCurrency.value?['payoutCurrency'], 'EUR');
  });

  test('全球速汇只收到 INR 时没有可选币种', () async {
    final controller = MSXGlobalTransferController(
      repository: _FakeEurLogoTransferRepository(onlyInr: true),
    );
    controller.selectedCurrency.value = {'payoutCurrency': 'INR'};
    await controller.fetchCurrencies();
    expect(controller.currencies, isEmpty);
    expect(controller.selectedCurrency.value, isNull);
    expect(controller.currencyLoadError.value, isFalse);
  });


  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('全球速汇币种选择弹窗 EUR 等超主权法币 Logo 渲染测试', () {
    testWidgets(
        'EUR/XAF/XOF 超主权法币渲染内置圆形 SVG 图标，即使服务端携带 countryCode=EUR/EU 也不误显示纯文本缩写',
        (tester) async {
      final repo = _FakeEurLogoTransferRepository();
      final controller = Get.put(
        MSXGlobalTransferController(repository: repo),
      );
      await controller.initData();

      await tester.pumpWidget(_buildHostApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_token_select_btn')));
      await tester.pumpAndSettle();

      // 1. 验证 EUR 节点：shortName 保持为空，且挂载内置 EUR.svg 圆形图标
      final eurLogoFinder = find.byKey(const Key('token_select_logo_EUR'));
      expect(eurLogoFinder, findsOneWidget);
      final eurFlagWidget = tester.widget<MSXCountryFlagWidget>(eurLogoFinder);
      expect(eurFlagWidget.shortName, '');
      expect(eurFlagWidget.flagUrl, isNull);
      expect(eurFlagWidget.isCircle, isTrue);
      expect(eurFlagWidget.placeholderWidget, isNotNull);
      expect(
        find.byKey(const Key('token_select_currency_svg_EUR')),
        findsOneWidget,
      );
      final eurSvgData =
          await rootBundle.load('assets/images/currency/EUR.svg');
      expect(eurSvgData.lengthInBytes, greaterThan(0));

      // 2. 验证 XAF 与 XOF 同样挂载各自内置法币 SVG 图标
      expect(
        find.byKey(const Key('token_select_currency_svg_XAF')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('token_select_currency_svg_XOF')),
        findsOneWidget,
      );

      // 3. 验证无专用 SVG 的超主权货币（XDR）保持 shortName 为空且 placeholderWidget 为 null
      final xdrFlagWidget = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_XDR')),
      );
      expect(xdrFlagWidget.shortName, '');
      expect(xdrFlagWidget.placeholderWidget, isNull);
      expect(
        find.byKey(const Key('token_select_currency_svg_XDR')),
        findsNothing,
      );
    });

    testWidgets('单一国家法币（AUD/BDT/MNT）解析对应国家二字码，且搜索欧元 EUR 并点击可正常切换选中币种',
        (tester) async {
      final repo = _FakeEurLogoTransferRepository();
      final controller = Get.put(
        MSXGlobalTransferController(repository: repo),
      );
      await controller.initData();
      controller.selectedCurrency.value = controller.currencies.firstWhere(
        (item) => item['payoutCurrency'] == 'AUD',
      );

      bool callbackTriggered = false;
      await tester.pumpWidget(
        _buildHostApp(
          onCurrencySelected: () {
            callbackTriggered = true;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_token_select_btn')));
      await tester.pumpAndSettle();

      // 滚动列表到底部检查单一国家法币二字码解析
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();

      final audFlag = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_AUD')),
      );
      expect(audFlag.shortName, 'AU');
      expect(audFlag.placeholderWidget, isNull);

      final bdtFlag = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_BDT')),
      );
      expect(bdtFlag.shortName, 'BD');
      expect(bdtFlag.placeholderWidget, isNull);

      final mntFlag = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_MNT')),
      );
      expect(mntFlag.shortName, 'MN');
      expect(mntFlag.placeholderWidget, isNull);

      // 搜索“欧元”过滤出 EUR，验证 EUR Logo 正常渲染并点击切换
      await tester.enterText(
        find.byKey(const Key('token_select_search_input')),
        '欧元',
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('token_select_currency_svg_EUR')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('token_select_item_AUD')),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('token_select_item_EUR')));
      await tester.pumpAndSettle();

      expect(callbackTriggered, isTrue);
      expect(controller.selectedCurrency.value?['payoutCurrency'], 'EUR');
    });

    testWidgets(
        '英文环境与 318px 窄列表宽度下超长币种名称（如 Central African CFA Franc）单行省略不产生 RenderFlex 右侧溢出',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(384, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = _FakeEurLogoTransferRepository();
      final controller = Get.put(
        MSXGlobalTransferController(repository: repo),
      );
      await controller.initData();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  key: const Key('open_token_select_en_btn'),
                  onPressed: () => showGlobalTokenSelectBottomSheet(ctx),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_token_select_en_btn')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final xafTitle = tester.widget<Text>(
        find.text('Central African CFA Franc'),
      );
      expect(xafTitle.maxLines, 1);
      expect(xafTitle.overflow, TextOverflow.ellipsis);
    });
  });
}
