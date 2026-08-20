
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_risk_fund_model.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_infors_cell_title.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_infors_screen_view.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_risk_fund_cell.dart';

class MSXJCFuturesRiskFundList extends ConsumerStatefulWidget {
  const MSXJCFuturesRiskFundList({
    super.key,
    required this.coinType,
    required this.symbol,
  });

  //
  final MSXKlineMarketType coinType;
  //
  final String symbol;

  @override
  ConsumerState<MSXJCFuturesRiskFundList> createState() => MSX_JCFuturesRiskFundListState();
}

class MSX_JCFuturesRiskFundListState extends ConsumerState<MSXJCFuturesRiskFundList> {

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
  final List<MSXRiskFundModel> _dataArray = [];
  // 是否有下一页
  late bool _hasNextPage = false;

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
        rightTitle: context.l10n().flutter_risk_protection_fund_balance, //"风险保障基金余额",
      );
    }
    final model = _dataArray[index-1];
    return MSXJCFuturesRiskFundCell(
        coinType: _coinType,
        riskFundModel: model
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
    final infoItem = _allSymbolList.lastWhere((element) => element.symbol == _symbol);
    final symbol = infoItem.symbol;
    _apiServer.getContractRiskBalanceList(
        symbol: symbol,
        pageId: isRefresh ? null : _dataArray.last.id
    ).then((value) {
      MSXLoading.dismiss();
      _finishLoad();
      setState(() {
        _isWaitingLoad = false;
      });
      if (value != null) {
        var valueItems = value.items ?? [];
        for (var element in valueItems) {
          _dataArray.add(element!);
        }
        setState(() {
          _hasNextPage = value.hasNext ?? false;
        });
      }
    });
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









