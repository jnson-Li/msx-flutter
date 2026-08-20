import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_modify_order_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_add_founds_dialog.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_item/msx_spot/msx_current_order_item.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';

///现货交易页面中的当前委托页面
class MSXSpotTradeCurrentOrdering extends StatefulWidget {
  const MSXSpotTradeCurrentOrdering(
      {super.key,
      this.listData,
      this.profitTrackListData,
      this.currentSymbolConfig,
      required this.bizType,
      required this.onHide,
      required this.undoCallback,
      required this.cancelAllCallback,
      required this.symbolCallback,
      this.tickersChangeController,
      this.initCurrentMarketPrice,
      this.assets,
      required this.availableChangeController,
      required this.submitCallback,
      required this.tradeTypeChanged,
      required this.state});

  final MSXAvailableChangeController availableChangeController;

  final Map<String, MSXAvailable>? assets;

  final String? initCurrentMarketPrice;
  final MSXTickersChangeController? tickersChangeController;
  final List<MSXSpotOrderInfo>? listData;
  final List<MSXSpotOrderInfo>? profitTrackListData; //止盈止损，跟踪委托单
  //隐藏其他交易对的点击回调
  final ValueChanged<bool> onHide;

  //点击撤单的回调
  final ValueChanged<Pair<MSXSpotDoOrderModel, String?>> undoCallback;

  //撤销全部的回调
  final ValueChanged<bool> cancelAllCallback;

  //当前市场配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  //切换市场的点击回调
  final ValueChanged<String?> symbolCallback;

  /// 该组件是现货还是杠杆：SPOT:现货，LEVER:杠杆
  final MSXBizType bizType;

  ///修改订单的确定回调
  final ValueChanged<Map<String, String?>> submitCallback;

  final ValueChanged<MSXSpotDoOrderModel> tradeTypeChanged; //限价市价，止盈止损，跟踪委托的tab切换

  final int state; //默认为买 买入状态:0 or 卖出状态:1

  @override
  State<StatefulWidget> createState() {
    return MSXSpotTradeCurrentOrderingState();
  }
}

