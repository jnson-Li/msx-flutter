

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';

class MSXStocksMarketModel {
  MSXStocksMarketModel(this.symbol);

  MSXSpotMarketConfig symbol;
  Rxn<MSXStocksTicker24h> ticker = Rxn();

  RxBool isFavorite = false.obs;
}