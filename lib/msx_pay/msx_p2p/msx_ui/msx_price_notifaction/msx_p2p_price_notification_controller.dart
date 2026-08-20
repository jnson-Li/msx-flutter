import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:get/get.dart';

import 'package:msx/msx_pay/msx_p2p/msx_commons/msx_p2p_keys.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_data_store.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_model/msx_p2p_price_notify_model.dart';

class MSXP2pPriceNotificationController extends GetxController {
  final _p2pRepository = MSXP2pRepository();
  List<MSXP2pMarketConfigModel> crypto2FiatList = []; //交易币种类型列表
  List<MSXCurrencyListModel>? allCurrencyList; //法币总列表
  List<MSXCurrencyListModel>? userCurrencyList; //用户可用法币列表
  String? currentFait; //当前法币
  List<MSXP2pMarketConfigModel> pageList = []; //交易币种类型列表
  bool isNeedRefershPriceNotificationPageWhenVisible = false;
  MSXUserInfoModel? userInfoModel;

  List<MSXP2pMarketConfigModel>? coinUnit;
  MSXP2pMarketConfigModel selectCoinUnit = MSXP2pMarketConfigModel();

  @override
  void onInit() async {
    super.onInit();
    userInfoModel = await MSXUserInfoManager().getUserInfo();
  }

  Future setupCreateNotificationPriceNeedData() async {
    await getCurrency();
    await setShowFait();
    // p2pMarketRequest();
  }

  Future<List<MSXP2pPriceNotifyModel>> getPriceNotifyList(
      int pageIndex, int pageSize) async {
    // return [
    //   MSXP2pPriceNotifyModel(
    //       id: 1, tradeType: 1, crypto: 'usdt', fiat: 'zz', price: 12312)
    // ];

    final result = await _p2pRepository.getPriceNotifyList(pageIndex, pageSize);
    return result ?? [];
  }

  Future<MSXP2pPriceNotifyModel?> getMarketPriceCrypto2fiat(int tradeType,
      String crypto, String fiat, ApiErrorHandler? apiErrorHandler) async {
    final result = await _p2pRepository.getMarketPriceCrypto2fiat(
        tradeType, crypto, fiat, apiErrorHandler);
    return result;
  }

  Future getCurrency() async {
    final value = await _p2pRepository.getCurrencyList();
    allCurrencyList =
        (value ?? []).where((e) => e.enName?.toLowerCase() != 'all').toList();
    ;
    final reuslt = await _p2pRepository.getUserCurrencyList();
    var filterList = reuslt
        ?.filter((element) =>
            allCurrencyList
                ?.firstWhereOrNull((e) => e.enName == element.enName) !=
            null)
        .toList();
    userCurrencyList = filterList;
    if (userCurrencyList != null) {
      userCurrencyList = userCurrencyList!
          .where((e) => e.enName?.toLowerCase() != 'all')
          .toList();
    }
  }

  //刚打开页面，取用户选择法币的缓存里的法币，如果没有，则取用户可用的里的
  Future setShowFait() async {
    if (allCurrencyList != null && allCurrencyList?.isNotEmpty == true) {
      var value = await GetLocalPriceNotificationP2pFait();
      if (value.isNotNullOrEmpty && value!.toLowerCase() == 'all') {
        value = null;
      }
      if (value.isNotNullOrEmpty) {
        if (allCurrencyList?.any((element) => element.enName == value) ==
            true) {
          currentFait = value;
        } else {
          currentFait = allCurrencyList
              ?.firstWhereOrNull((element) => element.enName == 'CNY')
              ?.enName;
          if (currentFait == null) {
            currentFait = allCurrencyList?[0].enName;
          }
        }
      } else {
        currentFait = allCurrencyList
            ?.firstWhereOrNull((element) => element.enName == 'CNY')
            ?.enName;
        if (currentFait == null) {
          currentFait = allCurrencyList?[0].enName;
        }
      }
      getFaitPage(fait: currentFait);
    } else {
      var usdM = allCurrencyList
          ?.firstWhereOrNull((element) => element.enName == 'USD');
      if (usdM != null) {
        currentFait = usdM.enName;
      } else {
        if (allCurrencyList != null && allCurrencyList?.isNotEmpty == true) {
          currentFait = allCurrencyList?[0].enName;
        } else {
          currentFait = 'USD';
        }
      }
      getFaitPage(fait: currentFait);
    }
  }

  void getFaitPage({String? fait}) {
    var faitPageList = MSXP2pMarketConfigRepository()
        .getAllMarketConfig()
        .filter((element) => element.currency == fait?.toLowerCase())
        .toList();
    pageList = faitPageList;
    _setPageData(mPageList: faitPageList);
  }

  void _setPageData({List<MSXP2pMarketConfigModel>? mPageList}) {
    if (mPageList != null) {
      coinUnit = mPageList;
      coinUnit = setCrpytoBgColor(coinUnit!);
      selectCoinUnit = coinUnit!.first;
    }
    // _pages = List.generate(_pageList!.length,
    //     (index) => _getBody(market: _pageList?[index].market));
    // WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
    //   _refreshPageController.toRefreshPageData(mSymbol: selectCoinUnit.market);
    //   _getTradeType();
    // });
    // }
  }

  List<MSXP2pMarketConfigModel> setCrpytoBgColor(
      List<MSXP2pMarketConfigModel> cryptos) {
    for (int i = 0; i < cryptos.length; i++) {
      MSXP2pMarketConfigModel model = cryptos[i];
      model.colorCode = colorCodes[i % 5];
    }
    return cryptos;
  }

  Future<bool> createPriceNotify({
    required String crypto,
    required String fiat,
    required int tradeType,
    required double price,
  }) async {
    return await _p2pRepository.createPriceNotify(
        crypto: crypto, fiat: fiat, tradeType: tradeType, price: price);
  }

  Future<bool> removePriceNotify(int? id) async {
    return await _p2pRepository.removePriceNotify(id);
  }
}
