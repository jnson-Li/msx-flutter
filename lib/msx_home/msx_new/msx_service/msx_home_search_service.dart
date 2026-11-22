import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:get/get.dart';

class MSXHomeSearchService extends GetxController {
  //network
  final repository = MSXHomeRepository();
  final spotRepository = MSXSpotRepository();
  List<MSXSpotTicker24h>? spotTickers;
  List<MSXSearchItemUiData> topHotList = [];

  List<MSXSpotMarketConfig>? spotMarketConfig;
  List<MSXLeverMarketConfig>? marginMarketConfig;

  //search top hot coin
  final _searchRepository = MSXSearchRepository();
  final _spotApiRepository = MSXSpotApiRepository();
  late final MSXSearchPageViewModal _searchViewModal =
      MSXSearchPageViewModal(_searchRepository, _spotApiRepository);
  RxString searchHitText = ''.obs;

  void onInit() async {
    super.onInit();
    _setup();
  }

  void _setup() {
    // requestSearchHotCoinFirst();
  }

  void _requestSearchHotCoinFirst() async {
    spotMarketConfig = MSXSpotMarketConfigRepository().getAllMarketConfig();
    spotTickers = await spotRepository.tickers24hFromCache();
    final mTopHotList = await _searchViewModal.fetchHotSearchCoins(
        tickers: spotTickers, spotMarketConfigs: spotMarketConfig);
    topHotList = mTopHotList;
    if (mTopHotList.length > 1) {
      final displaySymbol = mTopHotList.first.symbol.replaceAll('_', '/');
      searchHitText.value = '🔥 ${displaySymbol.toUpperCase()}';
    }
  }

  @override
  void onClose() {
    super.onClose();
  }
}
