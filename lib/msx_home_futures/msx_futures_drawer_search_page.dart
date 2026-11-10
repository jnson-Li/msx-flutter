
import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_ex/msx_ticker_model_ex.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';


import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_keywords_search_controller.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_drawer_list_cell.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_search_history_view.dart';

enum MSXJCSearchPageContentType {
  // 空视图
  empty,
  // 历史数据
  history,
  // 列表
  list,
}

class MSXJCFuturesDrawerSearchPage extends ConsumerStatefulWidget {
  const MSXJCFuturesDrawerSearchPage({
    super.key,
    required this.coinType,
    required this.perpetualSymbolList,
    required this.deliverySymbolList,
    required this.keywordsSearchController,
    required this.clickSymbolCallback,
    this.fromPageName,
  });

  // 永续的数据源
  final List<MSXFuturesSymbolModel> perpetualSymbolList;
  // 交割的数据源
  final List<MSXFuturesSymbolModel> deliverySymbolList;
  //
  final ValueChanged<MSXFuturesSymbolModel>? clickSymbolCallback;
  // 关键字搜索
  final MSXKeywordsSearchController? keywordsSearchController;
  //
  final MSXKlineMarketType coinType;

  final String? fromPageName;

  @override
  ConsumerState<MSXJCFuturesDrawerSearchPage> createState() => MSX_JCFuturesDrawerSearchPageState();
}

