import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_stocks/msx_api/msx_stock_trade_repository.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class MSXWalletStockBillController extends GetxController
    with GetTickerProviderStateMixin
    implements MSXStockTradeChangedListener {
  RxList<MSXSpotOrderInfo> orderList = <MSXSpotOrderInfo>[].obs;

  RxString convertAmount = ''.obs;
  Rx<MSXCurrencyConfig?> currency = MSXCurrencyConfig().obs;
  RxBool isLoadBalance = true.obs;

  RxBool firstLoad = true.obs;

  ///是否显示资金
  RxBool isShowAsset = true.obs;
  String symbol = "";

  final RefreshController refreshController =
      RefreshController(initialRefresh: false);

  late final MSXBitStockTradeWsRepository _stockTradeWsRepository =
  MSXBitStockTradeWsRepository(bizType: MSXBizType.stock, delegate: this);

  @override
  void onInit() {
    super.onInit();
    _gettingStatus();
    if (MSXUserInfoManager().isLogin()) {
      _stockTradeWsRepository.startOrderFollow();
    }
  }

  void init(String symbol) async {
    this.symbol = symbol;
  }

  @override
  void onClose() {
    _stockTradeWsRepository.stopOrderFollow();
  }

  void _gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        isShowAsset.value = true;
        changeAssetStatus(isShowAsset.value);
        update();
      } else {
        isShowAsset.value = value;
        update();
      }
    });
  }

  //设置金额显示状态
  void changeAssetStatus(bool isShowAsset) {
    MSXWalletPrefs.setAssetIsEyes(isShowAsset);
    this.isShowAsset.value = isShowAsset;
    update();
  }

  //获取金额显示状态
  void gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        isShowAsset.value = true;
        changeAssetStatus(isShowAsset.value);
        update();
      } else {
        isShowAsset.value = value;
        update();
      }
    });
  }

  onRefresh() async {
    getOpenOrder();
    refreshController.refreshCompleted();
  }

  void getOpenOrder() async {
    var openOrder =
        await MSXStocksApi.getTradeEntrust(bizType: MSXBizType.stock, symbol: symbol);
    orderList.value = openOrder ?? [];
    isLoadBalance.value = false;
    update();
  }

  @override
  void didReceiveTradeAssetChangeNotices(MSXSpotBalance spotBalance) {}

  @override
  void didReceiveTradeAssetChanged(MSXAvailableAsset data) {}

  /// 监听挂单变化，撤单后如果当时列表未刷新，则后续监听刷新
  @override
  void didReceiveTradeOrderChanged(
      List<MSXSpotOrderInfo>? list,
      List<MSXSpotOrderInfo>? profitTrackList,
      MSXSpotOrderInfo? data,
      MSXBizType? bizType) {
    if (bizType == MSXBizType.stock) {
      if (list != null) {
        //监听接口会返回所有股票挂单，过滤之显示当前股票挂单
        orderList.value = list.filter((e) => e.symbol == symbol).toList();
      }
      if (data != null) {
        if (data.type == MSXSpotDoOrderModel.market ||
            data.type == MSXSpotDoOrderModel.limit) {
          var tempList = <MSXSpotOrderInfo>[];
          orderList.let((self) => tempList.addAll(self));

          if (data.state == 'NEW') {  // 新建
            int index = tempList
                .indexWhere((element) => element.orderId == data.orderId);
            if (index != -1) {
              tempList[index] = data;
            } else {
              tempList.add(data);
            }
            tempList.sort((a, b) {
              if (a.time == null && b.time == null) {
                return 0;
              } else if (a.time == null) {
                return 1;
              } else if (b.time == null) {
                return -1;
              } else {
                return b.time!.compareTo(a.time!);
              }
            });
          } else if (data.state == 'PARTIALLY_FILLED') {  // 部分填充
            int index = tempList
                .indexWhere((element) => element.orderId == data.orderId);
            if (index != -1) {
              index.let((self) => tempList[self] = data);
            } else {
              tempList.add(data);
              tempList.sort((a, b) {
                if (a.time == null && b.time == null) {
                  return 0;
                } else if (a.time == null) {
                  return 1;
                } else if (b.time == null) {
                  return -1;
                } else {
                  return b.time!.compareTo(a.time!);
                }
              },
              );
            }
          } else {
            tempList.removeWhere((element) => element.orderId == data.orderId);
          }
          orderList.value = tempList;
        }
      }
    }
  }
}
