import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_biz/msx_futures/msx_extension/msx_futures_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_futures_tradeinfo.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_state_button.dart';

class MSXJCFuturesHistoryTrackDetail extends ConsumerStatefulWidget {
  const MSXJCFuturesHistoryTrackDetail({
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
  ConsumerState<MSXJCFuturesHistoryTrackDetail> createState() =>
      MSX_JCFuturesHistoryTrackDetailState();
}

class MSX_JCFuturesHistoryTrackDetailState
    extends ConsumerState<MSXJCFuturesHistoryTrackDetail> {
  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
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

  // int get _pricePrecision {
  //   return _symbolModel.pricePrecision;
  // }
  // int get _feeLenth {
  //   return _coinType.isUBased ? _symbolModel.quoteCoinDisplayPrecision : _symbolModel.baseCoinDisplayPrecision;
  // }
  // String get _priceUnit {
  //   return _symbolModel.priceUnit;
  // }
  BigInt get _zhangOrigQty {
    return _orderModel.origQty.decimal.toBigInt();
  }

  String get _amountsOrigQty {
    return MSXFuturesDataCenter.zhangToShowAmounts(
        coinType: _coinType, symbolM: _symbolModel, zhang: _zhangOrigQty);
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
    final delegateType = _orderModel.getTypeSideText(context);
    var amountsText = _amountsOrigQty.decimal.formatString(digits: _maxF);
    if (_orderModel.closeType == "ALL") {
      amountsText = context.l10n().futures_all_position;
    } else {
      amountsText = "$amountsText $_unitText";
    }
    String callbackUnitText = "%";
    String callbackVal = "";
    if (_orderModel.callback == MSXJCFuturesTrackType.ratio.callbackType) {
      // 比例
      callbackUnitText = "%";
      callbackVal = (_orderModel.callbackVal.decimal * 100.decimal)
          .formatString(digits: 1);
    } else {
      // 价距
      callbackUnitText = _coinType.isUBased ? "USDT" : "USD";
      callbackVal = _orderModel.callbackVal.decimal.formatString(digits: 1);
    }
    Decimal stopPrice = _orderModel.stopPrice.decimal;
    String stopPriceStr =
        stopPrice.formatString(digits: _symbolModel.pricePrecision);
    if (stopPrice == 0.decimal) {
      stopPriceStr = "--";
    }
    String activatePrice = _orderModel.activatePrice(context);
    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.only(top: 16, bottom: 16, left: 16, right: 16),
      child: Column(
        children: [
          cellWithBorder(
            context: context,
            title: context.l10n().finance_order_status, // 订单状态
            values: [orderState.title(context)],
            infoOnTap: orderState.isShowInfo
                ? () {
                    String dialogTitle = "";
                    if (orderState == MSXJCOrderState.USER_REVOCATION ||
                        orderState == MSXJCOrderState.PLATFORM_REVOCATION) {
                      // 撤销原因
                      dialogTitle = context.l10n().futures_reason_cancel;
                    } else if (orderState == MSXJCOrderState.DELEGATION_FAILED) {
                      // 失败原因
                      dialogTitle = context.l10n().cause_failure;
                    }
                    var value = MSXLocalizationUtils.getString(context, _orderModel.desc);
                    showBasicDialog(
                        context: context,
                        title: dialogTitle,
                        content: value,
                        positiveText: context.l10n().i_know);
                  }
                : null,
          ),
          cellSpace(),
          cellWithBorder(
            context: context,
            title: context.l10n().futures_delegate_type, // 委托类型
            values: [delegateType],
            valueColors: [_orderModel.getSideColor(context)],
          ),
          cellSpace(),
          cellWithBorder(
            context: context,
            title: context.l10n().futures_trust_amount, // 委托量
            values: [amountsText],
          ),
          cellSpace(),
          cellWithBorder(
            context: context,
            title: context.l10n().futures_callback_amplitude, // 回调幅度
            values: ["$callbackVal $callbackUnitText"],
          ),
          cellSpace(),
          cellWithBorder(
            context: context,
            title: context.l10n().jc_trigger_price, // 触发价格
            values: [stopPriceStr],
          ),
          cellSpace(),
          cellWithBorder(
            context: context,
            title: context.l10n().futures_activate_price, // 激活价格
            values: [activatePrice],
          ),
        ],
      ),
    );
  }

  Widget _secondSection() {
    final createdTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_orderModel.createdTime));
    final updatedTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_orderModel.updatedTime));
    List<Widget> childrens = [];
    childrens.addAll([
      cellTitleValue(
          context: context,
          title: context.l10n().futures_entrust_time, // 委托时间
          value: createdTime),
      cellSpace(height: 20),
      cellTitleValue(
          context: context,
          title: context.l10n().spot_update_time, // 更新时间
          value: updatedTime),
      cellSpace(height: 20),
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
