import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_alert/msx_spot_screen_alert.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_controller/msx_screen_controller.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_item/msx_lever/msx_history_borrow_item.dart';

class MSXHistoryBorrowWidget extends StatefulWidget {
  const MSXHistoryBorrowWidget(
      {super.key,
      required this.spotOrderType,
      required this.index,
      required this.screenController});

  final MSXSpotOrderType spotOrderType;

  final int index;

  final MSXScreenController screenController;

  @override
  State<MSXHistoryBorrowWidget> createState() => MSXHistoryBorrowWidgetState();
}

class MSXHistoryBorrowWidgetState extends State<MSXHistoryBorrowWidget> {
  late RefreshController refreshController;

  bool isLoading = true;

  ///原始数据
  List<MSXBorrowItemModel> listData = <MSXBorrowItemModel>[];

  final _spotTradeRepository = MSXSpotTradeRepository();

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
    _spotTradeRepository.getSymbolList(bizType: MSXBizType.lever).then((value) {
      _spotConfigList = value;
    });
    widget.screenController.addListener(() {
      if (widget.screenController.tabIndex == 3) {
        spotScreenSelect(context,
            symbolList: _spotConfigList,
            startTime: _startTime,
            endTime: _endTime,
            hasSelectSymbol: _currentSymbol, callBack: (value) {
          value.startTime?.let((self) => _startTime = self);
          value.endTime?.let((self) => _endTime = self);
          _currentSymbol = value.hasSelectSymbol;
          _getData(isRefresh: true);
        }, screenType: _spotTradeRepository.getScreenType(tabIndex: 3));
      }
    });
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _getData(isRefresh: true);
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
                ? const MSXEmptyDataWidget()
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: listData.length,
                    itemBuilder: (context, index) {
                      return MSXHistoryBorrowItem(
                        itemModel: listData[index],
                      );
                    },
                  ));
  }

  void _getData({bool isRefresh = false}) {
    _spotTradeRepository
        .getBorrowHistoryList(
            fromId: isRefresh ? null : listData.last.id.toString(),
            screenData: MSXScreenData(
              startTime: _startTime,
              endTime: _endTime,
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
}
