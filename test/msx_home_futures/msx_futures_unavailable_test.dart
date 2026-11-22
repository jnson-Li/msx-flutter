import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_form_view.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_unavailable_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_unavailable_panel.dart';

void main() {
  // 配置不可用时也让 RWA 复用合约绿/红买卖按钮，避免回退到现货样式。
  test('RWA contract trade form uses the futures fallback buy and sell buttons',
      () {
    final page = File('lib/msx_home_futures/msx_futures_page_list.dart');
    final source = page.readAsStringSync();
    final unit = parseString(content: source, path: page.path).unit;
    final state = unit.declarations.whereType<ClassDeclaration>().singleWhere(
          (declaration) =>
              declaration.name.lexeme == 'MSX_JCHomeFuturesPageListState',
        );
    String methodBody(String name) {
      final body = state.members
          .whereType<MethodDeclaration>()
          .singleWhere((method) => method.name.lexeme == name)
          .body;
      return source.substring(body.offset, body.end);
    }

    final form = methodBody('_orderLeftWidget');
    expect(form, contains('widget.coinType == MSXKlineMarketType.rwaFutures'));
    expect(form, contains('MSXFuturesUnavailableForm('));
    expect(form, contains('isRwa: true'));
    expect(form, isNot(contains('feeDeductionDiscountPercent:')));
    final book = methodBody('_orderRightWidget');
    expect(book, contains('widget.coinType == MSXKlineMarketType.rwaFutures'));
    expect(book, contains('MSXFuturesUnavailableBook(height: 480)'));
  });

  test('only complete positive-size futures configs enable real panels', () {
    final valid = <String, dynamic>{
      'symbol': 'eth_usdt',
      'baseCoin': 'ETH',
      'quoteCoin': 'USDT',
      'contractSize': 1.0,
      'minQty': 0.00000001,
    };
    expect(isUsableFuturesConfig(null), isFalse);
    expect(isUsableFuturesConfig(MSXFuturesSymbolModel.fromMap({})), isFalse);
    expect(isUsableFuturesConfig(MSXFuturesSymbolModel.fromMap(valid)), isTrue);
    for (final key in ['symbol', 'baseCoin', 'quoteCoin']) {
      expect(
          isUsableFuturesConfig(
              MSXFuturesSymbolModel.fromMap({...valid, key: ' '})),
          isFalse);
    }
    for (final size in [0.0, -1.0, double.nan, double.infinity]) {
      expect(
          isUsableFuturesConfig(
              MSXFuturesSymbolModel.fromMap({...valid, 'contractSize': size})),
          isFalse);
    }
    for (final minimum in [0.0, -1.0, double.nan, double.infinity]) {
      expect(
          isUsableFuturesConfig(
              MSXFuturesSymbolModel.fromMap({...valid, 'minQty': minimum})),
          isFalse);
    }
  });

  test('RWA hides My Coupons while other futures retain the tab', () {
    const pages = [
      MSXJCFuturesPageType.position,
      MSXJCFuturesPageType.orders,
      MSXJCFuturesPageType.coupons,
    ];
    expect(
      visibleFuturesPages(
        market: MSXKlineMarketType.rwaFutures,
        pageTypes: pages,
      ),
      [MSXJCFuturesPageType.position, MSXJCFuturesPageType.orders],
    );
    expect(
      visibleFuturesPages(
        market: MSXKlineMarketType.uType,
        pageTypes: pages,
      ),
      pages,
    );
  });

  setUp(() async => Lokalise.initMock());
  testWidgets('RWA contract unavailable book uses futures price and count header',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: SizedBox(
          width: 132,
          child: MSXFuturesUnavailableBook(height: 480),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final strings = Lt.of(tester.element(find.byType(MSXFuturesUnavailableBook)));
    expect(find.text('${strings.price}\n(USDT)'), findsOneWidget);
    expect(find.text('${strings.count}\n(--)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // 无配置时使用独立缺省表单：断言按钮的实际边框位置，防止只修正式表单后漏掉此分支。
  for (final isRwa in [false, true]) {
    for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
      testWidgets('fallback settings stay physically left: rwa=$isRwa, $direction',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: 210,
                  child: MSXFuturesUnavailableForm(
                    height: 480,
                    isRwa: isRwa,
                  ),
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();

        final panel = tester.getRect(find.byType(MSXFuturesUnavailableForm));
        final marginPill = tester.getRect(
            find.byType(MSXFuturesSettingPill).at(0));
        final leverPill = tester.getRect(
            find.byType(MSXFuturesSettingPill).at(1));
        expect(marginPill.left, closeTo(panel.left, 0.01));
        expect(leverPill.left, closeTo(marginPill.right + 8, 0.01));
        expect(leverPill.top, marginPill.top);
        expect(tester.takeException(), isNull);
      });
    }
  }
  for (final locale in [const Locale('en'), const Locale('zh', 'CN')]) {
    testWidgets(
        'futures fallback shows unknown Max and disabled orders: $locale',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: const Scaffold(
            body: SizedBox(
          width: 328,
          child: Row(children: [
            Expanded(
                flex: 99,
                child: MSXFuturesUnavailableForm(height: 480)),
            SizedBox(width: 16),
            Expanded(
                flex: 73,
                child: MSXSpotUnavailablePanel(height: 480, isOrderBook: true)),
          ]),
        )),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('-- BTC'), findsNWidgets(2));
      expect(find.text('-- USDT'), findsNWidgets(3));
      expect(find.text('0'), findsNothing);
      expect(find.text('BTC'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      final buttons =
          tester.widgetList<MSXFuturesFormOrderButton>(find.byType(MSXFuturesFormOrderButton));
      expect(buttons.length, 2);
      expect(buttons.every((button) => button.onPressed == null), isTrue);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });

    testWidgets('RWA futures fallback preserves layout without BTC defaults: $locale',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: const Scaffold(
            body: SizedBox(
          width: 328,
          child: Row(children: [
            Expanded(
                flex: 99,
                child: MSXFuturesUnavailableForm(
                    height: 480, isRwa: true)),
            SizedBox(width: 16),
            Expanded(
                flex: 73,
                child: MSXSpotUnavailablePanel(
                    height: 480, isOrderBook: true, isRwa: true)),
          ]),
        )),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('BTC'), findsNothing);
      expect(find.text('-- BTC'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      final strings = Lt.of(tester.element(
          find.byType(MSXFuturesUnavailableForm).first));
      expect(find.text(strings.full_warehouse), findsOneWidget);
      expect(find.text('1X'), findsOneWidget);
      expect(find.text(strings.flutter_buy), findsNothing);
      expect(find.text(strings.flutter_sell), findsNothing);
      expect(find.text(strings.futures_buy_open_long), findsOneWidget);
      expect(find.text(strings.futures_sell_open_short), findsOneWidget);
      final buttons =
          tester.widgetList<MSXFuturesFormOrderButton>(find.byType(MSXFuturesFormOrderButton));
      expect(buttons.length, 2);
      expect(buttons.every((button) => button.onPressed == null), isTrue);
      expect(find.text('--'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  }
}
