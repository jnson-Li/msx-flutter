
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_widgets/msx_back_to_top_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_funding_rates_model.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_funding_rate_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_infors_cell_title.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_infors_screen_view.dart';

class MSXJCFuturesFundingRateList extends ConsumerStatefulWidget {
  const MSXJCFuturesFundingRateList({
    super.key,
    required this.symbol,
    required this.coinType
  });

  //
  final MSXKlineMarketType coinType;
  //
  final String symbol;

  @override
  ConsumerState<MSXJCFuturesFundingRateList> createState() => MSX_JCFuturesFundingRateListState();
}

class MSX_JCFuturesFundingRateListState extends ConsumerState<MSXJCFuturesFundingRateList> {
  //
  late MSXKlineMarketType _coinType = widget.coinType;
  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }
  //
  late String _symbol = widget.symbol;
  //
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }
  // 合约市场配置
  List<MSXFuturesSymbolModel> get _allSymbolList {
    final allSymbolList = ref.read(futuresStateProvider(type: _coinType)).allSymbolList;
    return allSymbolList;
  }
  //
  final _refreshController = RefreshController(initialRefresh: false);
  //
  final _controller = ScrollController(keepScrollOffset: false);
  // 等待加载数据
  late bool _isWaitingLoad = true;
  // 数据源数组
  final List<MSXFundingRatesModel> _dataArray = [];
  // 是否有下一页
  late bool _hasNextPage = false;

  @override
  void initState() {
    super.initState();
    _refreshData();
    _refreshAllSymbolList();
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
                            padding: EdgeInsets.zero,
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
    return LayoutBuilder(builder: (context, constraints) {
      final showTable =
          constraints.maxWidth >= MSXFuturesFundingRateTableRow.minWidth;
      return _buildListItem(context, index, showTable: showTable);
    });
  }

  Widget _buildListItem(BuildContext context, int index,
      {required bool showTable}) {
    if (index == 0) {
      final strings = context.l10n();
      if (showTable) {
        return MSXFuturesFundingRateTableRow(
          isHeader: true,
          values: [
            strings.k_line_chart_date,
            strings.home_futures,
            strings.flutter_charging_interval,
            strings.flutter_funding_rates,
          ],
        );
      }
      // "时间\n/合约"
      final leftTitle = "${context.l10n().k_line_chart_date}\n/${context.l10n().home_futures}";
      // "收取间隔\n/资金费率",
      final rightTitle = "${context.l10n().flutter_charging_interval}\n/${context.l10n().flutter_funding_rates}";
      return MSXJCFuturesInforsCellTitle(
        leftTitle: leftTitle,
        rightTitle: rightTitle,
      );
    }
    final model = _dataArray[index-1];
    return MSXJCFuturesFundingRateCell(
      model: model,
      infoItem: _allSymbolList.lastWhereOrNull(
        (element) => element.symbol == model.symbol,
      ),
      showTable: showTable,
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXJCFuturesFundingRateCellShimmer());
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

  void _refreshData({
    bool isRefresh = true,
  }) {
    if (isRefresh) {
      _dataArray.clear();
    }
    MSXLoading.show();
    _apiServer.getFundingRateRecordList(
      symbol: _symbol,
      pageId: isRefresh ? null : _dataArray.last.id,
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
      var list = await MSXFuturesCoreRepository().getMarketConfigList(_coinType, noCache: noCache);
      if (list.isEmpty) {
        return false;
      }
      if (!mounted) return false;
      _stateNotifier.updateAllSymbolList(list);
      return true;
    } else {
      // 实盘数据
      var list = await (
          MSXFuturesCoreRepository().getMarketConfigList(_coinType, noCache: noCache)
      ).timeout(
        const Duration(seconds: 5),
      );
      if (!mounted) return false;
      _stateNotifier.updateAllSymbolList(list);
      return false;
    }
  }

}









