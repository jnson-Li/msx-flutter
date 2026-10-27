import 'dart:async';

import 'package:msx/msx_apis/msx_third_pay/msx_pay_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_buy_coin_partners_item_view.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_flitter_list_dialog.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_selector_dialog.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_spot_funds_history/msx_model/msx_spot_funds_model.dart';
import 'package:msx/generated/jc_assets.dart';

/// 第三方支付
class MSXBuyCoinThirdPartyPaymentsView extends StatefulWidget {
  const MSXBuyCoinThirdPartyPaymentsView({super.key, required this.index});

  final int index;

  @override
  State<MSXBuyCoinThirdPartyPaymentsView> createState() =>
      MSX_BuyCoinThirdPartyPaymentsViewState();
}

class MSX_BuyCoinThirdPartyPaymentsViewState
    extends State<MSXBuyCoinThirdPartyPaymentsView> {
  late int page = 1;
  late MSXThirdPartyChannelModelSelector channel =
      MSXThirdPartyChannelModelSelector();
  late RefreshController refreshController;
  bool isLoading = true;
  late List<MSXThirdPartyChannelModelSelector> listChannelData = [];
  late List<MSXFundingHistoryBuyCoinItem?> listData = [];
  var pages = <Widget>[];

  final _payRepository = MSXPayRepository();

  //加密货币
  List<MSXPayFiatModelSelector> fiatList = [];
  MSXPayFiatModelSelector currentFiat = MSXPayFiatModelSelector();

  //支付法币
  List<MSXPayCryptosModelSelector> cryptoList = [];
  MSXPayCryptosModelSelector currentCrypto = MSXPayCryptosModelSelector();

  //买卖币
  List<MSXThirdPayFiltrTradeType> buySellCoinsList = [];
  late MSXThirdPayFiltrTradeType currentCoinType = MSXThirdPayFiltrTradeType();

  //订单状态
  List<MSXThirdPayFilterStatus> payOrderState = [];
  late MSXThirdPayFilterStatus currentOrderState = MSXThirdPayFilterStatus();

  //输入框控制器
  TextEditingController _seachController = TextEditingController();

  @override
  void initState() {
    super.initState();
    refreshController = RefreshController(initialRefresh: false);
    getList();
  }

  void _getData({bool isRefresh = false, bool isShowLoadDialog = false}) async {
    if (isShowLoadDialog) {
      MSXLoading.show();
    }
    MSXSpotFundsHistoryRepository()
        .getThirdPartyList(
            page,
            channel.channelId,
            _seachController.text,
            currentFiat.fiatId,
            currentCrypto.cryptoId,
            currentOrderState.thirdPayTradeType,
            currentCoinType.thirdPayTradeType)
        .then((value) {
      isLoading = false;
      List<MSXFundingHistoryBuyCoinItem> list = [];
      value?.items?.forEach((element) {
        var data = MSXFundingHistoryBuyCoinItem(
          id: element.id.toString(),
          dealType: element.orderType,
          coinName: element.crypto?.toUpperCase(),
          time: DateFormat('yyyy/MM/dd HH:mm:ss').format(
              DateTime.fromMillisecondsSinceEpoch(element.createdTime ?? 0)),
          amount: element.fiatAmount.toString(),
          fiatUnit: element.fiat,
          count: element.cryptoAmount.toString(),
          cryptoUnit: element.crypto,
          channel: element.channel,
          status: element.status,
          symbol: element.fiat,
          type: 2,
        );
        list.add(data);
      });
      if (isShowLoadDialog) {
        MSXLoading.dismiss();
      }
      if (isRefresh == true) {
        setState(() {
          listData = list;
        });
      } else {
        setState(() {
          listData.addAll(list);
        });
      }
      if (value?.totalCount == listData.length) {
        refreshController.loadNoData();
        refreshController.refreshCompleted();
      } else {
        refreshController.loadComplete();
        refreshController.refreshCompleted();
      }
    }).onError((error, stackTrace) {
      setState(() {
        isLoading = false;
      });
      refreshController.refreshFailed();
      refreshController.loadComplete();
      refreshController.refreshCompleted();
    });
  }

  void getList() async {
    List<MSXPayFiatModelSelector> tempPayModels =
        await _payRepository.getThirdPayFiatListSelector();
    List<MSXPayCryptosModelSelector> tempCryptos =
        await _payRepository.getThirdPayCryptosListSelector();
    List<MSXThirdPartyChannelModelSelector> channels =
        await MSXSpotFundsHistoryRepository().getThirdPartyChannelSelecter();
    listChannelData.add(MSXThirdPartyChannelModelSelector(
        channel: context.l10n().third_party_channels));
    if (channels.isNotEmpty) {
      listChannelData.addAll(channels);
    }
    fiatList.add(MSXPayFiatModelSelector(fiat: context.l10n().legal_tender));
    if (tempPayModels.isNotEmpty) {
      fiatList.addAll(tempPayModels);
    }
    cryptoList.add(MSXPayCryptosModelSelector(crypto: context.l10n().cryptos));
    if (tempCryptos.isNotEmpty) {
      cryptoList.addAll(tempCryptos);
    }
    //初始化接口传参数
    channel = listChannelData.first;
    currentFiat = fiatList.first;
    currentCrypto = cryptoList.first;
    _initFlitter();
    _getData(isRefresh: true);
  }

  /**
   * 跳转第三方支付
   */
  void toThirdPayUrl(String orderId) async {
    MSXLoading.show();
    var thirdPayOrderDetail =
        await _payRepository.getThirdPayOrderDetail(orderId);
    if (thirdPayOrderDetail.redirectUrl != null) {
      MSXLoading.dismiss();
      pushToWebViewDelHandleMethod(url: thirdPayOrderDetail.redirectUrl);
    }
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        // _getData(isRefresh: true);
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

  /**
   * 初始化本地过滤内容
   */
  void _initFlitter() async {
    buySellCoinsList = [
      MSXThirdPayFiltrTradeType(
          thirdPayTradeType: MSXThirdPayTradeType.buy,
          name: context.l10n().wallet_buycoin),
      MSXThirdPayFiltrTradeType(
          thirdPayTradeType: MSXThirdPayTradeType.sell,
          name: context.l10n().wallet_sellcoin)
    ];
    currentCoinType = buySellCoinsList.first;
    payOrderState = [
      MSXThirdPayFilterStatus(
          thirdPayTradeType: MSXThirdPayStatus.all,
          name: context.l10n().wallet_filte_all),
      MSXThirdPayFilterStatus(
          thirdPayTradeType: MSXThirdPayStatus.PENDING,
          name: context.l10n().wallet_deposit_pending),
      MSXThirdPayFilterStatus(
          thirdPayTradeType: MSXThirdPayStatus.FAILED,
          name: context.l10n().closed),
      MSXThirdPayFilterStatus(
          thirdPayTradeType: MSXThirdPayStatus.COMPLETED,
          name: context.l10n().wallet_deposit_succeed)
    ];
    currentOrderState = payOrderState.first;
  }

  @override
  Widget build(BuildContext context) {
    return ChildPageLifecycleWrapper(
      index: widget.index,
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: Column(
        children: [
          getC2CHeader(),
          const MSXCommonDividerLine(),
          Expanded(
              child: SmartRefresher(
                  enablePullUp: true,
                  enablePullDown: true,
                  onRefresh: () {
                    page = 1;
                    _getData(
                      isRefresh: true,
                    );
                  },
                  onLoading: () {
                    page += 1;
                    _getData();
                  },
                  controller: refreshController,
                  child: isLoading
                      ? const MSXSpotTraderListShimmerWidget()
                      : listData.isEmpty
                          ? MSXEmptyDataWidget(icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),)
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: listData.length,
                              itemBuilder: (context, index) {
                                return MSXBuyCoinPartnersItemView(
                                  orderId: listData[index]?.id ?? "",
                                  dealType: listData[index]?.dealType ?? "",
                                  coinName: listData[index]?.coinName ?? "",
                                  time: listData[index]?.time ?? "",
                                  amount: listData[index]?.amount ?? "",
                                  fiatUnit: listData[index]?.fiatUnit ?? "",
                                  count: listData[index]?.count ?? "",
                                  crptoUnit: listData[index]?.cryptoUnit ?? "",
                                  status: listData[index]?.status ?? "",
                                  symbol: listData[index]?.symbol ?? "",
                                  type: listData[index]?.type ?? 1,
                                  channel: listData[index]?.channel ?? "",
                                  itemTap: () {},
                                  toPayFuncation: (orderId) {
                                    toThirdPayUrl(orderId);
                                  },
                                );
                              },
                            )))
        ],
      ),
    );
  }

  /**
   * 合作方买币顶部区域
   */
  Widget getC2CHeader() {
    return Padding(
      padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 12),
      child: isLoading
          ? const MSXShimmerWidget()
          : Column(
              children: [
                Container(
                  height: 36.0,
                  decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius:
                          const BorderRadius.all(Radius.circular(100.0))),
                  child: Center(
                    child: TextField(
                        controller: _seachController,
                        textAlign: TextAlign.left,
                        style: context.font16().copyWith(
                              color: context.cvColors().textFirst,
                            ),
                        textAlignVertical: TextAlignVertical.center,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          hintText: context.l10n().seach_matches_key,
                          hintStyle: context.font16().copyWith(
                                color:
                                    context.cvColors().textDisable,
                              ),
                          suffixIconConstraints:
                              const BoxConstraints(maxHeight: 16),
                          prefixIconConstraints:
                              const BoxConstraints(maxHeight: 16),
                          prefixIcon: Container(
                              margin: const EdgeInsets.only(left: 8, right: 8),
                              child: SvgPicture.asset(
                                context.asset(
                                    MsximageAsset.assetSvgMsxThirdIcThirdPaySeach),
                                width: 16,
                                height: 16,
                              )),
                        ),
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) {
                          _getData(isRefresh: true, isShowLoadDialog: true);
                        }),
                  ),
                ),
                const SizedBox(
                  height: 20.0,
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () {
                          showTradeTypeFlitters(
                              context,
                              context.l10n().order_type,
                              currentCoinType,
                              buySellCoinsList,
                              (model) => {
                                    setState(() {
                                      currentCoinType = model;
                                      _getData(
                                          isRefresh: true,
                                          isShowLoadDialog: true);
                                    })
                                  });
                        },
                        child: Row(
                          children: [
                            Text(
                              currentCoinType.name ?? '',
                              style: context.font14(),
                            ),
                            const SizedBox(
                              width: 6,
                            ),
                            SvgPicture.asset(
                                MsximageAsset.assetSvgMsxThirdIconBuyCoinDropDown)
                          ],
                        ),
                      ),
                      const SizedBox(
                        width: 24,
                      ),
                      InkWell(
                        onTap: () {
                          showStatusFlitters(
                              context,
                              context.l10n().finance_order_status,
                              currentOrderState,
                              payOrderState,
                              (model) => {
                                    setState(() {
                                      currentOrderState = model;
                                      _getData(
                                          isRefresh: true,
                                          isShowLoadDialog: true);
                                    })
                                  });
                        },
                        child: Row(
                          children: [
                            Text(
                              currentOrderState.name ?? '',
                              style: context.font14(),
                            ),
                            const SizedBox(
                              width: 6,
                            ),
                            SvgPicture.asset(
                                MsximageAsset.assetSvgMsxThirdIconBuyCoinDropDown)
                          ],
                        ),
                      ),
                      const SizedBox(
                        width: 24,
                      ),
                      InkWell(
                        onTap: () {
                          showChannelSelector(
                              context,
                              context.l10n().third_party_channels,
                              channel,
                              listChannelData,
                              (model) => {
                                    setState(() {
                                      channel = model;
                                      _getData(
                                          isRefresh: true,
                                          isShowLoadDialog: true);
                                    })
                                  });
                        },
                        child: Row(
                          children: [
                            Text(
                              channel.channel ?? '',
                              style: context.font14(),
                            ),
                            const SizedBox(
                              width: 6,
                            ),
                            SvgPicture.asset(
                                MsximageAsset.assetSvgMsxThirdIconBuyCoinDropDown)
                          ],
                        ),
                      ),
                      const SizedBox(
                        width: 24,
                      ),
                      InkWell(
                        onTap: () {
                          showCryptoistSelctor(
                              context,
                              context.l10n().select_cryptos,
                              currentCrypto,
                              cryptoList,
                              (model) => {
                                    setState(() {
                                      currentCrypto = model;
                                      _getData(
                                          isRefresh: true,
                                          isShowLoadDialog: true);
                                    })
                                  });
                        },
                        child: Row(
                          children: [
                            Text(
                              currentCrypto.crypto ?? '',
                              style: context.font14(),
                            ),
                            const SizedBox(
                              width: 6,
                            ),
                            SvgPicture.asset(
                                MsximageAsset.assetSvgMsxThirdIconBuyCoinDropDown)
                          ],
                        ),
                      ),
                      const SizedBox(
                        width: 24,
                      ),
                      InkWell(
                        onTap: () {
                          showFiatSelector(
                              context,
                              context.l10n().choose_fiat_currency,
                              currentFiat,
                              fiatList,
                              (model) => {
                                    setState(() {
                                      currentFiat = model;
                                      _getData(
                                          isRefresh: true,
                                          isShowLoadDialog: true);
                                    })
                                  });
                        },
                        child: Row(
                          children: [
                            Text(
                              currentFiat.fiat ?? '',
                              style: context.font14(),
                            ),
                            const SizedBox(
                              width: 6,
                            ),
                            SvgPicture.asset(
                                MsximageAsset.assetSvgMsxThirdIconBuyCoinDropDown)
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 12.0,
                )
              ],
            ),
    );
  }
}

class MSXShimmerWidget extends StatelessWidget {
  const MSXShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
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
