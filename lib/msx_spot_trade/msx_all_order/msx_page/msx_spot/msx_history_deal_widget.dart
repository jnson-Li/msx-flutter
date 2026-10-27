import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_alert/msx_spot_screen_alert.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_controller/msx_screen_controller.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_item/msx_spot/msx_history_deal_item.dart';

class MSXHistoryDealWidget extends StatefulWidget {
  const MSXHistoryDealWidget(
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
  State<MSXHistoryDealWidget> createState() => MSXHistoryDealWidgetState();
}

class MSXHistoryDealWidgetState extends State<MSXHistoryDealWidget>
    with MSXTradeChangedListener {
  late RefreshController refreshController;

  bool isLoading = true;

  ///原始数据
  List<MSXSpotDealHistoryItemModel> listData =
      <MSXSpotDealHistoryItemModel>[];

  final _stockTradeRepository = MSXStocksDataController();
  late final _spotTradeRepository = MSXSpotTradeRepository(product: widget.product);

  late final MSXTradeRepository _spotTradeWsRepository = MSXSpotTradeWsRepository(
    bizType: widget.bizType,
    product: widget.product,
    delegate: this,
  );

  MSXSpotTradeSide? _side; //方向

  late DateTime _startTime;
  late DateTime _endTime;

  //当前选择的市场
  MSXSpotMarketConfig? _currentSymbol;

  List<MSXSpotMarketConfig?>? _spotConfigList;

  @override
  Widget build(BuildContext context) {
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
      if (widget.screenController.tabIndex == 2) {
        spotScreenSelect(context,
            symbolList: _spotConfigList,
            startTime: _startTime,
            endTime: _endTime,
            side: _side,
            bizType: widget.bizType,
            hasSelectSymbol: _currentSymbol, callBack: (value) {
          value.startTime?.let((self) => _startTime = self);
          value.endTime?.let((self) => _endTime = self);
          _side = value.side;
          _currentSymbol = value.hasSelectSymbol;
          _getData(isRefresh: true);
        }, screenType: _spotTradeRepository.getScreenType(tabIndex: 2));
      }
    });
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _spotTradeWsRepository.startOrderFollow(isFollow: true);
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
    return SmartRefresher(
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
                      return MSXHistoryDealItem(
                        product: widget.product,
                        bizType: widget.bizType,
                        itemModel: listData[index],
                        isDetailPage: false,
                      );
                    },
                  ));
  }

  void _getData({bool isRefresh = false}) {
    _spotTradeRepository
        .getHistoryDeal(
            bizType: widget.bizType,
            fromId: isRefresh ? null : listData.last.tradeId,
            screenData: MSXScreenData(
              startTime: _startTime,
              endTime: _endTime,
              side: _side,
              hasSelectSymbol: _currentSymbol,
            ))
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
          refreshController.refreshCompleted();
        } else {
          refreshController.loadComplete();
          refreshController.refreshCompleted();
        }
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