class MSXSpotTradeCurrentOrderingState
    extends State<MSXSpotTradeCurrentOrdering>
    with AutomaticKeepAliveClientMixin {
  //是否隐藏其他交易对
  bool hideOtherSymbolIn = false;

  int length = 2;
  int dataLength = 0;
  int allDataLength = 0;

  double textHeight = 16;

  List<MSXSpotOrderInfo>? listDiaPlay;
  List<MSXSpotOrderInfo>? listDiaPlayProfit;
  List<MSXSpotOrderInfo>? listDiaPlayTrack;

  MSXSpotDoOrderModel _tabType = MSXSpotDoOrderModel.market;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    MSXSpotTradePrefs.getTradeSelectOrders(bizType: widget.bizType).then((value) {
      setState(() {
        hideOtherSymbolIn = value;
      });
    });
  }

  void calculateTypeListCount() {
    var list = widget.listData;
    if (hideOtherSymbolIn) {
      list = widget.listData
          ?.filter(
              (element) => element.symbol == widget.currentSymbolConfig?.symbol)
          .toList();
    }
    listDiaPlay = list;

    var listProfit = widget.profitTrackListData
        ?.filter((element) => element.type == MSXSpotDoOrderModel.profitLoss)
        .toList();
    var listTrack = widget.profitTrackListData
        ?.filter((element) => element.type == MSXSpotDoOrderModel.tracking)
        .toList();
    if (hideOtherSymbolIn) {
      listProfit = listProfit
          ?.filter(
              (element) => element.symbol == widget.currentSymbolConfig?.symbol)
          .toList();
      listTrack = listTrack
          ?.filter(
              (element) => element.symbol == widget.currentSymbolConfig?.symbol)
          .toList();
    }
    listDiaPlayProfit = listProfit;
    listDiaPlayTrack = listTrack;
  }

  void doLength() {
    switch (_tabType) {
      case MSXSpotDoOrderModel.market:
      case MSXSpotDoOrderModel.limit:
        doLimitLength();
        break;
      case MSXSpotDoOrderModel.profitLoss:
        doProfitTrackLength(tabType: MSXSpotDoOrderModel.profitLoss);
        break;
      case MSXSpotDoOrderModel.tracking:
        doProfitTrackLength(tabType: MSXSpotDoOrderModel.tracking);
        break;
    }
  }

  void doProfitTrackLength({required MSXSpotDoOrderModel tabType}) {
    var list = widget.profitTrackListData
        ?.filter((element) => element.type == tabType)
        .toList();
    length = list?.length ?? 0 + 2;

    allDataLength = list?.length ?? 0;
    if (hideOtherSymbolIn) {
      list = list
          ?.filter(
              (element) => element.symbol == widget.currentSymbolConfig?.symbol)
          .toList();
    }
    if (tabType == MSXSpotDoOrderModel.profitLoss) {
      listDiaPlayProfit = list;
    }
    if (tabType == MSXSpotDoOrderModel.tracking) {
      listDiaPlayTrack = list;
    }
    if (list?.length != null) {
      list?.length.let((self) {
        if (self == 0) {
          length = self + length;
        } else {
          length = self + 1;
        }
        dataLength = self;
      });
    } else {
      dataLength = 0;
    }
  }

  void doLimitLength() {
    length = widget.listData?.length ?? 0 + 2;
    var list = widget.listData;
    allDataLength = list?.length ?? 0;
    if (hideOtherSymbolIn) {
      list = widget.listData
          ?.filter(
              (element) => element.symbol == widget.currentSymbolConfig?.symbol)
          .toList();
    }
    listDiaPlay = list;
    if (list?.length != null) {
      list?.length.let((self) {
        if (self == 0) {
          length = self + length;
        } else {
          length = self + 1;
        }
        dataLength = self;
      });
    } else {
      dataLength = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    calculateTypeListCount();
    doLength();
    return SliverList(
      delegate: SliverChildBuilderDelegate(_itemBuilder,
          childCount: dataLength == 0 ? 2 : dataLength + 1),
    );
  }

  Widget _hideCancelLayout() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
            child: MSXCheckboxView(
              value: hideOtherSymbolIn,
              title: context.l10n().spot_hidden_other_symbol,
              paddingTop: 0,
              textStyle: context.cvColors().textFirst.s12W400,
              size: 12,
              titleFlexible: true,
              onChanged: (value) {
                setState(() {
                  hideOtherSymbolIn = !hideOtherSymbolIn;
                });
                widget.onHide.call(hideOtherSymbolIn);
                MSXSpotTradePrefs.setTradeSelectOrders(
                    bizType: widget.bizType, select: hideOtherSymbolIn);
              },
            ),
          ),
          const SizedBox(
            width: 20,
          ),
          Visibility(
            visible: allDataLength != 0 && _tabType == MSXSpotDoOrderModel.market,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: InkWell(
              onTap: () {
                //撤销全部
                if (!hideOtherSymbolIn) {
                  widget.cancelAllCallback.call(hideOtherSymbolIn);
                } else {
                  XCMToast.warning(
                      context.l10n().spot_cancel_all_entrust_unavailable_tips);
                }
              },
              child: Container(
                  alignment: Alignment.center,
                  height: 24,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: const BorderRadius.all(Radius.circular(4))),
                  child: Text(context.l10n().spot_cancel_all,
                      style: (hideOtherSymbolIn
                              ? context.cvColors().textDisable
                              : context.cvColors().textFirst)
                          .s12W400)),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0) {
      return Column(
        children: [
          // _sortView(),
          _hideCancelLayout(),
        ],
      );
    }
    String quoteAvailable =
        getAvailableAssets(coin: widget.currentSymbolConfig?.quoteCurrency)
                ?.quoteAvailable ??
            "0";
    String baseAvailable =
        getAvailableAssets(coin: widget.currentSymbolConfig?.baseCurrency)
                ?.baseAvailable ??
            "0";
    double available = widget.state == 0
        ? quoteAvailable.toDouble()
        : baseAvailable.toDouble();
    if (dataLength == 0) {
      // 挂单列表为空
      if (!MSXUserInfoManager().isLogin() || available > 0) // 未登录或者有资产，显示空提示
        return MSXEmptyDataWidget(
          prompt: context.l10n().spot_no_entrust,
          top: 40,
          bottom: 40,
          imgWidth: 78,
          imgHeight: 78,
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
        );
      else // 无资产，显示充值划转提示
        return MSXEmptyAssetsWidget(
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
          imgWidth: 78,
          imgHeight: 78,
          onTapIncrease: () {
            // 点击可用余额后面“加号”弹出的“增加可用余额”弹窗
            // showAddBalanceDialog(
            //     context,
            //     context.l10n().increase_available_balance,
            //     widget.state == 0
            //         ? widget.currentSymbolConfig?.quoteCurrency
            //         : widget.currentSymbolConfig?.baseCurrency,
            //     bizType: widget.bizType,
            //     symbol: widget.currentSymbolConfig?.symbol);
            // 首页点击“添加资金”弹出的弹窗
            showHomeAddFoundsBottomSheet(context);
          },
          onTapTransfer: () {
            pushToTransfer(
                to: 'SPOT',
                from: 'FINANCE',
                currency: widget.state == 0
                    ? widget.currentSymbolConfig?.quoteCurrency
                    : widget.currentSymbolConfig?.baseCurrency,
                symbol: widget.currentSymbolConfig?.symbol);
          },
        );
    }

    MSXSpotOrderInfo? bean;
    switch (_tabType) {
      case MSXSpotDoOrderModel.limit:
      case MSXSpotDoOrderModel.market:
        bean = listDiaPlay?[index - 1];
        break;
      case MSXSpotDoOrderModel.profitLoss:
        bean = listDiaPlayProfit?[index - 1];
        break;
      case MSXSpotDoOrderModel.tracking:
        bean = listDiaPlayTrack?[index - 1];
        break;
    }
    return Padding(
      padding:
          EdgeInsets.only(bottom: index == dataLength ? MSXUIConstants.px_20 : 0),
      child: MSXCurrentOrderItem(
        bizType: widget.bizType,
        spotOrderInfo: bean,
        orderType: _tabType,
        symbolTap: (value) {
          widget.symbolCallback.call(bean?.symbol);
        },
        cancelTap: (value) {
          // 撤单
          widget.undoCallback(Pair(_tabType, value));
        },
        modifyTap: (value) {
          showModifyOrderDialog(context,
              spotOrderInfo: bean,
              initCurrentMarketPrice: widget.initCurrentMarketPrice,
              isCurrentMarket:
                  bean?.symbol == widget.currentSymbolConfig?.symbol,
              initPrice: bean?.price,
              initAmount: bean?.origQty,
              assets: widget.assets,
              bizType: widget.bizType,
              tickersChangeController: widget.tickersChangeController,
              availableChangeController: widget.availableChangeController,
              submitCallback: (value) {
            widget.submitCallback.call(value);
          });
        },
      ),
    );
  }

  ///获取可用，现货或者当前币种的可用资产，杠杆获取当前市场的可用资产
  MSXAvailable? getAvailableAssets({String? coin}) {
    if (widget.bizType == MSXBizType.spot) {
      return widget.assets?[coin];
    }
    return widget.assets?[widget.currentSymbolConfig?.symbol];
  }

  @override
  bool get wantKeepAlive => true;

  Widget _sortView() {
    /// 限价|市价
    String currentLimit = context.l10n().futures_current_limit;

    /// 止盈止损
    String futuresTpSl = context.l10n().futures_tp_sl;

    /// 跟踪委托
    String trackingOrders = context.l10n().futures_tracking;

    List<String> titles = [
      "$currentLimit(${listDiaPlay?.length ?? 0})",
      "$futuresTpSl(${listDiaPlayProfit?.length ?? 0})",
      "$trackingOrders(${listDiaPlayTrack?.length ?? 0})",
    ];

    //
    List<Widget> buttons = [];
    for (var i = 0; i < titles.length; i++) {
      buttons.add(_sortButton(titles[i], i, i == _tabType.value - 1));
    }
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(
        color: context.cvColors().divideSecondLine,
      ))),
      child: CustomScrollView(
        scrollDirection: Axis.horizontal,
        controller: _scrollController,
        slivers: [
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                return buttons[index];
              },
              childCount: buttons.length,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sortButton(title, index, isSelected) {
    Color bgColor = isSelected
        ? context.cvColors().mainA10
        : context.cvColors().inputBackground;
    Color textColor =
        isSelected ? context.cvColors().main : context.cvColors().blackWhiteA40;
    EdgeInsetsGeometry marginLeft = index == 0
        ? const EdgeInsets.only(left: 0)
        : const EdgeInsets.only(left: 10);
    FontWeight fontWeight = isSelected ? FontWeight.w600 : FontWeight.w400;
    return InkWell(
      onTap: () {
        setState(() {
          MSXSpotDoOrderModel.fromInt(index + 1)?.let((self) {
            _tabType = self;
            widget.tradeTypeChanged.call(self);
          });
          if (_tabType == MSXSpotDoOrderModel.tracking) {
            // 滚动到最右边
            _scrollController.jumpTo(
              _scrollController.position.maxScrollExtent,
            );
          } else if (_tabType == MSXSpotDoOrderModel.market) {
            // 滚动到最左边
            _scrollController.jumpTo(0);
          }
        });
      },
      child: Container(
        height: 26,
        margin: marginLeft,
        padding: const EdgeInsets.only(left: 10, right: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          color: bgColor,
        ),
        constraints: const BoxConstraints(
          minWidth: 72,
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: context.h5().copyWith(
                color: textColor,
                fontWeight: fontWeight,
              ),
        ),
      ),
    );
  }
}