class MSX_JCFuturesDrawerSearchPageState extends ConsumerState<MSXJCFuturesDrawerSearchPage> implements MSXTickersListener {
  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }
  //
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }
  //
  String get _searchHistoryKey {
    return _coinType.isUBased ? kFuturesDrawerSearchHistoryDataUBased : kFuturesDrawerSearchHistoryDataCBased;
  }
  // 获取合约的订阅信息
  late MSXTickersRepo _tickersRepository;
  // 过滤的数据
  final List<MSXFuturesSymbolModel> _filterData = [];
  // 用户输入的关键字
  late String? _inputKey = "";
  // 搜索的历史数据
  late List<MSXFuturesSymbolModel> _historyDatas = [];
  //
  late MSXJCSearchPageContentType _pageContentType = MSXJCSearchPageContentType.empty;
  // 缓存
  // final _localDataStore = LocalDataStore();
  //
  final _marketConfigRepository = MSXFuturesMarketConfigRepository();

  @override
  void initState() {
    super.initState();
    _initData();
    _initUI();
    _updatePageContentType();
  }

  void _initData() {
    final value = MSXMMKVUtil.getStringList(_searchHistoryKey);
    final List<MSXFuturesSymbolModel> datas = [];
    if (value is List<String>) {
      for (var element in value) {
        List<Object?> decodedList = jsonDecode(element);
        final infoItem = MSXFuturesSymbolModel.decode(decodedList);
        var isDisplay = _marketConfigRepository.getFuturesMarketConfig(
            symbol: infoItem.symbol,
            isUFutures: _coinType.isUBased
        )?.isDisplay ?? true;
        if (isDisplay) {
          datas.add(infoItem);
        }
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          if (datas.length > 9) {
            _historyDatas = datas.sublist(0, 9);
          } else {
            _historyDatas = datas;
          }
        });
      }
    });

    _updatePageContentType();
  }

  /// 初始化控件
  void _initUI() {
    _tickersRepository = MSXFuturesTickersRepo(delegate: this, type: _coinType);
    widget.keywordsSearchController?.addListener(() {
      _inputKey = widget.keywordsSearchController?.keywords;
      _filterData.clear();
      if (_inputKey.isNotNullOrEmpty) {
        MSXEventsTrackUtil.track(MSXSearchEvent.searchClick.name, properties: {
          'page_name': widget.fromPageName ?? '',
          'search_keyword': _inputKey,
        });
        var perpetualSymbolList = widget.perpetualSymbolList.filter((element) => element.symbol.toLowerCase().contains(_inputKey!.toLowerCase()) == true).toList();
        var deliverySymbolList = widget.deliverySymbolList.filter((element) => element.symbol.toLowerCase().contains(_inputKey!.toLowerCase()) == true).toList();
        if (perpetualSymbolList.isNotEmpty) {
          setState(() {
            _filterData.addAll(perpetualSymbolList);
          });
        }
        if (deliverySymbolList.isNotEmpty) {
          setState(() {
            _filterData.addAll(deliverySymbolList);
          });
        }
      }
      _updatePageContentType();
    });
  }

  void _updatePageContentType() {
    late MSXJCSearchPageContentType pageContentType = MSXJCSearchPageContentType.empty;
    if (_filterData.isNotEmpty) {
      pageContentType = MSXJCSearchPageContentType.list;
      MSXEventsTrackUtil.track(MSXSearchEvent.searchResult.name, properties: {
        'page_name': widget.fromPageName ?? '',
        'search_keyword': _inputKey,
      });
    } else if (_historyDatas.isNotEmpty) {
      pageContentType = MSXJCSearchPageContentType.history;
      MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
        'page_name': widget.fromPageName ?? '',
        'search_keyword': _inputKey,
      });
    } else {
      pageContentType = MSXJCSearchPageContentType.empty;
      MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
        'page_name': widget.fromPageName ?? '',
        'search_keyword': _inputKey,
      });
    }
    setState(() {
      _pageContentType = pageContentType;
    });
  }

  void _updateLocalHistoryDatas() {
    if (_historyDatas.length > 9) {
      final list = _historyDatas.sublist(0, 9);
      _historyDatas = list;
    }
    List<String> datas = [];
    for (var element in _historyDatas) {
      final encode = element.encode();
      final jsonString = jsonEncode(encode);
      datas.add(jsonString);
    }

    MSXMMKVUtil.setStringList(_searchHistoryKey, datas);
  }

  LifecycleEvent? currentEvent;
  void _onLifecycleEvent(LifecycleEvent event) {
    currentEvent = event;
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
      // _refreshData();
        _startWsFollow();
        break;
      case LifecycleEvent.inactive:
        _stopWsFollow();
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  // 删除历史数据
  void _deleteHistoryDatas() {
    _historyDatas.clear();
    MSXMMKVUtil.remove(_searchHistoryKey);
    _updatePageContentType();
  }

  @override
  Widget build(BuildContext context) {
    final safeAreaPadding = MediaQuery.of(context).padding;
    Widget expandedChild;
    if (_pageContentType == MSXJCSearchPageContentType.history) {
      expandedChild = MSXJCFuturesSearchHistoryView(
        historyDatas: _historyDatas,
        onTapDelete: () {
          // 删除
          _deleteHistoryDatas();
        },
        symbolCallback: (infoItem){
          // 选择了交易对
          widget.clickSymbolCallback?.call(infoItem);
        },
      );
    } else if (_pageContentType == MSXJCSearchPageContentType.list) {
      expandedChild = ListView.builder(
        padding: const EdgeInsets.only(top: 8),
        shrinkWrap: true,
        itemCount: _filterData.length,
        itemBuilder: _itemBuilder,
      );
    } else {
      expandedChild = const MSXEmptyDataWidget(top: 0, isCenter: true);
    }
    return Container(
      padding: EdgeInsets.only(bottom: safeAreaPadding.bottom),
      child: ChildPageLifecycleWrapper(
        index: 0,
        wantKeepAlive: true,
        onLifecycleEvent: _onLifecycleEvent,
        child: Column(
          children: [
            Expanded(
              child: expandedChild,
            ),
          ],
        ),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    ///
    final MSXFuturesSymbolModel infoItem = _filterData[index];
    return MSXJCFuturesDrawerListCell(
      coinType: _coinType,
      infoItem: infoItem,
      inputKey: _inputKey,
      onTap: (){
        int index = _historyDatas.indexWhere((element) => element.symbol == infoItem.symbol);
        if (index == -1) {
          _historyDatas.insert(0, infoItem);
        } else {
          _historyDatas[index] = infoItem;
        }
        _updateLocalHistoryDatas();
        // 选择了交易对
        widget.clickSymbolCallback?.call(infoItem);
        MSXEventsTrackUtil.track(MSXSearchEvent.transactionPairsClick.name,
            properties: {
              'page_name': widget.fromPageName ?? '',
              'is_self_choose': infoItem.isCollection,
              'tradepair_name': infoItem.symbol,
              'is_search_click': true,
              'search_keyword': _inputKey,
            });

      },
    );
  }

  /// 排序
  Future<List<MSXFuturesSymbolModel>> sortSymbolList(List<MSXFuturesSymbolModel> originList, MSXQuotaSortTypeEnum type) async {
    final tickersMap = kGlobalRef.read(futuresStateProvider(type: _coinType)).allCoinTickersMap;
    // 最新价排序与每行价格使用同一行情快照，避免当前币对显示与排序不一致。
    final priceState = kGlobalRef.read(futuresStateProvider(type: _coinType));
    switch (type) {
      case MSXQuotaSortTypeEnum.none:
      // 无任何排序，就按照权重来
        break;
      case MSXQuotaSortTypeEnum.nameUp:
      // 名称正序排序
        originList.sort((a, b) {
            return a.symbol.compareTo(b.symbol);
        });
        break;
      case MSXQuotaSortTypeEnum.nameDown:
      // 名称倒序排序
        originList.sort((a, b) {
            return b.symbol.compareTo(a.symbol);
        });
        break;
      case MSXQuotaSortTypeEnum.volUp:
      // 成交额从低到高
        originList.sort((a, b) {
          late MSXFuturesTickertModel? aTicker = tickersMap[a.symbol];
          late MSXFuturesTickertModel? bTicker = tickersMap[b.symbol];
          return aTicker!.v.toDouble().compareTo(bTicker!.v.toDouble());
        });
        break;
      case MSXQuotaSortTypeEnum.volDown:
      // 成交额从高到低
        originList.sort((a, b) {
          late MSXFuturesTickertModel? aTicker = tickersMap[a.symbol];
          late MSXFuturesTickertModel? bTicker = tickersMap[b.symbol];
          return bTicker!.v.toDouble().compareTo(aTicker!.v.toDouble());
        });
        break;
      case MSXQuotaSortTypeEnum.lastUp:
      // 最新价从低到高
        originList.sort((a, b) {
          return priceState.latestTradeOrTickerPriceFor(a.symbol).decimal.compareTo(
              priceState.latestTradeOrTickerPriceFor(b.symbol).decimal);
        });
        break;
      case MSXQuotaSortTypeEnum.lastDown:
      // 最新价从高到低
        originList.sort((a, b) {
          return priceState.latestTradeOrTickerPriceFor(b.symbol).decimal.compareTo(
              priceState.latestTradeOrTickerPriceFor(a.symbol).decimal);
        });
        break;
      case MSXQuotaSortTypeEnum.crUp:
      // 涨跌幅从低到高
        originList.sort((a, b) {
          late MSXFuturesTickertModel? aTicker = tickersMap[a.symbol];
          late MSXFuturesTickertModel? bTicker = tickersMap[b.symbol];
          return aTicker!.r.toDouble().compareTo(bTicker!.r.toDouble());
        });
        break;
      case MSXQuotaSortTypeEnum.crDown:
      // 涨跌幅从高到低
        originList.sort((a, b) {
          late MSXFuturesTickertModel? aTicker = tickersMap[a.symbol];
          late MSXFuturesTickertModel? bTicker = tickersMap[b.symbol];
          return bTicker!.r.toDouble().compareTo(aTicker!.r.toDouble());
        });
        break;
    }
    return originList;
  }

  /// ---------- WS ----------

  /// 开始监听
  void _startWsFollow() {
    _tickersRepository.startTickerFollow();
  }

  // 停止监听
  void _stopWsFollow() {
    _tickersRepository.stopTickerFollow();
  }

  @override
  void didReceiveFuturesTickersData(List<MSXTickerModel> data, MSXKlineMarketType type) {
    if (type == _coinType && _filterData.isNotEmpty) {
      for (MSXTickerModel ticker in data) {
        for (MSXFuturesSymbolModel infoItem in _filterData) {
          if (MSXFuturesTickerStore.matchesSymbol(infoItem.symbol, ticker.symbol)) {
            _stateNotifier.updateAllCoinTicker(
              ticker.toFuturesTickertModel()..s = infoItem.symbol,
            );
          }
        }
      }
      setState(() {});
    }
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
  }

}
