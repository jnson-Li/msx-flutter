import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_order_widget_model.dart';
import 'package:msx/msx_spot_trade/msx_repository/msx_copy_spot_repository.dart';
import 'package:msx/msx_spot_trade/msx_repository/msx_copy_trade_ticker_repository.dart';
import 'package:msx/msx_spot_trade/msx_repository/msx_copy_trade_user_repository.dart';

abstract class MSXCopyTradeCurrentOrderListener {
  /// 接收当前跟/带单数据
  void didReceiveCurrentOrder(List<MSXCopyTradePositionWidgetModel> list);

  /// 更新总未实现盈亏
  void updateUnrealisedProfitTotal(double value);
}

class MSXCopyTradeCurrentOrderRepository implements MSXTickerListener, MSXCopyTradeOrderListener {
  /// 跟单类型
  final MSXCopyTradeType type;

  /// 跟单身份
  MSXCopyTradeStatus status;

  /// 是否为主页面
  final bool isMainPage;

  /// 交易员Id
  final int? accountId;

  /// 是否显示持仓数量
  bool displayPosition = false;

  final MSXCopyTradeCurrentOrderListener? delegate;

  MSXCopyTradeCurrentOrderRepository({
    required this.type,
    required this.status,
    this.isMainPage = false,
    this.accountId,
    this.displayPosition = false,
    this.delegate,
  }) {
    switch (type) {
      case MSXCopyTradeType.spot:
        _tickerRepository = MSXCopyTradeSpotTickerRepository(delegate: this);
        _userRepository = MSXCopyTradeSpotUserRepository(delegate: this);
        break;
      case MSXCopyTradeType.futures:
        _tickerRepository = MSXCopyTradeFuturesTickerRepository(delegate: this);
        _userRepository = MSXCopyTradeFuturesUserRepository(delegate: this);
        _getFuturesConfig();
        final kJCCoinSelectedPriceValue = MSXMMKVUtil.getInt(kJCCoinSelectedPrice);
        _priceType =
            MSXJCCoinSelectedPrice.fromInt(kJCCoinSelectedPriceValue) ?? MSXJCCoinSelectedPrice.NEW;
        final KlineMarketTypeValue = MSXMMKVUtil.getInt(MSXKlineMarketType.uType.appLocalKey);
        if (KlineMarketTypeValue == MSXUnitType.cont.value) {
          _unitType = MSXUnitType.cont;
        } else {
          _unitType = MSXUnitType.amount;
        }
        break;
    }
  }

  late final MSXCopySpotRepository _repository = MSXCopySpotRepository();

  /// 行情变化
  late MSXCopyTradeTickerRepository _tickerRepository;

  /// 委托/仓位变化
  late MSXCopyTradeUserRepository _userRepository;

  /// 合约U本位配置信息
  final Map<String, MSXFuturesSymbolModel> _futuresConfigs = <String, MSXFuturesSymbolModel>{};

  /// 跟/带单类型
  MSXCopyTradePositionType _orderType = MSXCopyTradePositionType.collect;

  /// 跟/带单数据
  List<MSXCopyTradePositionWidgetModel> _list = [];

  /// 仓位
  List<MSXFuturesPositionModel> _positionList = [];

  /// 价格类型（计算未实现盈亏的方式）
  MSXJCCoinSelectedPrice _priceType = MSXJCCoinSelectedPrice.NEW;

  /// 数量单位类型
  MSXUnitType _unitType = MSXUnitType.amount;

  /// 委托数量
  int get orderNumber => _list.length;

  /// 开始数据监听
  void startCurrentOrderObserve({required MSXCopyTradePositionType orderType}) {
    _orderType = orderType;
    if ((MSXUserInfoManager().userId?.toIntOrNull() ?? 0) == accountId) {
      _userRepository.startObserve();
    }
    _getData();
  }

  /// 结束监听
  void stopCurrentOrderObserve() {
    _userRepository.stopObserve();
    _stopTickerObserve();
  }

  /// 刷新
  void refresh({required MSXCopyTradePositionType orderType}) {
    _orderType = orderType;
    _getData();
  }

  /// 更新身份
  void updateStatus({required MSXCopyTradeStatus status}) {
    if (status != this.status) {
      this.status = status;
    }
  }

