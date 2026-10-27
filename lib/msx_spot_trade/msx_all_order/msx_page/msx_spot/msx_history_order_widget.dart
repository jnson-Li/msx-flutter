import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_alert/msx_spot_screen_alert.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_alert/msx_spot_symbol_select_alert.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_controller/msx_screen_controller.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_item/msx_spot/msx_history_order_item.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXHistoryOrderWidget extends StatefulWidget {
  const MSXHistoryOrderWidget(
      {super.key,
      this.product = MSXSpotProduct.spot,
      required this.spotOrderType,
      required this.index,
      required this.bizType,
      required this.screenController});

  final MSXSpotOrderType spotOrderType;

  final int index;

  final MSXBizType bizType;
  final MSXSpotProduct product;

  final MSXScreenController screenController;

  @override
  State<MSXHistoryOrderWidget> createState() => MSXHistoryOrderWidgetState();
}

class MSXHistoryOrderWidgetState extends State<MSXHistoryOrderWidget>
    with MSXTradeChangedListener {
  late RefreshController refreshController;

  bool isLoading = true;

  ///原始数据
  List<MSXSpotOrderInfo> listData = <MSXSpotOrderInfo>[];

  final _stockTradeRepository = MSXStocksDataController();
  late final _spotTradeRepository = MSXSpotTradeRepository(product: widget.product);

  late final MSXTradeRepository _spotTradeWsRepository = MSXSpotTradeWsRepository(
    bizType: widget.bizType,
    product: widget.product,
    delegate: this,
  );

  //隐藏已撤销/已过期
  bool _isHideCancel = true;

  MSXSpotTradeSide? _side; //方向
  // MSXOrderType? _orderType; //订单类型
  // MSXOrderStatus? _orderStatus; //订单状态

  late DateTime _startTime;
  late DateTime _endTime;

  //当前选择的市场
  MSXSpotMarketConfig? _currentSymbol;

  List<MSXSpotMarketConfig?>? _spotConfigList;

  //当前选择的订单类型：市价/限价单 ， 止盈止损，跟踪委托
  MSXSpotDoOrderModel _orderType = MSXSpotDoOrderModel.market;

  final List<String> _orderTypeChooseList = [];

  @override
  Widget build(BuildContext context) {
    _orderTypeChooseList.clear();
    _orderTypeChooseList.add(context.l10n().futures_current_limit);
    return ChildPageLifecycleWrapper(
      index: widget.index,
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: _getBody(context),
    );
  }

  @override
  void initState() {
    super.initState();
    var last30 = getSubtractDay(30);
    _startTime = last30.first;
    _endTime = last30.second;
    refreshController = RefreshController(initialRefresh: false);
    if (widget.bizType == MSXBizType.stock) {
      _stockTradeRepository.updateStockSymbolList().then((value) {
        _spotConfigList = value?.symbols;
      });
    } else {
      _spotTradeRepository.getSymbolList(bizType: widget.bizType).then((value) {
        _spotConfigList = value;
      });
    }

    widget.screenController.addListener(() {
      if (widget.screenController.tabIndex == 1) {
        spotScreenSelect(context,
            symbolList: _spotConfigList,
            startTime: _startTime,
            endTime: _endTime,
            bizType: widget.bizType,
            // orderType: _orderType,
            // orderStatus: _orderStatus,
            side: _side,
            hasSelectSymbol: _currentSymbol, callBack: (value) {
          value.startTime?.let((self) => _startTime = self);
          value.endTime?.let((self) => _endTime = self);
          // _orderStatus = value.orderStatus;
          // _orderType = value.orderType;
          _side = value.side;
          _currentSymbol = value.hasSelectSymbol;
          _getData(isRefresh: true);
        }, screenType: _spotTradeRepository.getScreenType(tabIndex: 1));
      }
    });
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        MSXSpotTradePrefs.getTradeHistorySelectCancelBtn().then((value) {
          setState(() {
            _isHideCancel = value;
          });
          _spotTradeWsRepository.startOrderFollow(isFollow: true);
        });
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _spotTradeWsRepository.stopOrderFollow();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  Widget _getBody(BuildContext context) {
    return Column(
      children: [
        _getHistoryHead(context),
        Expanded(
          child: SmartRefresher(
              enablePullUp: widget.spotOrderType != MSXSpotOrderType.current,
              enablePullDown: true,
              onRefresh: () {
                _getData(
                  isRefresh: true,
                );
              },
              onLoading: () {
                _getData();
              },
              controller: refreshController,
              child: isLoading
                  ? const MSXSpotTraderListShimmerWidget()
                  : listData.isEmpty
                      ? MSXEmptyDataWidget(
                          prompt: context.l10n().spot_no_entrust,
                          icon: context.asset(
                            MsximageAsset.assetSvgMsxSpotEmptyOrder,
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: listData.length,
                          itemBuilder: (context, index) {
                            return MSXHistoryOrderItem(
                              product: widget.product,
                              bizType: widget.bizType,
                              spotOrderInfo: listData[index],
                              itemTap: () {
                                MSXRouterManifest.historyOrderDetailPage(context,
                                    bizType: widget.bizType,
                                    product: widget.product,
                                    spotOrderInfo: listData[index]);
                              },
                            );
                          },
                        )),
        ),
      ],
    );
  }

  //历史委托的头部布局
  Widget _getHistoryHead(BuildContext context) {
    var listTitle = widget.bizType == MSXBizType.stock ? context.l10n().all_stocks_list : context.l10n().spot_all_symbol;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                  child: Row(children: [
                    ConstrainedBox(
                      constraints:  const BoxConstraints(maxWidth: 100),
                      child:
                      _getScreenItem(
                          title: _currentSymbol?.symbol == null
                              ? listTitle
                              : _currentSymbol?.displayName ?? '',
                          onTap: () {
                            spotSymbolSelect(context,
                                symbolList: _spotConfigList,
                                hasSelectSymbol: _currentSymbol, callBack: (value) {
                                  setState(() {
                                    _currentSymbol = value;
                                  });
                                  _getData(isRefresh: true);
                                });
                          }),
                    ),
                    const SizedBox(
                      width: 18,
                    ),
                    _getScreenItem(
                        title: _orderType == MSXSpotDoOrderModel.market
                            ? context.l10n().futures_current_limit
                            : _orderType == MSXSpotDoOrderModel.profitLoss
                            ? context.l10n().futures_tp_sl
                            : context.l10n().futures_tracking,
                        onTap: () {
                          showItemChooseDialog(context,
                              list: _orderTypeChooseList,
                              selectedIndex: _orderType == MSXSpotDoOrderModel.market
                                  ? 0
                                  : _orderType == MSXSpotDoOrderModel.profitLoss
                                  ? 1
                                  : 2)
                              .then((value) {
                            setState(() {
                              switch (value["index"]) {
                                case 1:
                                  _orderType = MSXSpotDoOrderModel.profitLoss;
                                  break;
                                case 2:
                                  _orderType = MSXSpotDoOrderModel.tracking;
                                  break;
                                default:
                                  _orderType = MSXSpotDoOrderModel.market;
                              }
                            });
                            _getData(isRefresh: true);
                          });
                        }),
                  ],)
              ),

              // Spacer(),
              const SizedBox(
                width: 18,
              ),
              MSXCheckboxView(
                size: 12,
                value: _isHideCancel,
                onChanged: (value) {
                  value?.let((self) {
                    setState(() {
                      _isHideCancel = self;
                    });
                    MSXSpotTradePrefs.setTradeHistorySelectCancelBtn(select: _isHideCancel);
                    _getData(isRefresh: true);
                  });
                },
                title: context.l10n().spot_hide_cancel,
                textStyle: context.h5().copyWith(color: context.cvColors().textSecond),
              ),
            ],
          ),
          const SizedBox(
            height: 12,
          ),
          
        ],
      ),
    );
  }

  void _getData({bool isRefresh = false}) {
    _spotTradeRepository
        .getSpotHistoryList(
            bizType: widget.bizType,
            type: _orderType,
            fromId: isRefresh
                ? null
                : _orderType == MSXSpotDoOrderModel.market
                    ? listData.last.orderId
                    : listData.last.id,
            screenData: MSXScreenData(
              startTime: _startTime,
              endTime: _endTime,
              // orderStatus: _orderStatus,
              // orderType: _orderType,
              side: _side,
              hasSelectSymbol: _currentSymbol,
            ),
            hiddenCanceled: _isHideCancel)
        .then((value) {
      isLoading = false;
      if (value?.hasPrev == false) {
        refreshController.refreshCompleted(
            resetFooterState: value?.hasNext == true);
        setState(() {
          value?.items?.let((self) => listData = self);
        });
      } else {
        setState(() {
          value?.items?.let((self) => listData.addAll(self));
        });
        if (value?.hasNext == false) {
          refreshController.loadNoData();
        } else {
          refreshController.loadComplete();
        }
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

  Widget _getScreenItem({required String title, required VoidCallback onTap}) {
    return InkWell(
      onTap: () {
        onTap();
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.h5().copyWith(color: context.cvColors().textSecond),
                ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 3),
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsIconArrowDown, noDark: true),
              width: 12,
              height: 12,
              colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn),
            ),
          )
        ],
      ),
    );
  }

  @override
  void didReceiveTradeOrderChanged(
      List<MSXSpotOrderInfo>? list,
      List<MSXSpotOrderInfo>? profitTrackList,
      MSXSpotOrderInfo? data,
      MSXBizType? bizType) {
    _getData(isRefresh: true);
  }

  @override
  void didReceiveTradeAssetChangeNotices(MSXSpotBalance spotBalance) {}

  @override
  void didReceiveTradeAssetChanged(MSXAvailableAsset data) {}
}
