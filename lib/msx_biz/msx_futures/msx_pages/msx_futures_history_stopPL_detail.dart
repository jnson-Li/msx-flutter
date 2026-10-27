import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_extension/msx_futures_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_futures_tradeinfo.dart';

class MSXJCFuturesHistoryStopPLDetail extends ConsumerStatefulWidget {
  const MSXJCFuturesHistoryStopPLDetail({
    super.key,
    required this.coinType,
    required this.welfareAccount,
    required this.orderModel,
    required this.entrustTabType,
  });

  final MSXKlineMarketType coinType;
  //
  final bool welfareAccount;
  //
  final MSXFuturesOrderModel orderModel;
  //
  final MSXFuturesEntrustTabType entrustTabType;

  @override
  ConsumerState<MSXJCFuturesHistoryStopPLDetail> createState() =>
      MSX_JCFuturesHistoryStopPLDetailState();
}

class MSX_JCFuturesHistoryStopPLDetailState
    extends ConsumerState<MSXJCFuturesHistoryStopPLDetail> {
  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }

  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  //
  MSXFuturesOrderModel get _orderModel {
    return widget.orderModel;
  }

  //
  MSXFuturesSymbolModel get _symbolModel {
    return MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: widget.orderModel.symbol);
  }

  int get _maxF {
    return MSXFuturesDataCenter.getCountPrecision(
        coinType: _coinType, symbolM: _symbolModel);
  }

  int get _pricePrecision {
    return _symbolModel.pricePrecision;
  }

  // int get _feeLenth {
  //   return _coinType.isUBased ? _symbolModel.quoteCoinDisplayPrecision : _symbolModel.baseCoinDisplayPrecision;
  // }
  // String get _priceUnit {
  //   return _symbolModel.priceUnit;
  // }
  //
  Decimal get _zhangOrigQty {
    return _orderModel.origQty.decimal;
  }

  //
  String get _amountsOrigQty {
    return MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: _coinType, symbolM: _symbolModel, zhang: _zhangOrigQty, leverage: _orderModel.leverage, price: _orderModel.quantityDisplayPrice);
  }

  //
  String get _unitText {
    return _coinType.amountsUnit(ref: ref, symbolModel: _symbolModel);
  }

  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');
  //
  final _refreshController = RefreshController(initialRefresh: false);
  //
  final _searchController = TextEditingController();
  //
  final _controller = ScrollController(keepScrollOffset: false);
  //
  late int _currentPage = 1;
  //
  late bool _hasNextPage = true;
  // 数据源数组
  final List<MSXJCFuturesTradeInfo> _tradeInfos = [];
  //
  int get _itemCount {
    if (_tradeInfos.isEmpty) {
      return 5;
    }
    return _tradeInfos.length + 4;
  }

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
    _searchController.dispose();
    _controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: MSXJCAppBar(
        title: context.l10n().spot_order_details, // "订单详情",
      ),
      body: SmartRefresher(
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
            itemCount: _itemCount,
            itemBuilder: _itemBuilder),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0) {
      return Column(
        children: [
          _headerWidget(),
          spaceLineView(context: context, height: 0.5),
        ],
      );
    } else if (index == 1) {
      return Column(
        children: [
          _firstSection(),
          spaceLineView(context: context, height: 0.5),
        ],
      );
    } else if (index == 2) {
      return Column(
        children: [
          _secondSection(),
          spaceLineView(context: context, height: 0.5),
          cellSpace(height: kJCScreenUtil.screenWidth / 2),
        ],
      );
    } else {
      return const SizedBox();
    }
  }

  Widget _headerWidget() {
    // BTCUSDT 永续
    final title = _symbolModel.singleShowName(context);
    late MSXJCOrderState state = MSXJCOrderState.fromValue(_orderModel.state);
    if (widget.entrustTabType == MSXFuturesEntrustTabType.liqEntrust) {
      state = MSXJCOrderState.FILLED;
    }
    return Container(
      width: kJCScreenUtil.screenWidth,
      padding: const EdgeInsets.only(top: 28, bottom: 28),
      color: context.cvColors().bgFirst,
      child: Column(
        children: [
          Text(
            title,
            style: context.font28().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w500,
                  height: 1,
                ),
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Visibility(
                visible: state.iconPath().isNotNullOrEmpty,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: SvgPicture.asset(
                    state.iconPath(),
                  ),
                ),
              ),
              Text(
                state.title(context),
                textAlign: TextAlign.center,
                style: context.font14().copyWith(
                      color: state.titleColor(context),
                      fontWeight: FontWeight.w500,
                      height: 1,
                    ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _firstSection() {
    final orderState = MSXJCOrderState.fromValue(_orderModel.state);
    // final delegateType = _orderModel.getTypeSideText(context);
    // 委托量
    var amountsText = _amountsOrigQty.quantityFormat(digits: _maxF);
    if (_orderModel.closeType == "ALL") {
      amountsText = context.l10n().futures_all_position;
    } else {
      amountsText = "$amountsText $_unitText";
    }
    String priceTypeText = "";
    if (_orderModel.triggerPriceType == "LATEST_PRICE") {
      priceTypeText = context.l10n().jc_latest;
    } else if (_orderModel.triggerPriceType == "MARK_PRICE") {
      priceTypeText = context.l10n().jc_mark;
    } else if (_orderModel.triggerPriceType == "INDEX_PRICE") {
      priceTypeText = context.l10n().jc_index;
    }
    List<Widget> childrens = [
      cellWithBorder(
        context: context,
        title: context.l10n().finance_order_status, // 订单状态
        values: [orderState.title(context)],
      ),
      cellSpace(),
      cellWithBorder(
        context: context,
        title: context.l10n().futures_delegate_type, // 委托类型
        values: [context.l10n().futures_tp_sl],
      ),
      cellSpace(),
      cellWithBorder(
        context: context,
        title: context.l10n().futures_trust_amount, // 委托量
        values: [amountsText],
      ),
    ];
    if (_orderModel.triggerProfitPrice.decimal > 0.decimal) {
      // 止盈触发价
      final triggerProfit = _orderModel.triggerProfitPrice.decimal
          .formatString(digits: _symbolModel.pricePrecision);
      // 止盈委托价
      final profitDelegate = _orderModel.profitDelegateOrderType == "MARKET"
          ? context.l10n().market_price
          : _orderModel.profitDelegatePrice;
      final tpSign = _orderModel.positionSide == "LONG" ? "≥" : "≤";
      childrens.addAll([
        cellSpace(),
        cellWithBorder(
          context: context,
          title: context.l10n().futures_profit_trigger_price, // 止盈触发价
          values: ["$priceTypeText$tpSign$triggerProfit"],
        ),
        cellSpace(),
        cellWithBorder(
          context: context,
          title: context.l10n().futures_stop_profit_entrust_price, // 止盈委托价
          values: ["$profitDelegate"],
        ),
      ]);
    }
    if (_orderModel.triggerStopPrice.decimal > 0.decimal) {
      // 止损触发价
      final triggerLoss = _orderModel.triggerStopPrice.decimal
          .formatString(digits: _symbolModel.pricePrecision);
      // 止损委托价
      final lossDelegate = _orderModel.stopDelegateOrderType == "MARKET"
          ? context.l10n().market_price
          : _orderModel.stopDelegatePrice;
      final slSign = _orderModel.positionSide == "LONG" ? "≤" : "≥";
      childrens.addAll([
        cellSpace(),
        cellWithBorder(
          context: context,
          title: context.l10n().futures_stop_trigger_price, // 止损触发价
          values: ["$priceTypeText$slSign$triggerLoss"],
        ),
        cellSpace(),
        cellWithBorder(
          context: context,
          title: context.l10n().futures_sl_order, // 止损委托价
          values: ["$lossDelegate"],
        ),
      ]);
    }
    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.only(top: 16, bottom: 16, left: 16, right: 16),
      child: Column(
        children: childrens,
      ),
    );
  }

  Widget _secondSection() {
    final createdTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_orderModel.createdTime));
    String realEntrustPrice = "--";
    String quoteCoin = _symbolModel.quoteCoin.toUpperCase();
    final orderState = MSXJCOrderState.fromValue(_orderModel.state);
    if (orderState == MSXJCOrderState.TRIGGERED &&
        _orderModel.delegatePrice.isEmpty) {
      realEntrustPrice = context.l10n().market_price;
    } else if (orderState == MSXJCOrderState.USER_REVOCATION ||
        orderState == MSXJCOrderState.PLATFORM_REVOCATION ||
        orderState == MSXJCOrderState.DELEGATION_FAILED) {
      realEntrustPrice = "-- $quoteCoin";
    } else {
      realEntrustPrice = _orderModel.delegatePrice.decimal
          .formatString(digits: _pricePrecision);
      realEntrustPrice = "$realEntrustPrice $quoteCoin";
    }
    // 实际委托数量
    final unitType = ref.read(futuresStateProvider(type: _coinType)).unitType;
    String delegateQtyText = "--";
    if (_orderModel.delegateQty.isNullOrEmpty) {
      // 数量为空
      delegateQtyText = "--";
    } else if (unitType == MSXUnitType.cont) {
      // 单位是张，直接取数量
      delegateQtyText = _orderModel.delegateQty;
    } else {
      // 单位不是张，delegatePrice是空的情况下返回--，其他情况计算
      // 单位是币的情况下，price不影响
      if ((unitType == MSXUnitType.costValue ||
              unitType == MSXUnitType.nominalValue) &&
          _orderModel.delegatePrice.isNullOrEmpty) {
        delegateQtyText = "--";
      } else {
        delegateQtyText = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
            coinType: _coinType,
            symbolM: _symbolModel,
            zhang: _orderModel.delegateQty.decimal,
            price: _orderModel.delegatePrice, leverage: _orderModel.leverage);
      }
    }
    delegateQtyText = "$delegateQtyText $_unitText";
    List<Widget> childrens = [];
    childrens.addAll([
      cellTitleValue(
          context: context,
          title: context.l10n().futures_entrust_time, // 委托时间
          value: createdTime),
      cellSpace(height: 20),
      cellTitleValue(
        context: context,
        title: context.l10n().futures_reality_direction_trigger, // 实际触发方向
        value: _orderModel.triggerPriceSideTitle(context),
      ),
      cellSpace(height: 20),
      cellTitleValue(
          context: context,
          title: context.l10n().futures_reality_entrust_price, // 实际委托价格
          value: realEntrustPrice),
      cellSpace(height: 20),
      cellTitleValue(
          context: context,
          title: context.l10n().futures_reality_entrust_number, // 实际委托数量
          value: delegateQtyText),
    ]);
    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.only(top: 20, bottom: 20, left: 16, right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: childrens,
      ),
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

  // 查询成交明细
  Future<void> _refreshData({bool isRefresh = true}) async {
    if (_currentPage == 1) {
      _tradeInfos.clear();
    }
    _apiServer
        .tradeListHistory(
      orderId: widget.orderModel.id,
      page: _currentPage,
      welfareAccount: widget.welfareAccount,
    )
        .then((value) {
      _finishLoad();
      setState(() {
        _tradeInfos.addAll(value);
        _hasNextPage = value.length == kRequestSize;
      });
    }).onError((error, stackTrace) {
      _finishLoad();
      setState(() {
        _currentPage = _currentPage-- < 1 ? 1 : _currentPage--;
      });
    });
  }
}