  /// 是否显示持仓数量
  void updateDisplayPosition(bool displayPosition) {
    this.displayPosition = displayPosition;
    if (_list.isNotEmpty) {
      bool isSelf = (MSXUserInfoManager().userId?.toIntOrNull() ?? 0) == accountId;
      if (isSelf && type == MSXCopyTradeType.futures) {
        _updateEntryPrice();
      } else {
        _updatePrice();
      }
    }
  }

  void _startTickerObserve() {
    _stopTickerObserve();
    final symbols = _list.mapNotNull((e) => e.symbol).toList();
    _tickerRepository.startListen(symbols: symbols);
  }

  void _stopTickerObserve() {
    _tickerRepository.stopListen();
  }

  /// 获取跟/带单数据
  void _getData() {
    final orderType = _orderType;
    bool isSelf = (MSXUserInfoManager().userId?.toIntOrNull() ?? 0) == accountId;
    Future<List<MSXCopyTradeOrderModel>?> request;
    switch (status) {
      case MSXCopyTradeStatus.leader:
        if (isSelf) {
          if (isMainPage) {
            request = _repository.getLeaderOrderList(type: orderType.value);
          } else {
            request = _repository.getCurLeaderOrder(type: orderType.value);
          }
        } else {
          request = _repository.getPublicLeaderOrderPage(
              leaderAccountId: accountId, type: orderType.value);
        }
        break;
      case MSXCopyTradeStatus.follower:
      case MSXCopyTradeStatus.none:
        isSelf = true;
        if (isMainPage) {
          request = _repository.getFollowerOrderList(type: orderType.value);
        } else {
          request = _repository.getCurFollowerOrder(type: orderType.value);
        }
        break;
    }
    if (isSelf && type == MSXCopyTradeType.futures) {
      _getPositionList();
    }
    request.then((value) {
      _list = value?.mapNotNull((element) {
            return MSXCopyTradePositionWidgetModel.fromOrderModel(element,
                orderType: orderType,
                config: type == MSXCopyTradeType.futures ? _futuresConfigs[element.symbol] : null,
                isSelf: isSelf);
          }).toList() ??
          [];
      _startTickerObserve();
      if (isSelf && type == MSXCopyTradeType.futures) {
        _updateEntryPrice();
      } else {
        _updatePrice();
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 行情/标记价格更新
  void _updatePrice() {
    double unrealisedProfitTotal = 0;
    for (var item in _list) {
      final symbol = item.symbol;
      double? newPrice;
      if (symbol != null) {
        switch (_priceType) {
          case MSXJCCoinSelectedPrice.NEW:
            newPrice = _tickerRepository.getTickerPrice(symbol)?.toDoubleOrNull();
            break;
          case MSXJCCoinSelectedPrice.MARK:
          case MSXJCCoinSelectedPrice.INDEX:
            newPrice = _tickerRepository.getMarkPrice(symbol)?.toDoubleOrNull();
            break;
        }
      }
      Pair<double, double> result;
      switch (type) {
        case MSXCopyTradeType.spot:
          if (newPrice != null) {
            result = MSXCopyTradeUtils.spotCalculateUnrealised(
                item.buySize?.toDouble() ?? 0, newPrice, item.openPrice?.toDouble() ?? 0);

            item.profit = result.first;
            item.profitRate = result.second;
          } else {
            result = const Pair(0, 0);
          }
          final price = _tickerRepository.getTickerPrice(symbol ?? '')?.toDoubleOrNull();
          item.price = price;
          break;
        case MSXCopyTradeType.futures:
          item.unitType = _unitType;
          final openPrice = item.entryPrice ?? item.openPrice;
          if (newPrice != null && openPrice != null && openPrice != 0) {
            result = MSXCopyTradeUtils.futuresCalculateUnrealised(
                item.positionSide ?? MSXLongShortDirection.LONG,
                item.positionSize?.toDouble() ?? 0,
                item.config?.contractSize ?? 0,
                newPrice,
                openPrice.toDouble(),
                item.openMargin?.toDouble() ?? 0);
            item.unrealisedProfit = result.first;
            item.profitRate = result.second;
          } else {
            result = const Pair(0, 0);
          }
          final markPrice = _tickerRepository.getMarkPrice(symbol ?? '')?.toDoubleOrNull();

          item.markPrice = markPrice;
          break;
      }
      unrealisedProfitTotal += result.first;
    }
    delegate?.didReceiveCurrentOrder(_list);
    delegate?.updateUnrealisedProfitTotal(unrealisedProfitTotal);
  }

  /// 获取合约全部持仓
  void _getPositionList() {
    MSXFuturesRepository(type: MSXKlineMarketType.uType).allPositionList().then((value) {
      _updatePositionList(
          value.filterNot((element) => element.positionSize.toIntOrNull() == 0).toList());
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 更新持仓
  void _updatePositionList(List<MSXFuturesPositionModel> list) {
    _positionList = list;
    _updateEntryPrice();
  }

  /// 更新持仓均价
  void _updateEntryPrice() {
    for (var item in _list) {
      for (var position in _positionList) {
        if (item.symbol?.toLowerCase() == position.symbol.toLowerCase() &&
            item.positionSide?.value == position.positionSide &&
            item.positionType?.value == position.positionType) {
          item.entryPrice = position.entryPrice.toDoubleOrNull();
        }
      }
    }
    _updatePrice();
  }

  /// 加载合约市场配置
  void _getFuturesConfig() {
    MSXFuturesCoreRepository().getFuturesUMarketConfigList().then((value) {
      if (value != null) {
        for (var info in value) {
          final symbol = info.symbol;
          _futuresConfigs[symbol] = info;
        }
        for (var item in _list) {
          item.config = _futuresConfigs[item.symbol];
        }
      }
    });
  }

  // MARK: - MSXTickerListener

  @override
  void didReceiveTickerData(MSXTickerModel data) {
    // 最新价
    EasyThrottle.throttle('update-ticker-price', const Duration(milliseconds: 100), () {
      _updatePrice();
    });
  }

  @override
  void didReceiveMarkIndexPriceData(MSXFuturesMarkIndexPrice data) {
    switch (data.type) {
      case MSXFuturesMarkIndexPriceType.markPrice:
        // 标记价格
        EasyThrottle.throttle('update-mark-price', const Duration(milliseconds: 100), () {
          _updatePrice();
        });
        break;
      case MSXFuturesMarkIndexPriceType.indexPrice:
        break;
      default:
        break;
    }
  }

  // MARK: - MSXCopyTradeOrderListener

  @override
  void didReceiveOrderOrPositionChange() {
    // 委托/持仓更新
    _getData();
  }
}

class MSXCopyTradeUtils {
  /// 现货未实现盈亏
  /// [buySize] 数量、
  /// [price] 当前价格、
  /// [openPrice] 开仓价格、
  /// Returns （未实现盈亏，收益率）
  static Pair<double, double> spotCalculateUnrealised(
      double buySize, double price, double openPrice) {
    final realised = buySize.decimal * (price.decimal - openPrice.decimal);
    final rate = realised / (buySize.decimal * openPrice.decimal);
    return Pair(realised.toDouble(), rate.toDouble());
  }

  /// 合约未实现盈亏
  /// [positionSide] 持仓方向、
  /// [positionSize] 持仓数量（张）、
  /// [contractSize] 合约乘数（面值）、
  /// [price] 当前价格、
  /// [openPrice] 开仓价格、
  /// [margin] 保证金、
  /// Returns （未实现盈亏，收益率）
  static Pair<double, double> futuresCalculateUnrealised(MSXLongShortDirection positionSide,
      double positionSize, double contractSize, double price, double openPrice, double margin) {
    Decimal realised = 0.decimal;
    switch (positionSide) {
      case MSXLongShortDirection.LONG:
        realised =
            positionSize.decimal * contractSize.decimal * (price.decimal - openPrice.decimal);
        break;
      case MSXLongShortDirection.SHORT:
        realised =
            positionSize.decimal * contractSize.decimal * (openPrice.decimal - price.decimal);
        break;
    }
    // 收益率
    final rate = realised / margin.decimal;
    return Pair(realised.toDouble(), rate.toDouble());
  }
}
