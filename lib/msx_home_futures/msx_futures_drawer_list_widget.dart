import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_ex/msx_ticker_model_ex.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota/msx_widgets/msx_spot_quota_list_header.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_drawer_list_cell.dart';

class MSXJCFuturesDrawerListWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesDrawerListWidget({
    super.key,
    required this.index,
    required this.symbolList,
    required this.coinType,
    this.clickSymbolCallback,
  });

  //
  final int index;
  // 符号列表
  final List<MSXFuturesSymbolModel> symbolList;
  //
  final ValueChanged<MSXFuturesSymbolModel>? clickSymbolCallback;
  //
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<MSXJCFuturesDrawerListWidget> createState() =>
      MSX_JCFuturesDrawerListWidgetState();
}

class MSX_JCFuturesDrawerListWidgetState
    extends ConsumerState<MSXJCFuturesDrawerListWidget>
    implements MSXTickersListener {
  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  //
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }

  ///获取合约的订阅信息
  late MSXTickersRepo _tickersRepository;

  ///页面列表数据
  List<MSXFuturesSymbolModel> _listData = [];

  ///排序方式
  late MSXQuotaSortTypeEnum _sortType = MSXQuotaSortTypeEnum.none;

  @override
  void initState() {
    super.initState();
    _initData();
    _initUI();
  }

  /// 初始化控件
  void _initUI() {
    _tickersRepository =
        MSXFuturesTickersRepo(delegate: this, type: _coinType);
  }

  /// 数据初始化
  void _initData() {
    _listData = widget.symbolList;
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

  @override
  Widget build(BuildContext context) {
    final safeAreaPadding = MediaQuery.of(context).padding;
    return Padding(
      padding: EdgeInsets.only(bottom: safeAreaPadding.bottom),
      child: ChildPageLifecycleWrapper(
        index: widget.index,
        wantKeepAlive: true,
        onLifecycleEvent: _onLifecycleEvent,
        child: Column(
          children: [
            Offstage(
              offstage: widget.symbolList.isEmpty,
              child: MSXSpotQuotaListHeader(
                isPopup: true,
                sortTypeCallback: (value) {
                  _sortType = value;
                  sortSymbolList(List.from(widget.symbolList), _sortType)
                      .then((value) {
                    setState(() {
                      _listData = value;
                    });
                  });
                },
              ),
            ),
            Expanded(
              child: _listData.isEmpty
                  ? const MSXEmptyDataWidget(top: 0, isCenter: true)
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 0),
                      shrinkWrap: true,
                      itemCount: _listData.length,
                      itemBuilder: _itemBuilder,
                    ),
            )
          ],
        ),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final infoItem = _listData[index];
    return MSXJCFuturesDrawerListCell(
      coinType: _coinType,
      infoItem: infoItem,
      onTap: () {
        /// 选择了交易对
        widget.clickSymbolCallback?.call(infoItem);
      },
    );
  }

  /// 排序
  Future<List<MSXFuturesSymbolModel>> sortSymbolList(
      List<MSXFuturesSymbolModel> originList, MSXQuotaSortTypeEnum type) async {
    final tickersMap = kGlobalRef
        .read(futuresStateProvider(type: _coinType))
        .allCoinTickersMap;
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
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {
    if (type == _coinType) {
      for (MSXTickerModel ticker in data) {
        for (MSXFuturesSymbolModel infoItem in widget.symbolList) {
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
