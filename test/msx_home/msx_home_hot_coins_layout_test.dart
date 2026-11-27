import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_hot_coins_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_hot_coins_view.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_container_list_widget.dart';

class _OfflineHotCoins extends GetxController
    implements MSXHomeHotsCoinController {
  MSXHomeQuote? tapped;
  @override
  void handleTapSingleHotCoin(BuildContext context, MSXHomeQuote quote) {
    tapped = quote;
  }
  @override
  final quotes = MSXHomeHotsCoinController().quotes;
  @override
  void startWsFollow() {}
  @override
  Future<void> loadHotCoinKlineData({bool forceRefresh = false}) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async => Lokalise.initMock());
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('sensors_analytics_flutter_plugin'),
      (_) async => null,
    );
  });
  tearDown(Get.reset);

  Future<void> pumpHomeCards(
    WidgetTester tester, {
    required double width,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(const SizedBox.shrink());
    Get.put<MSXHomeHotsCoinController>(_OfflineHotCoins());
    await tester.binding.setSurfaceSize(Size(width, 951));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: MSX_HomeListView(
          cards: [
            MSXHomeCardModel(id: 'hot_coins', type: MSXHomeCardType.hotCoins),
          ],
        ),
      ),
    ));
    await tester.pump();
  }

  testWidgets('Duo 内屏的热门币种占满首页内容宽度', (tester) async {
    await pumpHomeCards(tester, width: 669);

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(MSXHomeHotCoinsView)).width, 669);
    expect(find.byType(MSXSparklineChartView), findsNWidgets(4));
    expect(tester.getCenter(find.text('SPY.M')).dx,
        greaterThan(tester.getCenter(find.text('QQQ.M')).dx));
    expect(tester.getCenter(find.text('BTC')).dy,
        greaterThan(tester.getCenter(find.text('QQQ.M')).dy));
    expect(tester.getCenter(find.text('NVDA.M')).dx,
        greaterThan(tester.getCenter(find.text('BTC')).dx));
    expect(tester.getCenter(find.text('NVDA.M')).dy,
        tester.getCenter(find.text('BTC')).dy);
  });

  testWidgets('点击股票和币币卡片传入对应交易对及市场', (tester) async {
    await pumpHomeCards(tester, width: 390);
    final controller = Get.find<MSXHomeHotsCoinController>() as _OfflineHotCoins;
    await tester.tap(find.text('QQQ.M'));
    expect(controller.tapped?.symbol, 'qqq_usdt');
    expect(controller.tapped?.isRwa, isTrue);
    await tester.tap(find.text('SPY.M'));
    expect(controller.tapped?.symbol, 'spy_usdt');
    expect(controller.tapped?.isRwa, isTrue);
    await tester.tap(find.text('BTC'));
    expect(controller.tapped?.symbol, 'btc_usdt');
    expect(controller.tapped?.isRwa, isFalse);
    await tester.tap(find.text('NVDA.M'));
    expect(controller.tapped?.symbol, 'nvda_usdt');
    expect(controller.tapped?.isRwa, isTrue);
  });

  testWidgets('手机窄屏大字号显示四张行情卡片', (tester) async {
    await pumpHomeCards(tester, width: 320, textScale: 1.5);
    expect(tester.takeException(), isNull);
    expect(find.text('QQQ.M'), findsOneWidget);
    expect(find.text('SPY.M'), findsOneWidget);
    expect(find.text('BTC'), findsOneWidget);
    expect(find.text('加密货币'), findsOneWidget);
    expect(find.text('NVDA.M'), findsOneWidget);
    expect(find.byType(MSXSparklineChartView), findsNWidgets(4));
  });
}
