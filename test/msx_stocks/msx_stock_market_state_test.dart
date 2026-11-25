import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_controller/msx_stocks_quota_page_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_state_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';

void main() {
  testWidgets('美股选股弹窗初始化自选标签，普通模式无需分区标签', (tester) async {
    await Lokalise.initMock();
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (value) {
        context = value;
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle();

    final controller = MSXStocksQuotaPageController()..needFav = true;
    await controller.loadInitialData(context);
    expect(controller.isInitialDataLoaded.value, isTrue);
    expect(controller.tabs.single.id, 'stocks_favorites_tab');
    expect(controller.tabs.single.name, Lt.of(context).futures_favorites);

    controller.needFav = false;
    await controller.loadInitialData(context);
    expect(controller.isInitialDataLoaded.value, isTrue);
    expect(controller.tabs, isEmpty);
  });

  test('行情推送只更新对应股票，重置自选状态保留行情', () {
    final controller = MSXStocksDataController();
    final aapl = MSXSpotMarketConfig(symbol: 'aapl_usdj');
    final tencent = MSXSpotMarketConfig(symbol: '00700_hkdj');
    controller.updateMarketModel(aapl);
    controller.updateMarketModel(tencent);
    final aaplMarket = controller.getMarketModel(aapl.symbol!);
    final tencentMarket = controller.getMarketModel(tencent.symbol!);
    aaplMarket.isFavorite.value = true;
    tencentMarket.isFavorite.value = true;
    final manager = StockPublicWsManager();
    final appleTicker =
        MSXStocksTicker24h.fromJson({'s': aapl.symbol, 'lp': '205.12345'});
    final hkTicker =
        MSXStocksTicker24h.fromJson({'s': tencent.symbol, 'lp': '485.000'});
    controller.didReceiveTickersData(manager, [appleTicker, hkTicker]);

    final updatedAppleTicker =
        MSXStocksTicker24h.fromJson({'s': aapl.symbol, 'lp': '205.12346'});
    controller.didReceiveTickerData(manager, updatedAppleTicker, aapl.symbol!);
    expect(aaplMarket.symbol, same(aapl));
    expect(aaplMarket.ticker.value, same(updatedAppleTicker));
    expect(tencentMarket.ticker.value, same(hkTicker));
    expect(controller.getMarketModel('unknown').symbol.symbol, isEmpty);

    controller.resetFavStatus();
    expect(aaplMarket.isFavorite.value, isFalse);
    expect(tencentMarket.isFavorite.value, isFalse);
    expect(aaplMarket.ticker.value?.close, '205.12346');
    expect(tencentMarket.ticker.value?.close, '485.000');
  });

  testWidgets('交易状态显示对应的文案和颜色，未知状态无文案', (tester) async {
    await Lokalise.initMock();
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (value) {
        context = value;
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle();
    final controller = MSXStockStateController('aapl_usdj');
    final strings = Lt.of(context);
    final colors = context.cvColors();
    final labels = {
      1: strings.stock_symbol_state_stopped,
      5: strings.stock_symbol_state_delisted,
      6: strings.stock_symbol_state_trading,
      7: strings.stock_symbol_state_broken,
      8: strings.stock_symbol_state_close,
      99: '',
    };
    final tagColors = {
      1: colors.textError,
      5: colors.textSecond,
      6: colors.green,
      7: colors.textError,
      8: colors.textSecond,
      99: colors.textSecond,
    };
    final borders = {
      1: colors.primaryClick,
      5: colors.borderStrong,
      6: colors.textSuccess,
      7: colors.primaryClick,
      8: colors.borderStrong,
      99: colors.borderStrong,
    };
    expect(controller.getTagName(context), isEmpty);
    for (final entry in labels.entries) {
      controller.symbolState =
          MSXStockStateModel.fromJson({'equityStatus': entry.key});
      expect(controller.getTagName(context), entry.value);
      expect(controller.getTagColor(context), tagColors[entry.key]);
      expect(controller.getTagBorderColor(context), borders[entry.key]);
    }
  });
}
