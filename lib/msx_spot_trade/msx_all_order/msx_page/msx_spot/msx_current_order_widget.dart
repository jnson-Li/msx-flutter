import 'package:dartx/dartx.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_alert/msx_spot_symbol_select_alert.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_stocks/msx_api/msx_stock_trade_repository.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_modify_order_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_item/msx_spot/msx_current_order_item.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCurrentOrderWidget extends StatefulWidget {
  const MSXCurrentOrderWidget(
      {super.key,
      required this.spotOrderType,
      required this.index,
      required this.bizType});

  final MSXSpotOrderType spotOrderType;

  final int index;

  final MSXBizType bizType;

  @override
  State<MSXCurrentOrderWidget> createState() => MSXCurrentOrderWidgetState();
}

class MSXCurrentOrderWidgetState extends State<MSXCurrentOrderWidget>
    with MSXTradeChangedListener, MSXStockTradeChangedListener {
  late RefreshController refreshController;

  bool isLoading = true;

  ///原始数据:市价，限价
  List<MSXSpotOrderInfo> listData = <MSXSpotOrderInfo>[];

  ///原始数据：止盈止损，跟踪委托
  List<MSXSpotOrderInfo> listDataProfitTrack = <MSXSpotOrderInfo>[];

  ///页面展示数据
  final List<MSXSpotOrderInfo> _pageList = <MSXSpotOrderInfo>[];

  final _stockTradeRepository = MSXStocksDataController();
  final _spotTradeRepository = MSXSpotTradeRepository();

  late final MSXTradeRepository _spotTradeWsRepository = MSXSpotTradeWsRepository(
    bizType: widget.bizType,
    delegate: this,
  );

  late final MSXBitStockTradeWsRepository _stockTradeWsRepository =
  MSXBitStockTradeWsRepository(bizType: widget.bizType, delegate: this);

  late MSXAvailableChangeController _availableChangeController;
  late MSXTickersChangeController _tickersChangeController;

  ///所有市场的可用资产
  Map<String, MSXAvailable>? _asset;

  final List<String> _directionChooseList = [];
  final List<String> _orderTypeChooseList = [];

  //当前选择的方向
  MSXSpotTradeSide? _currentSide;

  //当前选择的市场
  MSXSpotMarketConfig? _currentSymbol;

  //当前选择的订单类型：市价/限价单 ， 止盈止损，跟踪委托
  MSXSpotDoOrderModel _orderType = MSXSpotDoOrderModel.market;

  List<MSXSpotMarketConfig?>? _spotConfigList;

  @override
  Widget build(BuildContext context) {
    _directionChooseList.clear();
    _directionChooseList.add(context.l10n().all);
    _directionChooseList.add(context.l10n().flutter_buy);
    _directionChooseList.add(context.l10n().flutter_sell);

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
    _tickersChangeController = MSXTickersChangeController();
    _availableChangeController = MSXAvailableChangeController();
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
    // 股票/现货等资产监听
    if (widget.bizType == MSXBizType.stock) {
      _stockTradeWsRepository.startAssetFollow();
      _stockTradeWsRepository.startOrderFollow();
    } else {
      _spotTradeWsRepository.startAssetFollow();
    }
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        if (widget.bizType == MSXBizType.stock) {
          _stockTradeWsRepository.startAssetFollow();
          _stockTradeWsRepository.startOrderFollow();
        } else {
          _spotTradeWsRepository.startOrderFollow(isFollow: true);
          _spotTradeWsRepository.startAssetFollow();
        }

        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        if (widget.bizType == MSXBizType.stock) {
          _stockTradeWsRepository.stopOrderFollow();
          _stockTradeWsRepository.stopAssetFollow();
        } else {
          _spotTradeWsRepository.stopOrderFollow();
          _spotTradeWsRepository.stopAssetFollow();
        }
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  Widget _getBody(BuildContext context) {
    return Column(
      children: [
        _getCurrentHead(context),
        Expanded(
          child: SmartRefresher(
              enablePullUp: false,
              enablePullDown: true,
              onRefresh: () {
                if (widget.bizType == MSXBizType.stock) {
                  _stockTradeWsRepository.startOrderFollow();
                } else {
                  _spotTradeWsRepository.startOrderFollow(isFollow: true);
                }

              },
              controller: refreshController,
              child: isLoading
                  ? const MSXSpotTraderListShimmerWidget()
                  : _pageList.isEmpty
                      ? MSXEmptyDataWidget(
                          prompt: context.l10n().spot_no_entrust,
                          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: _pageList.length,
                          itemBuilder: (context, index) {
                            return MSXCurrentOrderItem(
                              bizType: widget.bizType,
                              spotOrderInfo: _pageList[index],
                              cancelTap: (value) {
                                cancelOrder(Pair(_orderType, value));
                              },
                              modifyTap: (value) {
                                showModifyOrderDialog(context,
                                    spotOrderInfo: value,
                                    isCurrentMarket: false,
                                    initPrice: value?.price,
                                    initAmount: value?.origQty,
                                    assets: _asset,
                                    tickersChangeController:
                                        _tickersChangeController,
                                    availableChangeController:
                                        _availableChangeController,
                                    submitCallback: (value) {
                                  if (widget.bizType == MSXBizType.stock) {
                                    // 撤销全部，stock不处理
                                    return;
                                  }
                                  _spotTradeRepository
                                      .modifyOrder(mapValue: value)
                                      .then((value) {
                                    XCMToast.message(
                                        context.l10n().jc_operation_successful);
                                    context.popHybrid();
                                  });
                                }, bizType: widget.bizType);
                              },
                              orderType: _orderType,
                            );
                          },
                        )),
        ),
      ],
    );
  }

  Widget _getScreenItem({required String title, required VoidCallback onTap}) {
    return InkWell(
      onTap: () {
        onTap();
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textSecond.s12W400,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 2),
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

  //当前委托的头部布局
  Widget _getCurrentHead(BuildContext context) {
    final type = widget.bizType == MSXBizType.stock ? context.l10n().all_stocks_list : context.l10n().spot_all_symbol;
    var listText = _currentSymbol?.symbol == null
        ? type
        : _currentSymbol?.displayName ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(children: [
        Expanded(
            child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ConstrainedBox(
                constraints:  BoxConstraints(maxWidth: 150),
                child: _getScreenItem(
                    title: listText,
                    onTap: () {
                      spotSymbolSelect(context,
                          symbolList: _spotConfigList,
                          hasSelectSymbol: _currentSymbol, callBack: (value) {
                            setState(() {
                              _currentSymbol = value;
                            });
                            _getConditionList();
                          });
                    }),
              ),
              const SizedBox(
                width: 18,
              ),
              _getScreenItem(
                  title: _currentSide == null
                      ? context.l10n().all_direction
                      : _currentSide == MSXSpotTradeSide.buy
                          ? context.l10n().flutter_buy
                          : context.l10n().flutter_sell,
                  onTap: () {
                    showItemChooseDialog(context,
                            list: _directionChooseList,
                            selectedIndex: _currentSide == null
                                ? 0
                                : _currentSide == MSXSpotTradeSide.buy
                                    ? 1
                                    : 2)
                        .then((value) {
                      setState(() {
                        switch (value["index"]) {
                          case 1:
                            _currentSide = MSXSpotTradeSide.buy;
                            break;
                          case 2:
                            _currentSide = MSXSpotTradeSide.sell;
                            break;
                          default:
                            _currentSide = null;
                        }
                      });
                      _getConditionList();
                    });
                  }),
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
                      _getConditionList();
                    });
                  }),
            ],
          ),
        )),
        Visibility(
          visible:
          widget.bizType != MSXBizType.stock && _pageList.isNotEmpty && _orderType == MSXSpotDoOrderModel.market,
          child: InkWell(
              onTap: () {
                // 撤销全部
                cancelAllOrder();
              },
              child: Container(
                height: 24,
                alignment: Alignment.center,
                padding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
                decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: const BorderRadius.all(Radius.circular(4))),
                child: Text(context.l10n().spot_cancel_all,
                    style: context.font12().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium)),
              )),
        ),
      ]),
    );
  }

  //撤销全部委托单
  void cancelAllOrder() {
    FocusScope.of(context).unfocus();
    showBasicDialog(
        context: context,
        title: context.l10n().hint,
        content: context.l10n().spot_cancel_all_ordering_tip,
        negativeText: context.l10n().cancel,
        positiveText: context.l10n().confirm,
        positiveOnPressed: () {
          MSXLoading.show();
          Navigator.of(context).pop();
          if (widget.bizType == MSXBizType.stock) {
            // todo: zoe
            return;
          }
          _spotTradeRepository
              .cancelAllOrder(_currentSymbol?.symbol, widget.bizType)
              .then((value) {
            XCMToast.success(context.l10n().spot_all_order_cancel); //全部订单已撤销
            MSXLoading.dismiss();
          }).onError((error, stackTrace) {
            MSXLoading.dismiss();
          });
        });
  }

  //撤单
  void cancelOrder(Pair<MSXSpotDoOrderModel, String?> value) {
    MSXLoading.show();
    _spotTradeRepository.cancelOrder(value, bizType: widget.bizType).then((value) {
      XCMToast.success(context.l10n().spot_order_canceled); //订单已撤销
      MSXLoading.dismiss();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  void _getStartOrderData({bool isRefresh = false, bool isFollow = true}) {

  }

  @override
  void didReceiveTradeAssetChangeNotices(MSXSpotBalance spotBalance) {
    if (spotBalance.bizType == widget.bizType) {
      setState(() {
        if (widget.bizType == MSXBizType.spot) {
          _asset?[spotBalance.currency ?? ''] = MSXAvailable(
            quotaCurrency: spotBalance.currency,
            quoteAvailable: spotBalance.available.toString(),
            baseCurrency: spotBalance.currency,
            baseAvailable: spotBalance.available.toString(),
          );
        }
        if (widget.bizType == MSXBizType.lever) {
          var beforeAsset = _asset?[spotBalance.symbol ?? ''];
          if (spotBalance.currency == beforeAsset?.baseCurrency) {
            beforeAsset?.baseAvailable = spotBalance.available?.toString();
          }
          if (spotBalance.currency == beforeAsset?.quotaCurrency) {
            beforeAsset?.quoteAvailable = spotBalance.available?.toString();
          }
          beforeAsset?.let((self) => _asset?[spotBalance.symbol ?? ''] = self);
        }
      });
      _availableChangeController.updateAsset(_asset);
    }
  }

  @override
  void didReceiveTradeAssetChanged(MSXAvailableAsset? data) {
    if (data?.bizType == widget.bizType) {
      setState(() {
        _asset = data?.asset;
      });
    }
  }

  /// 接收委托单
  @override
  void didReceiveTradeOrderChanged(
      List<MSXSpotOrderInfo>? list,
      List<MSXSpotOrderInfo>? profitTrackList,
      MSXSpotOrderInfo? data,
      MSXBizType? bizType) {

    isLoading = false;
    refreshController.refreshCompleted();
    if (bizType == widget.bizType) {
      if (list != null) {
        listData = list;
        _getConditionList();
      }
      if (profitTrackList != null) {
        listDataProfitTrack = profitTrackList;
        _getConditionList();
      }
      if (data != null) {
        if (data.type == MSXSpotDoOrderModel.market ||
            data.type == MSXSpotDoOrderModel.limit) {
          var tempList = <MSXSpotOrderInfo>[];
          listData.let((self) => tempList.addAll(self));

          if (data.state == 'NEW') {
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
          } else if (data.state == 'PARTIALLY_FILLED') {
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
              });
            }
          } else {
            tempList.removeWhere((element) => element.orderId == data.orderId);
          }

          listData = tempList;
        }
        if (data.type == MSXSpotDoOrderModel.profitLoss ||
            data.type == MSXSpotDoOrderModel.tracking) {
          var tempList = <MSXSpotOrderInfo>[];
          listDataProfitTrack.let((self) => tempList.addAll(self));

          if (data.state == 'NEW') {
            int index = tempList.indexWhere((element) => element.id == data.id);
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
          } else {
            tempList.removeWhere((element) => element.id == data.id);
          }

          listDataProfitTrack = tempList;
        }
        _getConditionList();
      }
    }
  }

  void _getConditionList() {
    if (_orderType == MSXSpotDoOrderModel.market) {
      var list = listData.filter((element) {
        return (_currentSymbol?.symbol == null
                ? true
                : element.symbol == _currentSymbol?.symbol) &&
            (_currentSide == null ? true : element.side == _currentSide);
      }).toList();
      _pageList.clear();
      setState(() {
        _pageList.addAll(list);
      });
    } else {
      var list = listDataProfitTrack.filter((element) {
        return (_currentSymbol?.symbol == null
                ? true
                : element.symbol == _currentSymbol?.symbol) &&
            (_currentSide == null ? true : element.side == _currentSide) &&
            element.type == _orderType;
      }).toList();
      _pageList.clear();
      setState(() {
        _pageList.addAll(list);
      });
    }
  }
}
