import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_kline_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_hot_coins_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_hot_coins_view.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_container_list_widget.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

class _OfflineHotCoins extends GetxController
    implements MSXHomeHotsCoinController {
  @override
  RxString btcCr = '-3.69%'.obs;
  @override
  RxString ethCr = '-3.75%'.obs;
  @override
  RxString solCr = '-4.61%'.obs;
  @override
  RxString btcClose = '58,257.34'.obs;
  @override
  RxString ethClose = '1,636.21'.obs;
  @override
  RxString solClose = '67.00'.obs;
  @override
  final btcModel = Rx<MSXSpotQuotaListModel?>(null);
  @override
  final ethModel = Rx<MSXSpotQuotaListModel?>(null);
  @override
  final solModel = Rx<MSXSpotQuotaListModel?>(null);
  @override
  final btcUsdtKlineModel = <MSXKLineModel>[].obs;
  @override
  final ethUsdtKlineModel = <MSXKLineModel>[].obs;
  @override
  final solUsdtKlineModel = <MSXKLineModel>[].obs;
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
    expect(find.byType(MSXSparklineChartView), findsNWidgets(3));
    expect(
      tester.getCenter(find.text('SOL')).dx,
      greaterThan(tester.getCenter(find.text('ETH')).dx),
    );
  });

  testWidgets('手机窄屏大字号时涨跌幅换行并保持可见', (tester) async {
    await pumpHomeCards(tester, width: 320, textScale: 1.5);

    expect(tester.takeException(), isNull);
    expect(find.byType(MSXSparklineChartView), findsNWidgets(3));
    final symbol = tester.getRect(find.text('BTC'));
    final rate = tester.getRect(find.text('-3.69%'));
    final chart = tester.getRect(find.byType(MSXSparklineChartView).first);
    expect(rate.top, greaterThanOrEqualTo(symbol.bottom));
    expect(rate.right, lessThanOrEqualTo(chart.right));
    expect(rate.bottom, lessThanOrEqualTo(chart.top));
    expect(find.text('-3.75%').hitTestable(), findsOneWidget);
    expect(find.text('-4.61%').hitTestable(), findsOneWidget);
  });
}
