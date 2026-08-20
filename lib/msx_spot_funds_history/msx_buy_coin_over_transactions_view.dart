import 'package:dartx/dartx_io.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_buy_coin_over_transactions_item_view.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_c2c_crypto_list_dialog.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_c2c_flitter_list_dialog.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_spot_funds_history/msx_model/msx_spot_funds_model.dart';
import 'package:msx/generated/jc_assets.dart';

///场外交易
class MSXBuyCoinOverTransactionsView extends StatefulWidget {
  const MSXBuyCoinOverTransactionsView({super.key, required this.index});

  final int index;

  @override
  State<MSXBuyCoinOverTransactionsView> createState() =>
      MSX_BuyCoinOverTransactionsViewState();
}

class MSX_BuyCoinOverTransactionsViewState
    extends State<MSXBuyCoinOverTransactionsView> {
  late int page = 1;
  late RefreshController refreshController;
  bool isLoading = true;

  late List<MSXFundingHistoryBuyCoinItem?> listData = [];
  List<MSXP2pMarketConfigModel> cryptos = []; //交易币种类型列表
  MSXP2pMarketConfigModel mSelectCrypto = MSXP2pMarketConfigModel();
  List<MSXC2cOrderStatus> orderStatus = [];
  MSXC2cOrderStatus mSelecOrderStatus = MSXC2cOrderStatus();
  int orderAll=100;

  @override
  void initState() {
    super.initState();
    refreshController = RefreshController(initialRefresh: false);
    _getData(isRefresh: true,symbol: mSelectCrypto.symbol,status:orderAll);
  }

  void _initOrderStatus() {
    orderStatus = [
      MSXC2cOrderStatus(id: orderAll, name: context.l10n().full_status),
      MSXC2cOrderStatus(id: MSXP2pOrderStatus.waitReceive.value, name: context.l10n().c2c_pending_orders),
      MSXC2cOrderStatus(id: MSXP2pOrderStatus.waitPay.value, name: context.l10n().otc_order_pay_status_two),
      MSXC2cOrderStatus(id: MSXP2pOrderStatus.waitConfirm.value, name:context.l10n().c2c_wait_confirm),
      MSXC2cOrderStatus(id: MSXP2pOrderStatus.appealing.value, name: context.l10n().otc_order_pay_status_five),
      MSXC2cOrderStatus(id: -1, name: context.l10n().c2c_time_out),
      MSXC2cOrderStatus(id: MSXP2pOrderStatus.done.value, name: context.l10n().copytrade_confirm),
      MSXC2cOrderStatus(id: MSXP2pOrderStatus.cancel.value, name: context.l10n().wallet_deposit_cancel)
    ];
    mSelecOrderStatus = orderStatus.first;
  }


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initOrderStatus();
    _getFaitPage();
  }

  void _getFaitPage() {
    try {
      //C2C优化第一期跟Nio沟通后通过CNY法币过滤加密货币
      var faitPageList = MSXP2pMarketConfigRepository()
          .getAllMarketConfig()
          .filter((element) => element.currency == 'CNY'.toLowerCase())
          .toList();
      if (faitPageList.isNotEmpty) {
        cryptos.add(MSXP2pMarketConfigModel(symbol:context.l10n().all_coin));
        cryptos.addAll(faitPageList);
      }
      mSelectCrypto = cryptos.first;
    } catch (e) {
      logger.e('$e');

    }
  }

  void _getData({bool isRefresh = false, String? symbol, int? status}) async {
    MSXSpotFundsHistoryRepository()
        .getOverTransactionsList(page, status: status, symbol: symbol)
        .then((value) {
      isLoading = false;
      List<MSXFundingHistoryBuyCoinItem?> list = [];
      value?.orders?.forEach((element) {
        var market = element.ad?.market;
        if (element.ad?.market?.contains("_") == true) {
          market = element.ad?.market
              ?.substring(0, element.ad?.market?.indexOf("_"));
        }
        var data = MSXFundingHistoryBuyCoinItem(
          id: element.id,
          dealType: MSXUserInfoManager().getUserInfo()?.userId?.toString() ==
                  element.sellUserId
              ? context.l10n().asset_seed_sell
              : context.l10n().asset_seed_buy,
          coinName: market?.toUpperCase(),
          time: DateFormat('yyyy/MM/dd HH:mm:ss').format(
              DateTime.fromMillisecondsSinceEpoch(element.createTime ?? 0)),
          amount: element.money,
          count: element.amount,
          status: getBuyCoinStatus(context, element.status),
          symbol: element.symbol,
          type: 1,
        );
        list.add(data);
      });
      if (isRefresh == true) {
        setState(() {
          listData = list;
        });
      } else {
        setState(() {
          listData.addAll(list);
        });
      }
      if (listData.isEmpty && page == 1) {
        refreshController.loadNoData();
        refreshController.refreshCompleted();
      } else {
        refreshController.loadComplete();
        refreshController.refreshCompleted();
      }
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
      setState(() {
        isLoading = false;
      });
      refreshController.refreshFailed();
      refreshController.loadComplete();
      refreshController.refreshCompleted();
    });
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        page = 1;
        _getData(
            isRefresh: true,
            symbol: mSelectCrypto.symbol,
            status: mSelecOrderStatus.id);
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChildPageLifecycleWrapper(
      index: widget.index,
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: Column(
        children: [
          _getFlitterHead(),
          Expanded(
            child: SmartRefresher(
                enablePullUp: true,
                enablePullDown: true,
                onRefresh: () {
                  page = 1;
                  _getData(
                      isRefresh: true,
                      symbol: mSelectCrypto.symbol,
                      status: mSelecOrderStatus.id);
                },
                onLoading: () {
                  page += 1;
                  _getData(
                      symbol: mSelectCrypto.symbol,
                      status: mSelecOrderStatus.id);
                },
                controller: refreshController,
                child: isLoading
                    ? const MSXSpotTraderListShimmerWidget()
                    : listData.isEmpty
                        ?  MSXEmptyDataWidget(icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),)
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: listData.length,
                            itemBuilder: (context, index) {
                              return MSXBuyCoinOverTransactionsItemView(
                                dealType: listData[index]?.dealType ?? "",
                                coinName: listData[index]?.coinName ?? "",
                                time: listData[index]?.time ?? "",
                                amount: listData[index]?.amount ?? "",
                                count: listData[index]?.count ?? "",
                                status: listData[index]?.status ?? "",
                                symbol: listData[index]?.symbol ?? "",
                                type: listData[index]?.type ?? 1,
                                itemTap: () {
                                  if (listData[index]?.type == 1) {
                                    MSXP2pRouters.goP2pOrderDetail(
                                        context, listData[index]?.id);
                                    // openP2PTradingDetail(listData[index]?.id);
                                  }
                                },
                              );
                            },
                          )),
          ),
        ],
      ),
    );
  }

  Widget _getFlitterHead() {
    return Container(
      child: SizedBox(
        height: 36,
        child: Row(
          children: [
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                showMarketCrpyto(context, mSelectCrypto, cryptos, false ,(model) {
                  setState(() {
                    mSelectCrypto = model;
                    _getData(
                        isRefresh: true,
                        symbol: mSelectCrypto.symbol,
                        status: mSelecOrderStatus.id);
                  });
                });
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(mSelectCrypto.symbol?.toUpperCase() ?? '',
                      style: context.font12().copyWith(
                          // height: 1,
                          color: context.cvColors().textSecond)),
                  const SizedBox(
                    width: 4,
                  ),
                  context.walletDropDownImage()
                ],
              ),
            ),
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                showC2cOrderStatusFilter(
                    context,
                    context.l10n().full_status,
                    mSelecOrderStatus,
                    orderStatus,
                    (model) => {
                          setState(() {
                            mSelecOrderStatus = model;
                            _getData(
                                isRefresh: true,
                                symbol: mSelectCrypto.symbol,
                                status: mSelecOrderStatus.id);
                          })
                        });
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(mSelecOrderStatus.name ?? '',
                      style: context.font12().copyWith(
                          // height: 1,
                          color: context.cvColors().textSecond)),
                  const SizedBox(
                    width: 4,
                  ),
                  context.walletDropDownImage()
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MSXShimmerWidget extends StatelessWidget {
  const MSXShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(
                width: 70,
                height: 21,
              ).intoShimmer(context),
              const SizedBox(
                width: 90,
                height: 21,
              ).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(
                width: 100,
                height: 15,
              ).intoShimmer(context),
              const SizedBox(
                width: 60,
                height: 15,
              ).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            height: 1,
            decoration: BoxDecoration(
              color: context.cvColors().bgInputBoxBg,
            ),
          ),
        ],
      ),
    );
  }
}
