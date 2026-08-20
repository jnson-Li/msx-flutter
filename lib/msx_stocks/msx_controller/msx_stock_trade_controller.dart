import 'dart:async';

import 'package:msx/msx_apis/web_socket/on_chain_web_socket_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_on_chain_pres.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_trade_setting_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';

class MSXStockTradeController extends GetxController
    with GetTickerProviderStateMixin {
      
  static const int maxTradeRecord = 30;

  MSXOnChainTickerModel? ticker;
  Rxn<MSXOnChainTokenDetailModel> tokenDetail = Rxn();

  /// 行情model
  Rxn<MSXStocksMarketModel> stocksMarketModel = Rxn();
  /// 24小时涨跌幅
  Rxn<MSXStocksTicker24h> stockTicker24h = Rxn();

  /// 用于更新行情数据
  RxBool wsSlowSignal = true.obs;
  Timer? _wsSlowTimer;

  /// 上一次的价格
  String lastPrice = '';

  RxBool isFavorite = false.obs;

  ///当前委托订单列表-市价单，限价单
  RxList<MSXOnChainOrderModel> currentOrderList =
      <MSXOnChainOrderModel>[].obs;

  /// 用户委托和资产轮询timer
  Timer? _userDataTimer;

  @override
  Future<void> onInit() async {
    await _getSPMarket();
    initSymbol();
    super.onInit();
  }

  void initSymbol() {
    /// 获取交易设置
    // getOnChainTradeSettings();
    // getTokenDetail();
    // getFavorites();
    // getAssetList();
    // getTradeEntrust();

    // stopWsFollow();
    // startWsFollow();
  }

  Future<void> getTokenDetail() async {
    // var result =
    // await MSXOnChainQuotaApi.getTokenDetail(chain ?? '', symbol ?? '', address ?? '');
    // if (result?.contractAddress == address) {
    //   tokenDetail.value = result;
    // }
  }

  void changeSymbol(String symbol, String chain, String address) {
    // _clearData();
    // saveSymbolToCache();
    // initSymbol();
  }

  /// 获取交易设置
  Future<MSXOnChainTradeSettingModel?> getOnChainTradeSettings(
      {bool isShowLoading = false}) async {
    if (isShowLoading) {
      MSXLoading.show();
    }
    return null;
    // if (MSXUserInfoManager().isLogin()) {
    //   final tagAddress = address;
    //   MSXOnChainTradeSettingModel? result = await _onChainTradeRepository.getOnChainTradeSettings(chain ?? '');

    //   if (tagAddress == address) {
    //     tradeSettingModel = result;
    //   }
    // }
    // update([onChainTradeGasFeeUpdate]);
    // MSXLoading.dismiss();

    // return tradeSettingModel;
  }

  /// 更新交易设置
  Future<void> setOnChainTradeSettings(
      {MSXOnChainGasFeesModel? gasFeeModel}) async {
    // if (gasFeeModel?.level == tradeSettingModel?.priorityLevel) {
    //   return;
    // }
    // MSXLoading.show();
    // await _onChainTradeRepository
    //     .putOnChainTradeSettings(chain ?? '', priorityLevel: gasFeeModel?.level);

    getOnChainTradeSettings();
  }

  void startWsFollow() {
   // OnChainPublicWsManager().addListener(this);

    // if (address?.isNotEmpty ?? false) {
    //   OnChainPublicWsManager().addChannel(
    //       OnChainPublicTopic(OnChainPublicEvent.ticker, args: [address, timeZoneSettingController.timezone]));
    //   OnChainPublicWsManager().addChannel(
    //       OnChainPublicTopic(OnChainPublicEvent.latest, args: [address]));
    // }
    // _wsSlowTimer = Timer.periodic(Duration(seconds: 1), (time) {
    //   wsSlowSignal.toggle();

    //   lastPrice = ticker?.price ?? '';
    // });
    // _userDataTimer = Timer.periodic(Duration(seconds: 3), (value) {
    //   if (MSXUserInfoManager().isLogin()) {
    //     getUserData();
    //   }
    // });
  }

  // 停止订阅
  void stopWsFollow() {
    // OnChainPublicWsManager().removeListener(this);

    // if (address?.isNotEmpty ?? false) {
    //   OnChainPublicWsManager().removeChannel(
    //       OnChainPublicTopic(OnChainPublicEvent.ticker, args: [address, timeZoneSettingController.timezone]));
    //   OnChainPublicWsManager().removeChannel(
    //       OnChainPublicTopic(OnChainPublicEvent.latest, args: [address]));
    // }
    // _wsSlowTimer?.cancel();
    // _wsSlowTimer = null;
    // _userDataTimer?.cancel();
    // _userDataTimer = null;
  }

  // @override
  // void didReceiveTickerData(OnChainPublicWsManager manager,
  //     MSXOnChainTickerModel data, String address) {
  //   ticker = data;
  // }

  //从sp中获取用户上次存储的市场
  Future<void> _getSPMarket() async {
    Map<dynamic, dynamic>? cache =
        await MSXOnchainTradePrefs.getOnchainTradeSymbol();

    // if (cache != null) {
    //   symbol = cache['symbol'];
    //   chain = cache['chain'];
    //   address = cache['address'];
    // }
    // if (address?.isEmpty ?? true) {
    //   MSXOnChainQuotaModel? first = MSXOnChainDataManager().firstSymbol()?.symbol;

    //   if (first == null) {
    //     Map<String, dynamic> map = {};

    //     map['pageNum'] = 1;
    //     map['pageSize'] = 10;
    //     map['chain'] = solChain;
    //     map['type'] = MSXListType.hot.name;

    //     map['interval'] = MSXOnChainInterval.minute5.key;
    //     MSXOnChainQuotaList? result = await MSXOnChainQuotaApi.getQuotaLists(map);

    //     if (result?.items?.isNotEmpty ?? false) {
    //       first = result?.items?.first;
    //     }
    //   }

    //   if (first != null) {
    //     symbol = first.symbol;
    //     chain = first.chain;
    //     address = first.contractAddress;
    //   }
    // }
  }

  void saveSymbolToCache() {
    Map<dynamic, dynamic> cache = {};

    // if (address != null) {
    //   cache['symbol'] = symbol;
    //   cache['chain'] = chain;
    //   cache['address'] = address;
    //   MSXOnchainTradePrefs.setOnchainTradeSymbol(cache);
    // }
  }

  void handleFavorite() {
    if (tokenDetail.value == null) {
      return;
    }
    favOnChainController.setOptionalBySymbol(
        tokenDetail.value!, !isFavorite.value);
    isFavorite.value = !isFavorite.value;
  }

  void getFavorites() {
    // isFavorite.value =
    //     favOnChainController.checkOptionStatus(address ?? '');
  }

  /// 清理数据
  void _clearData() {
    tokenDetail.value = null;
    ticker = null;
    wsSlowSignal.toggle();
  }

  //获取资产列表
  void getAssetList() {
    if (MSXUserInfoManager().isLogin()) {
      // getSpotAssetList();
      // getOnChainAssetList();
    } else {
      // spotAssetList.value = [];
      // onChainAssetList.value = [];
    }
  }

  //现货币种资产列表获取
  void getSpotAssetList() {
    // _onChainTradeRepository.getOnChainAssetList().then((value) {
    //   spotAssetList.value = value ?? [];
    // }).onError((error, stackTrace) {});
  }

  /// 获取链上资产列表
  void getOnChainAssetList() {
    // _onChainTradeRepository.getOnChainAssetPositionList().then((value) {
    //   onChainAssetList.value = value ?? [];
    // }).onError((error, stackTrace) {});
  }

  //当前委托单查询
  Future<void> getTradeEntrust() async {
    // if (MSXUserInfoManager().isLogin()) {
    //   List<MSXOnChainOrderModel>? result = await _onChainTradeRepository
    //       .getOnChainTradeEntrust(entrustType: MSXOnChainEntrustType.current);

    //   currentOrderList.clear();
    //   if (result.isNotEmpty ?? false) {
    //     currentOrderList.addAll(result);
    //   }
    // } else {
    //   currentOrderList.clear();
    // }
  }

  void getUserData() {
    // getTradeEntrust();
    // getAssetList();
  }


}
