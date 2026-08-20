
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_index_model.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_infors_cell_title.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_infors_screen_view.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_risk_fund_cell.dart';

class MSXJCFuturesContractIndexList extends ConsumerStatefulWidget {
  const MSXJCFuturesContractIndexList({
    super.key,
    required this.coinType,
    required this.symbol,
  });

  //
  final MSXKlineMarketType coinType;
  //
  final String symbol;

  @override
  ConsumerState<MSXJCFuturesContractIndexList> createState() => MSX_JCFuturesContractIndexListState();
}

class MSX_JCFuturesContractIndexListState extends ConsumerState<MSXJCFuturesContractIndexList> {

  //
  late MSXKlineMarketType _coinType = widget.coinType;
  // 合约市场配置
  List<MSXFuturesSymbolModel> get _allSymbolList {
    final allSymbolList = ref.read(futuresStateProvider(type: _coinType)).allSymbolList;
    return allSymbolList;
  }
  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }
  //
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }
  //
  late String _symbol = widget.symbol;
  //
  final _refreshController = RefreshController(initialRefresh: false);
  //
  final _controller = ScrollController(keepScrollOffset: false);
  // 等待加载数据
  late bool _isWaitingLoad = true;
  //
  final List<MSXIndexRoot> _dataArray = [];
  // 是否有下一页
  late bool _hasNextPage = false;
  //
  late MSXJCCoinSelectedPrice _priceType = MSXJCCoinSelectedPrice.INDEX;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    _refreshController.dispose();
    _controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = 46;
    return MSXKeepAliveWrapper(
      child: _isWaitingLoad ? _shimmerWidget() :
      SizedBox(
        height: double.infinity,
        child: Column(
          children: [
            MSXJCFuturesInforsScreenView(
              height: screenHeight,
              coinType: _coinType,
              symbol: _symbol,
              priceType: _priceType,
              coinTypeOnChanged: (coinType) {
                setState(() async {
                  _coinType = coinType;
                  if (_allSymbolList.isEmpty) {
                    await _refreshAllSymbolList();
                  }
                  final symbol = _allSymbolList.first.symbol;
                  _symbol = symbol;
                  _refreshData(isRefresh: true);
                });
              },
              symbolOnChanged: (infoItem) {
                final symbol = infoItem.symbol;
                _symbol = symbol;
                _refreshData(isRefresh: true);
              },
              priceTypeOnChanged: (priceType){
                _priceType = priceType;
                _refreshData(isRefresh: true);
              },
            ),
            Expanded(
                child: Stack(
                  children: [
                    SmartRefresher(
                        enablePullUp: _hasNextPage,
                        enablePullDown: true,
                        onRefresh: () {
                          _refreshData(isRefresh: true);
                        },
                        onLoading: () {
                          _refreshData(isRefresh: false);
                        },
                        controller: _refreshController,
                        child: ListView.builder(
                            padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
                            controller: _controller,
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: _dataArray.length + 1,
                            itemBuilder: _itemBuilder
                        )
                    ),
                    MSXJCBackToTopWidget(controller: _controller,),
                  ],
                )
            ),
          ],
        ),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_dataArray.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    if (index == 0) {
      return MSXJCFuturesInforsCellTitle(
        leftTitle: context.l10n().time, // "时间",
        rightTitle: _priceType.title(context), // "指数价格",
      );
    }
    final model = _dataArray[index-1];
    return MSXJCFuturesRiskFundCell(
        coinType: _coinType,
        indexRootModel: model
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXJCFuturesRiskFundCellShimmer());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn()
    );
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  void _refreshData({bool isRefresh = true}) {
    if (isRefresh) {
      _dataArray.clear();
    }
    MSXLoading.show();
    // final infoItem = _allSymbolList.lastWhere((element) => element.symbol == _symbol);
    // final symbol = infoItem.symbol ?? _symbol;
    _apiServer.getQKlineList(
      symbol: _symbolParams,
      // pageId: isRefresh ? null : _dataArray.last.id,
    ).then((value) {
      MSXLoading.dismiss();
      _finishLoad();
      setState(() {
        _isWaitingLoad = false;
      });
      if (value != null) {
        for (var element in value) {
          _dataArray.add(element!);
        }
        setState(() {
          _hasNextPage = false;
        });
      }
    });
  }

  String get _symbolParams {
    final infoItem = _allSymbolList.lastWhere((element) => element.symbol == _symbol);
    String? symbol = infoItem.symbol;
    if (_priceType == MSXJCCoinSelectedPrice.INDEX) {
      // 指数价格
      symbol = "${infoItem.baseCoin.toLowerCase()}_index";
    } else {
      if (infoItem.isPerpetual) {
        // 永续
        if (_coinType == MSXKlineMarketType.uType || _coinType == MSXKlineMarketType.forceType) {
          symbol = "${infoItem.baseCoin.toLowerCase()}_mark";
        } else {
          symbol = "${infoItem.symbol.toLowerCase()}_mark";
        }
      } else {
        // 交割
        if (infoItem.quoteCoin.toUpperCase() == "USDT") {
          // u本位交割
          symbol = "${infoItem.baseCoin.toLowerCase() }_mark_${infoItem.symbol.substring(infoItem.symbol.length - 6)}";
        } else {
          // 币本位交割
          symbol = "${infoItem.symbol.toLowerCase()}_mark_${infoItem.symbol.substring(infoItem.symbol.length - 6)}";
        }
      }
    }
    return symbol;
  }

  // 刷新所有交易对列表
  Future<bool> _refreshAllSymbolList({
    bool noCache = false
  }) async {
    // 模拟盘数据
    if (_coinType.isDemoFutures()) {
      var list = await _apiServer.allSymbolList();
      if (list.isEmpty) {
        return false;
      }
      _stateNotifier.updateAllSymbolList(list);
      return true;
    } else {
      // 实盘数据
      var list = await (
          _coinType.isUBased ?
          MSXFuturesCoreRepository().getFuturesUMarketConfigList(noCache: noCache) :
          MSXFuturesCoreRepository().getFuturesBMarketConfigList(noCache: noCache)
      ).timeout(
        const Duration(seconds: 5),
      );
      _stateNotifier.updateAllSymbolList(list ?? []);
      return false;
    }
  }

}









