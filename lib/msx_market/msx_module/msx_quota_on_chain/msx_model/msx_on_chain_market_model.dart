import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:get/get.dart';

class MSXOnChainMarketModel {
  MSXOnChainMarketModel(this.symbol);

  MSXOnChainQuotaModel symbol;
  Rxn<MSXOnChainTickerModel> ticker = Rxn();

  RxBool isFavorite = false.obs;
}
