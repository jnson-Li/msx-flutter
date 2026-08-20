
import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_risk_limits_model.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_risk_limits.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_infors_screen_view.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_risk_limits_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_risk_limits_title.dart';

class MSXJCFuturesRiskLimitsList extends ConsumerStatefulWidget {
  const MSXJCFuturesRiskLimitsList({
    super.key,
    required this.coinType,
    required this.symbol,
  });

  //
  final MSXKlineMarketType coinType;
  //
  final String symbol;

  @override
  ConsumerState<MSXJCFuturesRiskLimitsList> createState() => MSX_JCFuturesRiskLimitsListState();
}

class MSX_JCFuturesRiskLimitsListState extends ConsumerState<MSXJCFuturesRiskLimitsList> {

  //
  late MSXKlineMarketType _coinType = widget.coinType;
  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }
  // 合约市场配置
  List<MSXFuturesSymbolModel> get _allSymbolList {
    final allSymbolList = ref.read(futuresStateProvider(type: _coinType)).allSymbolList;
    return allSymbolList;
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
  //风险限额列表
  late List<MSXLeverageBracket?> _riskLimitList = [];
  // 持仓单位
  late String? _positionUnit = "USDT";

  @override
  void initState() {
    super.initState();
    _getSymbolInfo();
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
    double screenHeight = 40;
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
              initialMargin: true,
              coinTypeOnChanged: (coinType) {
                setState(() async {
                  _coinType = coinType;
                  if (_allSymbolList.isEmpty) {
                    await _refreshAllSymbolList();
                  }
                  final symbol = _allSymbolList.first.symbol;
                  _symbol = symbol;
                  _refreshData();
                });
              },
              symbolOnChanged: (infoItem) {
                final symbol = infoItem.symbol;
                _symbol = symbol;
                _refreshData();
              },
            ),
            Expanded(
                child: Stack(
                  children: [
                    SmartRefresher(
                        enablePullUp: false,
                        enablePullDown: true,
                        onRefresh: () {
                          _refreshData();
                        },
                        controller: _refreshController,
                        child: ListView.builder(
                            padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
                            controller: _controller,
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: _riskLimitList.length + 1,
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

  // 列表
  Widget? _itemBuilder(BuildContext context, int index) {
    if (_riskLimitList.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    if (index == 0) {
      return MSXJCFuturesRiskLimitsTitle(
        coinType: _coinType,
        positionUnit: _positionUnit,
      );
    }
    var itemBean = _riskLimitList[index-1];
    // 等级
    final grade = itemBean?.bracket.toString() ?? "--";
    // 杠杆倍数
    final leverageMultiplier = "${itemBean?.maxLeverage ?? "0"}X";
    // 名义价值
    String? notionalValue;
    if (index == 1) {
      notionalValue = "${0.toDecimalString()} - ${itemBean?.maxNominalValue?.toDecimalString()}";
    } else {
      notionalValue = "${(getItemOrNull(_riskLimitList[index - 2])).toDecimalString()} - ${itemBean?.maxNominalValue?.toDecimalString()}";
    }
    // 保证金比率
    String? marginRatio = "";
    var ratio = 0.0;
    if (itemBean?.maintMarginRate != null &&
        itemBean?.maintMarginRate!.toDouble() != null) {
      ratio = (itemBean?.maintMarginRate!.toDouble())! * 100;
    }
    marginRatio = "${ratio.toStringAsFixed(2)}%";
    //
    Widget item = MSXRiskLimitListItemWidget(
      positionUnit: _positionUnit ?? "USDT",
      grade: grade,
      leverageMultiplier: leverageMultiplier,
      notionalValue: notionalValue,
      marginRatio: marginRatio,
    );
    return SizedBox(child: item);
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXJCFuturesRiskLimitsCellShimmer());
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

  void _refreshData() {
    MSXLoading.show();
    _apiServer.getSymbolRiskLimitsList(symbol: _symbol).then((value) {
      MSXLoading.dismiss();
      _finishLoad();
      setState(() {
        _isWaitingLoad = false;
        _riskLimitList = value?.leverageBrackets ?? [];
      });
    });
  }

  void _getSymbolInfo() {
    var config = MSXFuturesMarketConfigRepository().getFuturesMarketConfig(symbol: widget.symbol, isUFutures:  _coinType == MSXKlineMarketType.uType);
    setState(() {
      if (config?.underlyingType == "U_BASED") {
        _positionUnit = config?.quoteCoin.toUpperCase();
      } else {
        _positionUnit = config?.baseCoin.toUpperCase();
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

  //---------- PUBLIC ----------
  String getItemOrNull(MSXLeverageBracket? model) {
    try {
      if (model != null && model.maxNominalValue != null) {
        return model.maxNominalValue!;
      } else {
        return "0";
      }
    } catch (e) {
      return "0";
    }
  }


}









