import 'dart:async';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_apis/msx_on_chain/msx_on_chain_trade_repository.dart';
import 'package:msx/msx_apis/web_socket/on_chain_web_socket_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_on_chain_pres.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_trade_setting_model.dart';


class MSXOnChainTradeController extends GetxController
    with GetTickerProviderStateMixin {

  static const String onChainTradeGasFeeUpdate =
      'onChainTradeGasFeeUpdate';
  static const String riskTipsShowId = 'riskTipsShowId';
  static const String tickerDataUpdate = 'tickerDataUpdate';

  static const int maxTradeRecord = 30;

  /// 资产列表
  var spotAssetList = <MSXSpotAssetModel>[].obs;

  /// 链上资产列表
  var onChainAssetList = <MSXOnChainAssetModel>[].obs;

  final _onChainTradeRepository = MSXOnChainTradeRepository();

  /// 交易设置model
  MSXOnChainTradeSettingModel? tradeSettingModel;

  /// 订单预计算触发事件，用于跨组件事件通知
  /// 1. 滑点 & 优先费 展示组件，改变了交易参数设置，需要重新调用预计算接口
  /// 2. 定时器调用计算接口
  final calcOrderEvent = StreamController<void>.broadcast();
  Stream<void> get calcOrderStream => calcOrderEvent.stream;

  MSXOnChainTickerModel? ticker = null;
  Rxn<MSXOnChainTokenDetailModel> tokenDetail = Rxn();
  String? symbol;
  String? chain;
  String? address;

  /// 用于更新行情数据
  RxBool wsSlowSignal = true.obs;
  Timer? _wsSlowTimer;
  /// 上一次的价格
  String lastPrice = '';

  RxBool isFavorite = false.obs;

  ///当前委托订单列表-市价单，限价单
  RxList<MSXOnChainOrderModel> currentOrderList = <MSXOnChainOrderModel>[].obs;

  /// 用户委托和资产轮询timer
  Timer? _userDataTimer;

  /// 页面顶部是否显示风险提示tips
  bool bRiskTipsShow = true;

  @override
  Future<void> onInit() async {
    await _getSPMarket();
    initSymbol();
    super.onInit();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  void onClose() {
    calcOrderEvent.close();
    super.onClose();
  }

  void initSymbol() {
    MSXOnChainTracker.trackNormalEvent(
      'OnChain交易页当前展示代币',
      extraData: {
        'symbol': symbol,
        'address': address,
      },
    );
    if (address?.isNotEmpty ?? false) {
      /// 获取交易设置
      //getOnChainTradeSettings();
      //getTokenDetail();
      getFavorites();
      getAssetList();
      getTradeEntrust();

      stopWsFollow();
      startWsFollow();
    }
  }

  // Future<void> getTokenDetail() async {
  //   MSXOnChainTracker.trackNormalEvent(
  //     'OnChain请求TokenDetail',
  //     extraData: {
  //       'path': '/cedefi/public/api/ex/market/token/detail',
  //     }
  //   );
  //   try {
  //     var result = await MSXOnChainQuotaApi.getTokenDetail(
  //       chain ?? '',
  //       symbol ?? '',
  //       address ?? '',
  //     );
  //     if (result?.contractAddress == address) {
  //       tokenDetail.value = result;
  //       updateRiskTipsShowStatus();
  //     }
  //   } catch(e) {
  //     if (e is MSXJCBizError && e.code == '506') {
  //       // 代币不存在，切换为默认代币
  //       MSXOnChainQuotaModel model = MSXOnChainQuotaApi.getDefaultSymbol();
  //       changeSymbol(
  //         model.symbol ?? '',
  //         model.chain ?? '',
  //         model.contractAddress ?? '',
  //       );
  //     }
  //   }
  // }

  /// 更新代币风险提示tips的显示状态
  /// ctlResult：不为空则视为强制控制状态，为空则以Detail数据为显示依据
  /// 1.手动关闭按钮，不显示
  /// 2.tokenDetail更新
  /// 3.页面重见
  void updateRiskTipsShowStatus({bool? ctlResult}) {
    if (ctlResult != null) {
      bRiskTipsShow = ctlResult;
      update([MSXOnChainTradeController.riskTipsShowId]);
      return;
    }
    update([MSXOnChainTradeController.riskTipsShowId]);
  }

  void changeSymbol(String symbol, String chain, String address) {
    if (this.chain != chain) {
      // 切换代币，如果相同链则不需要清空tradeSettingModel，并隐藏滑点Gas费展示组件
      tradeSettingModel = null;
      update([onChainTradeGasFeeUpdate]);
    }
    this.symbol = symbol;
    this.chain = chain;
    this.address = address;
    _clearData();
    saveSymbolToCache();
    initSymbol();
  }

  /// 获取交易设置
  // Future<MSXOnChainTradeSettingModel?> getOnChainTradeSettings(
  //     {bool isShowLoading = false}) async {
  //   if (isShowLoading) {
  //     MSXLoading.show();
  //   }
  //   if (MSXUserInfoManager().isLogin()) {
  //     MSXOnChainTracker.trackNormalEvent(
  //       'OnChain获取交易设置参数',
  //       extraData: {
  //         'path': '/cedefi/private/api/ex/user/trade/settings',
  //         'chain': chain ?? '',
  //       },
  //     );
  //     final tagAddress = address;
  //     MSXOnChainTradeSettingModel? result = await _onChainTradeRepository.getOnChainTradeSettings(chain ?? '');
  //
  //     if (tagAddress == address) {
  //       tradeSettingModel = result;
  //     }
  //   }
  //   update([onChainTradeGasFeeUpdate]);
  //   MSXLoading.dismiss();
  //
  //   return tradeSettingModel;
  // }

  /// 更新交易设置
  // Future<void> setOnChainTradeSettings({int? level, String? slippage,}) async {
  //   bool levelUnChange = level == tradeSettingModel?.priorityLevel;
  //   bool slippageUnChange = slippage == tradeSettingModel?.slippageValue;
  //   if (levelUnChange && slippageUnChange) {
  //     return;
  //   }
  //   MSXOnChainTracker.trackNormalEvent(
  //     'OnChain更新交易设置',
  //     extraData: {
  //       'path': '/cedefi/private/api/ex/user/trade/settings',
  //       'chain': chain ?? '',
  //       'level': level,
  //       'slippage': slippage,
  //     },
  //   );
  //   MSXLoading.show();
  //   await _onChainTradeRepository.putOnChainTradeSettings(
  //     chain ?? '',
  //     slippage: slippage,
  //     priorityLevel: level,
  //   );
  //
  //   getOnChainTradeSettings();
  // }

  void startWsFollow() {
   // OnChainPublicWsManager().addListener(this);

    if (address?.isNotEmpty ?? false) {
      MSXOnChainTracker.trackUserWebSocketEvent(
        topic: 'OnChain交易页订阅ticker',
        extraData: {
          'address': address,
          'timeZone': timeZoneSettingController.timezone,
        },
      );
      // OnChainPublicWsManager().addChannel(
      //     OnChainPublicTopic(OnChainPublicEvent.ticker, args: [address, timeZoneSettingController.timezone]));
      MSXOnChainTracker.trackUserWebSocketEvent(
        topic: 'OnChain交易页订阅latest',
        extraData: {
          'address': address,
          'timeZone': '没有将timeZone作为订阅参数',
        },
      );
      // OnChainPublicWsManager().addChannel(
      //     OnChainPublicTopic(OnChainPublicEvent.latest, args: [address]));
    }
    _wsSlowTimer = Timer.periodic(Duration(seconds: 1), (time) {
      wsSlowSignal.toggle();

      lastPrice = ticker?.displayPrice ?? '';
    });
    _userDataTimer = Timer.periodic(Duration(seconds: 3), (value) {
      if (MSXUserInfoManager().isLogin()) {
        getUserData();
      }
    });
  }

  // 停止订阅
  void stopWsFollow() {
   // OnChainPublicWsManager().removeListener(this);

    if (address?.isNotEmpty ?? false) {
      MSXOnChainTracker.trackUserWebSocketEvent(
        topic: 'OnChain交易页取消订阅ticker',
        extraData: {
          'address': address,
          'timeZone': timeZoneSettingController.timezone,
        },
      );
      // OnChainPublicWsManager().removeChannel(
      //     OnChainPublicTopic(OnChainPublicEvent.ticker, args: [address, timeZoneSettingController.timezone]));
      MSXOnChainTracker.trackUserWebSocketEvent(
        topic: 'OnChain交易页取消订阅latest',
        extraData: {
          'address': address,
          'timeZone': '没有将timeZone作为订阅参数',
        },
      );
      // OnChainPublicWsManager().removeChannel(
      //     OnChainPublicTopic(OnChainPublicEvent.latest, args: [address]));
    }
    _wsSlowTimer?.cancel();
    _wsSlowTimer = null;
    _userDataTimer?.cancel();
    _userDataTimer = null;

  }

  // @override
  // void didReceiveTickerData(
  //     OnChainPublicWsManager manager, MSXOnChainTickerModel data, String address) {
  //   if (address == this.address) {
  //     ticker = data;
  //   }
  //   // 流动性更新，刷新风险提示tips
  //   update([tickerDataUpdate]);
  // }


  //从sp中获取用户上次存储的市场
  Future<void> _getSPMarket() async {
    MSXOnChainQuotaModel defaultModel = await MSXOnChainQuotaApi.getUserSpSymbol();
    symbol = defaultModel.symbol;
    chain = defaultModel.chain;
    address = defaultModel.contractAddress;
  }

  void saveSymbolToCache() {
    Map<dynamic, dynamic> cache = {};

    if (address != null) {
      cache['symbol'] = symbol;
      cache['chain'] = chain;
      cache['address'] = address;
      MSXOnchainTradePrefs.setOnchainTradeSymbol(cache);
    }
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
    isFavorite.value =
        favOnChainController.checkOptionStatus(address ?? '');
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
      getSpotAssetList();
      getOnChainAssetList();
    } else {
      spotAssetList.value = [];
      onChainAssetList.value = [];
    }
  }

  //现货币种资产列表获取
  void getSpotAssetList() {
    _onChainTradeRepository.getOnChainAssetList().then((value) {
      spotAssetList.value = value ?? [];
    }).onError((error, stackTrace) {});
  }

  /// 获取链上资产列表
  void getOnChainAssetList() {
    _onChainTradeRepository.getOnChainAssetPositionList().then((value) {
      onChainAssetList.value = value ?? [];
    }).onError((error, stackTrace) {});
  }

  //当前委托单查询
  Future<void> getTradeEntrust() async {
    if (MSXUserInfoManager().isLogin()) {
      List<MSXOnChainOrderModel>? result = await _onChainTradeRepository
          .getOnChainTradeEntrust(entrustType: MSXOnChainEntrustType.current);

      currentOrderList.clear();
      if (result?.isNotEmpty ?? false) {
        currentOrderList.addAll(result!);
      }
    } else {
      currentOrderList.clear();
    }
  }

  void getUserData() {
    getTradeEntrust();
    getAssetList();
  }
}
