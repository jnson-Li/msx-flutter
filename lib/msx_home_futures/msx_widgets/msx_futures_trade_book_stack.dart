import 'package:msx/msx_home_futures/msx_widgets/msx_perpetual_funding_countdown.dart';
import 'package:msx/msx_widgets/msx_order_book_depth_area.dart';
import 'package:msx/msx_widgets/msx_order_book_ratio.dart';
import 'dart:async';
import 'dart:math';
import 'package:rational/rational.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_app_lifecycle_manager.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_book_cell.dart';

/// Calculates the number of fixed-height depth rows that fit beside the order form.
/// The safety inset absorbs small differences between estimated and measured
/// header/footer heights so the row list cannot overflow its fixed-height parent.
int calculateFuturesDepthShowCount({
  required double tradeFormHeight,
  required double otherFormHeight,
  required bool isSingleSide,
}) {
  const rowHeight = 20.0;
  const safetyInset = 4.0;
  final availableHeight = tradeFormHeight - otherFormHeight - safetyInset;
  if (availableHeight <= 0) {
    return 0;
  }
  final rowsPerSide = (availableHeight / 2 / rowHeight).floor();
  return isSingleSide ? rowsPerSide * 2 : rowsPerSide;
}

class MSXJCFuturesTradeBookStackWidget extends ConsumerStatefulWidget {
  final MSXKlineMarketType coinType;

  // 请求结算时间
  final FutureOr<void> Function() fetchSettleTimeCallBack;

  // 宽度
  final double width;

  // 交易表单高度
  final double tradeFormHeight;

  // 是否显示禁止开仓提示
  final bool isShowForbid;

  // 是否显示可用体验金券
  final bool isShowValidCoupons;

  // 订单布局类型
  final MSXJCOrderLayoutType orderLayoutType;

  const MSXJCFuturesTradeBookStackWidget({
    super.key,
    required this.width,
    required this.coinType,
    required this.tradeFormHeight,
    required this.isShowForbid,
    required this.fetchSettleTimeCallBack,
    required this.isShowValidCoupons,
    required this.orderLayoutType,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesTradeBookStackWidgetState();
  }
}

class MSXJCFuturesTradeBookStackWidgetState
    extends ConsumerState<MSXJCFuturesTradeBookStackWidget>
    with LifecycleAware, LifecycleMixin
    implements MSXDepthListener {
  // 保留原始盘口，单位或杠杆变化时从原数量重算，避免对已换算金额重复计算。
  List<MSXDepthItemModel> _rawBids = [];
  List<MSXDepthItemModel> _rawAsks = [];
  // 占比独立订阅原始张数，避免成本单位的多空杠杆差异改变买卖盘占比。
  final _bidRatioProvider = StateProvider<Rational?>((ref) => null);
  int _depthRevision = 0;
  bool _isDepthVisible = true;
  bool _appWasBackground = false;
  bool _restoreDepthOnForeground = false;

  // 结算时间定时器
  Timer? _settleTimer;

  // 结算时间显示文本
  final _settleShowTextProvider = StateProvider((ref) => "--");

  // 深度选择的价格精度
  int _selectedPricePrecision = 4;
  // 上一次选择的价格精度
  int _lastSelectedPricePrecision = 4;

  //
  final _listBuyProvider = StateProvider<List<MSXDepthItemModel>>((ref) => []);

  //
  final _listSellProvider = StateProvider<List<MSXDepthItemModel>>((ref) => []);

  //
  MSXFuturesDepthRepository? _depthRepository;

  // 获取本地缓存
  // LocalDataStore? _localDataStore;

  // 选择默认
  MSXJCDepthChooseType _currentDepthChoose = MSXJCDepthChooseType.defaultText;

  ///
  String _newestPriceText = "0.0";

  ///
  String _markPriceText = "0.0";

  /// 记录上一次的交易对信息
  MSXFuturesTickertModel? _lastTikerModel;

  /// 记录上一次的颜色
  Color? _lastNewColor;

  /// 上一次的交易对
  String _lastSymbol = "";

  /// 资金费率
  String _rateText = "--/";

  //
  MSXJCFuturesWSHelper? _wsHelper;

  /// 绿涨红跌
  bool _isGreenUpRedDown = true;

  String get getDepthPath {
    if (_isGreenUpRedDown) {
      switch (_currentDepthChoose) {
        case MSXJCDepthChooseType.defaultText:
          return MsximageAsset.assetSvgMsxSpotBuySellDefaultIcon;

        case MSXJCDepthChooseType.onlySeeSellOrder:
          return MsximageAsset.assetSvgMsxSpotOnlySellIcon;

        case MSXJCDepthChooseType.onlySeeBuyorder:
          return MsximageAsset.assetSvgMsxSpotOnlyBuyIcon;

        default:
          return MsximageAsset.assetSvgMsxSpotBuySellDefaultIcon;
      }
    } else {
      switch (_currentDepthChoose) {
        case MSXJCDepthChooseType.defaultText:
          return MsximageAsset.assetSvgMsxSpotSellBuyDefaultIcon;

        case MSXJCDepthChooseType.onlySeeSellOrder:
          return MsximageAsset.assetSvgMsxSpotOnlyBuyIcon;

        case MSXJCDepthChooseType.onlySeeBuyorder:
          return MsximageAsset.assetSvgMsxSpotOnlySellIcon;
        default:
          return MsximageAsset.assetSvgMsxSpotSellBuyDefaultIcon;
      }
    }
  }

  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
    // return MSXJCHomeFuturesPageState.of(context)?.coinType ?? MSXKlineMarketType.uType;
  }

  int get _listShowCount {
    // return MSXJCFuturesMath(coinType: _coinType).getOrderbookShowCount(
    //   isShowForbid: widget.isShowForbid,
    //   isShowValidCoupons: widget.isShowValidCoupons,
    //   depthChoose: _currentDepthChoose,
    // );
    return calculateFuturesDepthShowCount(
      tradeFormHeight: widget.tradeFormHeight,
      otherFormHeight: _getOtherFormHeight(),
      isSingleSide: _currentDepthChoose != MSXJCDepthChooseType.defaultText,
    );
  }

  // 合约市场配置
  MSXFuturesSymbolModel get _symbolM {
    try {
      if (!mounted) {
        // 如果 widget 已销毁，返回一个空的模型
        return MSXFuturesSymbolModel.fromMap({});
      }
      return ref.read(futuresStateProvider(type: _coinType)).symbolM;
    } catch (e) {
      // 如果出错，返回一个空的模型
      return MSXFuturesSymbolModel.fromMap({});
    }
  }

  @override
  Widget build(BuildContext context) {
    _depthRepository?.updateOrderbookShowcount(_listShowCount);
    ref.listen(
        futuresStateProvider(type: _coinType).select((value) => value.symbolM),
        (previous, next) {
      setState(() {
        _markPriceText = "--";
        _newestPriceText = "--";
      });
    });
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.fundRateM),
        (previous, next) {
      double fundingRate = next.fundingRate;
      if (next.symbol.isNotNullOrEmpty) {
        _rateText = _symbolM.isDelivery
            ? ""
            : "${(fundingRate.decimal * 100.decimal).formatString(digits: 4)}%/";
      }
    });
    _loadDepthData();
    if (_currentDepthChoose == MSXJCDepthChooseType.onlySeeSellOrder) {
      return _getOnlySeeSellOrderWidget();
    } else if (_currentDepthChoose == MSXJCDepthChooseType.onlySeeBuyorder) {
      return _getOnlySeeBuyOrderWidget();
    } else {
      return _getTradeBookWidget();
    }
  }

  @override
  void didReceiveDepthData(
      {required String symbol,
      required List<MSXDepthItem> asks,
      required List<MSXDepthItem> bids}) {
    // logger.v("ws深度数据: ${asks.length} --- ${bids.length}");
  }

  @override
  void didReceiveFormattedDepthData(String symbol,
      List<MSXDepthItemModel> listBuy, List<MSXDepthItemModel> listSell) async {
    if (symbol != _symbolM.symbol) {
      return;
    }
    _rawBids = List.of(listBuy);
    _rawAsks = List.of(listSell);
    ref.read(_bidRatioProvider.notifier).state = orderBookBidRatio(
      _rawBids.map((item) =>
          item.rawAmountDecimal ?? item.amountDecimal ?? item.amount),
      _rawAsks.map((item) =>
          item.rawAmountDecimal ?? item.amountDecimal ?? item.amount),
    );
    final amountsType =
        ref.read(futuresStateProvider(type: _coinType)).unitType;
    _recalcDepth(listBuy: listBuy, listSell: listSell, unitType: amountsType);
  }

  /// 按指定单位对盘口数据重新换算并更新列表（盘口数量跟随下单面板单位切换）。
  /// WS 推送新深度时用最新单位重算；切换单位时也复用当前缓存数据本地重算，
  /// 避免 WS 无新数据推送时盘口停留在旧单位数值。
  Future<void> _recalcDepth({
    required List<MSXDepthItemModel> listBuy,
    required List<MSXDepthItemModel> listSell,
    required MSXUnitType unitType,
  }) async {
    final revision = ++_depthRevision;
    final state = ref.read(futuresStateProvider(type: _coinType));
    final currentPrice = state.latestTradeOrTickerPrice;
    final message = MSXJCDepthComputeMessage(
      marketType: _coinType,
      currentPrice: currentPrice,
      asks: listSell,
      bids: listBuy,
      futuresMarketConfig: _symbolM,
      futuresUnitType: unitType,
      bidLeverage: state.getLeverage(MSXLongShortDirection.LONG).toInt(),
      askLeverage: state.getLeverage(MSXLongShortDirection.SHORT).toInt(),
      isChineseLang: MSXAppInfoManager().languageIsChinese(),
      isChineseSimple: MSXAppInfoManager().languageIsSimpleChinese(),
      mGroupingSeparator: MSXAppInfoManager().groupSeparator(),
      mDecimalSeparator: MSXAppInfoManager().decimalSeparator(),
    );

    /// 子isolate 进行计算逻辑 [listBuy, listSell];
    // 盘口数量跟随下单面板的单位设置切换（张/数量/名义价值/成本）
    _wsHelper!.recalculateDepthAmount(message).then((value) {
      if (!mounted || revision != _depthRevision) return;
      // _listBuy = value[0];
      // _listSell = value[1];
      ref.read(_listBuyProvider.notifier).update((state) => value[0]);
      ref.read(_listSellProvider.notifier).update((state) => value[1]);

      // 添加空安全校验，防止空引用错误
      ref.read(buyFirstPriceProvider(_coinType).notifier).state =
          (value[0].isNotEmpty && value[0].first.price != null)
              ? value[0].first.price!
              : "";
      ref.read(sellFirstPriceProvider(_coinType).notifier).state =
          (value[1].isNotEmpty && value[1].first.price != null)
              ? value[1].first.price!
              : "";
    });
  }

  @override
  void dispose() {
    _isDepthVisible = false;
    MSXAppLifecycleManager().removeLifecycleStateListener(_onAppLifecycleStateChanged);
    _settleTimer?.cancel();
    _stopWsFollow();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // 杠杆与模式切换后立即重算缓存盘口；listenManual 随页面销毁自动释放。
    for (final side in MSXLongShortDirection.values) {
      ref.listenManual(
          futuresStateProvider(type: _coinType).select((state) => state.getLeverage(side)),
          (previous, next) => _refreshCostDepth());
    }
    ref.listenManual(leverModelProvider(_coinType), (previous, next) => _refreshCostDepth());
    ref.listenManual(
        futuresStateProvider(type: _coinType)
            .select((state) => state.latestTradeOrTickerPrice),
        (previous, next) => _refreshCostDepth());
    ref.listenManual(futuresDepthRefreshProvider(_coinType), (previous, next) {
      if (mounted && _isDepthVisible) _startWsFollow(symbol: _symbolM.symbol);
    });
    _initData();
    _initlocalDataStore();
    final appLifecycle = MSXAppLifecycleManager();
    _appWasBackground = !appLifecycle.isAppForeground;
    _restoreDepthOnForeground = _appWasBackground && _isDepthVisible;
    if (_appWasBackground) _isDepthVisible = false;
    appLifecycle.addLifecycleStateListener(_onAppLifecycleStateChanged);
    Future.microtask(() {
      _startWsFollow(symbol: _symbolM.symbol);
    });
  }

  // 直接监听 App 前后台，补偿嵌套 Tab 未转发 visible/active 的情况。
  // 只恢复切后台前可见的订单簿，后台和销毁时停止订阅及待执行同步任务。
  void _onAppLifecycleStateChanged(AppLifecycleState state) {
    if (!mounted) return;
    if (state != AppLifecycleState.resumed) {
      if (!_appWasBackground) {
        _restoreDepthOnForeground = _isDepthVisible;
        _appWasBackground = true;
        _isDepthVisible = false;
        _stopWsFollow();
      }
      return;
    }
    final restore = _appWasBackground && _restoreDepthOnForeground;
    _appWasBackground = false;
    _restoreDepthOnForeground = false;
    if (restore) {
      _isDepthVisible = true;
      _startWsFollow(symbol: _symbolM.symbol);
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (LifecycleEvent.push == event ||
        LifecycleEvent.pop == event) {
      _loadDepthColorSettings();
      return;
    }
    // 配置尚未到达时也记录可见性，避免后台配置返回后误开订阅，或前台无法恢复。
    if (event == LifecycleEvent.invisible) {
      _isDepthVisible = false;
      _stopWsFollow();
      return;
    }
    if (event == LifecycleEvent.visible || event == LifecycleEvent.active) {
      _isDepthVisible = true;
    }
    final symbol = _symbolM.symbol;
    if (symbol.isNullOrEmpty) return;
    switch (event) {
      case LifecycleEvent.visible:
      case LifecycleEvent.active:

        // visible 与 active 均可恢复，重复通知交给深度仓库合并。
        _startWsFollow(symbol: symbol);
        _loadDepthColorSettings();
        break;
      default:
        break;
    }
  }

  // 卖盘
  Widget _askDepthView(int count) {
    return Consumer(
      builder: (context, ref, child) {
        final list = ref.watch(_listSellProvider);
        return MSXJCFuturesTradeBookCellWidget(
        coinType: _coinType,
          formWidth: widget.width,
          // formHeight: _getFormHeight(),
          listShowCount: min(count, _listShowCount),
          isSell: true,
          depthList: list,
          depthChoose: _currentDepthChoose,
          isShowForbid: widget.isShowForbid,
          isShowValidCoupons: widget.isShowValidCoupons,
        );
      },
    );
  }

  // 买盘
  Widget _bidDepthView(int count) {
    return Consumer(
      builder: (context, ref, child) {
        final list = ref.watch(_listBuyProvider);
        return MSXJCFuturesTradeBookCellWidget(
        coinType: _coinType,
          formWidth: widget.width,
          // formHeight: _getFormHeight(),
          listShowCount: min(count, _listShowCount),
          isSell: false,
          depthList: list,
          depthChoose: _currentDepthChoose,
          isShowForbid: widget.isShowForbid,
          isShowValidCoupons: widget.isShowValidCoupons,
        );
      },
    );
  }

  // 距离交割时间
  String _deliveryDateText(int time) {
    var res = "--";
    final duration = time.duration;
    final d = duration.inDays;
    final h = duration.inHours;
    final m = duration.inMinutes;
    final s = duration.inSeconds;

    if (d >= 1) {
      res = "$d ${context.l10n().k_line_countdown_day}";
    } else if (h >= 1) {
      res = "$h ${context.l10n().flutter_hour}";
    } else if (m >= 1) {
      res = "$m ${context.l10n().futures_mins}";
    } else if (s >= 1) {
      res = "<${context.l10n().jc_one_minute}";
    }
    return res;
  }

  // 资金费率/结算时间
  Widget _fundRateSettlementTime() {
    if (_symbolM.isDelivery &&
        !shouldShowFuturesDeliveryCountdown(_coinType)) {
      return const SizedBox.shrink();
    }
    return Container(
      alignment: widget.orderLayoutType == MSXJCOrderLayoutType.left
          ? Alignment.centerRight
          : Alignment.centerLeft,
      // padding: const EdgeInsets.only(top: 1),
      child: Column(
        crossAxisAlignment: widget.orderLayoutType == MSXJCOrderLayoutType.left
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (_symbolM.isDelivery) ...[
            Text(
              context.l10n().futures_time_to_delivery,
              style: context.cvColors().textThird.s10W400,
            ),
          ] else ...[
            InkWell(
              onTap: () {
                final n = ref
                    .read(futuresStateProvider(type: _coinType))
                    .fundRateM
                    .collectionInternal
                    .toString();
                MSXEventsTrackUtil.track(futuresFeeHelpClick, properties: {
                  'symbol': _symbolM.symbol,
                  'contract_type': MSXKlineMarketType.uType.eventTrackType
                });
                showCommonTipsBottomSheetDialog(context,
                    title: context.l10n().funding_fee,
                    content: context
                        .l10n()
                        .flutter_funding_rates_tips_new
                        .format([n]),
                    useInverseButtonStyle: true);
              },
              child: Container(
                decoration: BoxDecoration(
                  border: RDottedLineBorder(
                    dottedLength: 3,
                    dottedSpace: 2,
                    bottom: BorderSide(
                      color: context.cvColors().textThird,
                    ),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    context.l10n().funds_rate_time,
                    maxLines: 1,
                    style: context.cvColors().textThird.s10W400,
                  ),
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Consumer(
                  builder: (context, ref, child) {
                    // 所有合约的资金费率共用本地倒计时，周期响应返回后立即更新；交割仍显示交割日期。
                    if (usesFuturesFundingCountdown(_coinType,
                        isDelivery: _symbolM.isDelivery)) {
                      final rate = ref.watch(futuresStateProvider(type: _coinType)
                          .select((state) => state.fundRateM));
                      final matchesSymbol = rate.symbol == _symbolM.symbol;
                      final rateText = matchesSymbol
                          ? "${(rate.fundingRate.decimal * 100.decimal).formatString(digits: 4)}%/"
                          : "--/";
                      return MSXPerpetualFundingCountdown(
                        symbol: _symbolM.symbol,
                        nextCollectionTime:
                            matchesSymbol ? rate.nextCollectionTime : 0,
                        refresh: () async {
                          await widget.fetchSettleTimeCallBack();
                        },
                        builder: (context, text) => Text("$rateText$text",
                            style: context.cvColors().textFirst.s10W400),
                      );
                    }
                    final settleShowText = ref.watch(_settleShowTextProvider);
                    return Text("$_rateText$settleShowText",
                        style: context.cvColors().textFirst.s10W400);
                  },
                )),
          ),
        ],
      ),
    );
  }

  /// 获取最新价的颜色
  Color _getLatestPriceColor(String price) {
    /// 原来iOS中的默认颜色是红色
    Color color = context.cvColors().textFirst;
    Decimal newDecimal = 0.decimal;
    Decimal oldDecimal = 0.decimal;
    if (price.isNotNullOrEmpty) {
      newDecimal = price.decimal;
    }
    if (_lastTikerModel!.c.isNotNullOrEmpty) {
      oldDecimal = _lastTikerModel!.c.decimal;
    }
    if (newDecimal == Decimal.zero) {
      return context.cvColors().textFirst;
    }
    if (newDecimal == oldDecimal) {
      return _lastNewColor ?? context.cvColors().textFirst;
    }
    if (newDecimal > oldDecimal) {
      // 上涨
      color = context.cvColors().tradeBuy;
    } else {
      // 下跌
      color = context.cvColors().tradeSell;
    }
    _lastTikerModel = MSXFuturesTickertModel.fromMap({'c': price});
    _lastNewColor = color;
    return color;
  }

  Widget _getOnlySeeBuyOrderWidget() => _getTradeBookWidget();

  Widget _getOnlySeeSellOrderWidget() => _getTradeBookWidget();

  //
  double _getOtherFormHeight() {
    ///
    double height = 0;

    /// 资金费率
    height += 28;
    height += 6;

    /// 价格 和 数量
    height += (28);
    // /// 卖盘距离上面的距离
    height += 6;

    /// 最新价格&标记价格
    height += (48);

    /// 表位
    height += (46);

    return height;
  }

  Widget _getTradeBookWidget() {
    return SizedBox(
      height: widget.tradeFormHeight,
      child: Column(
        children: [
          // 资金费率/结算时间
          _fundRateSettlementTime(),
          // 价格 和 数量
          _topTitleView(),
          // 间距
          _spaceContainer(),
          // 盘口按实际约束分配行数，兼容单双边模式及下单面板高度变化。
          Expanded(
            child: MSXOrderBookDepthArea(
              ticker: _tickerView(),
              askBuilder: _askDepthView,
              bidBuilder: _bidDepthView,
              showAsks: _currentDepthChoose != MSXJCDepthChooseType.onlySeeBuyorder,
              showBids: _currentDepthChoose != MSXJCDepthChooseType.onlySeeSellOrder,
            ),
          ),
          // 普通合约与 RWA 合约共用占比条；仅该区域监听高频盘口占比。
          Consumer(builder: (context, ref, child) {
            return MSXOrderBookRatio(
              bidRatio: ref.watch(_bidRatioProvider),
              buyColor: _isGreenUpRedDown
                  ? context.cvColors().tradeBuy : context.cvColors().tradeSell,
              sellColor: _isGreenUpRedDown
                  ? context.cvColors().tradeSell : context.cvColors().tradeBuy,
              buyLabel: context.l10n().k_line_depth_buy,
              sellLabel: context.l10n().k_line_depth_sell,
            );
          }),
          // 表尾
          _tbfooterView(),
          const SizedBox(
            height: 16,
          ),
        ],
      ),
    );
  }

  // 交割日期的展示由本地时钟驱动；所有资金费率计时均交给共用组件，
  // 不再维护第二套 timer.tick 计数或延迟刷新，避免 RWA、模拟盘继续走旧规则。
  void _handleDeliveryTimerEvent() {
    if (_symbolM.symbol.isNullOrEmpty || !_symbolM.isDelivery) return;
    _rateText = "";
    final settleShowText = _deliveryDateText(_symbolM.deliveryDate);
    ref.read(_settleShowTextProvider.notifier)
        .update((state) => settleShowText);
  }

  void _initData() {
    _lastTikerModel = MSXFuturesTickertModel.fromMap({});
    // _localDataStore = LocalDataStore();
    _wsHelper = MSXJCFuturesWSHelper();
    _settleTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        _handleDeliveryTimerEvent();
      }
    });

    // 缓存 symbolM，避免在回调中访问 ref
    MSXFuturesSymbolModel? cachedSymbolM;
    try {
      if (mounted) {
        cachedSymbolM = ref.read(futuresStateProvider(type: _coinType)).symbolM;
      }
    } catch (e) {
      cachedSymbolM = MSXFuturesSymbolModel.fromMap({});
    }

    final symbolMForCallback =
        cachedSymbolM ?? MSXFuturesSymbolModel.fromMap({});

    _depthRepository = MSXFuturesDepthRepository(
        type: _coinType,
        getAmountPrecision: () {
          if (!mounted) {
            return symbolMForCallback.quantityPrecision;
          }
          try {
            return _symbolM.quantityPrecision;
          } catch (e) {
            return symbolMForCallback.quantityPrecision;
          }
        },
        needFormatted: true,
        delegate: this,
        getPricePrecision: () {
          if (!mounted) {
            return symbolMForCallback.pricePrecision;
          }
          try {
            return _symbolM.pricePrecision;
          } catch (e) {
            return symbolMForCallback.pricePrecision;
          }
        });
  }

  void _initlocalDataStore() {
    final value = MSXMMKVUtil.getInt(kJCCurrentDepthChoose);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _currentDepthChoose = MSXJCDepthChooseType.fromInt(value) ??
              MSXJCDepthChooseType.defaultText;
        });
      }
    });
  }

  void _refreshCostDepth() {
    if (!mounted) return;
    final unit = ref.read(futuresStateProvider(type: _coinType)).unitType;
    if (unit == MSXUnitType.costValue) {
      _recalcDepth(listBuy: _rawBids, listSell: _rawAsks, unitType: unit);
    }
  }

  void _loadDepthData() {
    ref.listen(
        futuresStateProvider(type: _coinType).select((value) => value.symbolM),
        (previous, next) {
      if (next.symbol.isNullOrEmpty) {
        return;
      }
      // 切换交易对时重置数据
      setState(() {
        if (_lastSymbol != next.symbol && _lastSymbol.isNotNullOrEmpty) {
          _rawBids = [];
          _rawAsks = [];
          ref.read(_bidRatioProvider.notifier).state = null;
          _depthRevision++;
          ref.read(_listBuyProvider.notifier).update((state) => []);
          ref.read(_listSellProvider.notifier).update((state) => []);
          ref.read(_settleShowTextProvider.notifier).update((state) => "--");
          _rateText = _symbolM.isDelivery ? "" : "--/";
          _lastSelectedPricePrecision = _symbolM.pricePrecision;
        }
        if (_lastSymbol.isEmpty) {
          _lastSelectedPricePrecision = _symbolM.pricePrecision;
        }

        /// 更新
        _selectedPricePrecision = _lastSelectedPricePrecision;
        _lastSymbol = next.symbol;
      });
      ref.read(sellFirstPriceProvider(_coinType).notifier).state = "";
      ref.read(buyFirstPriceProvider(_coinType).notifier).state = "";
      _startWsFollow(symbol: next.symbol);

      // 修改当前交易对的深度步进
      final depthStep =
          pow(10, -_selectedPricePrecision).toDecimalString() ?? '-';
      _depthRepository!.changeDepthStep(depthStep);
    });

    /// 切换单位：重新订阅 WS，并用最新单位对当前盘口数据本地重算，
    /// 避免 WS 无新数据推送时盘口停留在旧单位数值。
    ref.listen(
        futuresStateProvider(type: _coinType).select((value) => value.unitType),
        (previous, next) {
      final symbol =
          ref.read(futuresStateProvider(type: _coinType)).symbolM.symbol;
      _startWsFollow(symbol: symbol);
      final currentBuy = _rawBids;
      final currentSell = _rawAsks;
      if (currentBuy.isNotEmpty || currentSell.isNotEmpty) {
        _recalcDepth(listBuy: currentBuy, listSell: currentSell, unitType: next);
      }
    });
  }

  void _loadDepthColorSettings() {
    final value = MSXMMKVUtil.getString(
        MSXMmkvKeyConstants.MSXUpDownColorSettingsPage,
        defaultValue: "")!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _isGreenUpRedDown = value.isEmpty || value.toBool();
        });
      }
    });
  }

  ///
  Widget _spaceContainer() {
    return const SizedBox(
      height: 6,
    );
  }

  /// 开始订阅
  void _startWsFollow({required String symbol}) {
    if (!mounted || !_isDepthVisible || symbol.isEmpty ||
        !MSXAppLifecycleManager().isAppForeground) {
      return;
    }
    // logger.i('切换币对，重新订阅消息， --- symbol $symbol');
    // 限制重复点击
    // EasyThrottle.throttle('starWSFollow', const Duration(milliseconds: 200),
    //     () {
    // });
    _depthRepository?.synchronizeDepth(symbol: symbol, limit: kDepthRepositoryLimit);
  }

  /// 停止订阅
  void _stopWsFollow({String? symbol}) {
    // if (symbol.isNullOrEmpty) {
    //   return;
    // }
    _depthRepository?.stopDepthFollow(symbol: symbol);
  }

  // 切换盘口显示类型
  Widget _switchDepthView() {
    return InkWell(
      onTap: () {
        int index = 0;
        if (_currentDepthChoose == MSXJCDepthChooseType.defaultText) {
          index = 1;
        } else if (_currentDepthChoose ==
            MSXJCDepthChooseType.onlySeeSellOrder) {
          index = 2;
        } else {
          index = 0;
        }
        setState(() {
          _currentDepthChoose = MSXJCDepthChooseType.fromInt(index) ??
              MSXJCDepthChooseType.defaultText;

          MSXMMKVUtil.setInt(kJCCurrentDepthChoose, _currentDepthChoose.value);
        });
      },
      child: Container(
        margin: const EdgeInsets.only(left: 8),
        // padding: const EdgeInsets.all(5),
        child: SvgPicture.asset(
          context.asset(getDepthPath),
          width: 20,
          height: 20,
        ),
      ),
    );
  }

  // 精度
  Widget _switchPrecision() {
    final value = pow(10, -_selectedPricePrecision).toDecimalString() ?? '-';
    return InkWell(
      onTap: () {
        _switchShowPrecision();
      },
      child: Container(
        height: 20,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 10, right: 6),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: const BorderRadius.all(Radius.circular(2)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                alignment: Alignment.centerLeft,
                child: Text(value, style: context.cvColors().textFirst.s10W400),
              ),
            ),
            context.walletDropDownImage()
          ],
        ),
      ),
    );
  }

  /// 切换盘口显示价格精度
  void _switchShowPrecision() {
    String selectedText =
        pow(10, -_selectedPricePrecision).toDecimalString() ?? '-';
    var titles = List.generate(
        _symbolM.depthPrecisionMerge,
        (index) =>
            pow(10, index - _symbolM.pricePrecision).toDecimalString() ?? '-');
    showItemChooseDialog(context,
            title: context.l10n().futures_order_book_depth,
            list: titles,
            selectedText: selectedText)
        .then((value) {
      if (mounted) {
        setState(() {
          int index = value["index"];
          _selectedPricePrecision = _symbolM.pricePrecision - index;
          _lastSelectedPricePrecision = _selectedPricePrecision;
          _depthRepository!.changeDepthStep(titles[index]);
        });
      }
    });
  }

  // 表位
  Widget _tbfooterView() {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      height: 20,
      child: Row(
        children: [
          Expanded(child: _switchPrecision()),
          _switchDepthView(),
        ],
      ),
    );
  }

  // 最新价格&标记价格
  Widget _tickerView() {
    return Consumer(
      builder: (context, ref, child) {
        final latestPrice = ref.watch(futuresStateProvider(type: _coinType)
            .select((value) => value.latestTradeOrTickerPrice));
        final markPriceM = ref.watch(futuresStateProvider(type: _coinType)
            .select((value) => value.markPriceM));
        final symbolM = ref.read(futuresStateProvider(type: _coinType)
            .select((value) => value.symbolM));
        final digits = symbolM.pricePrecision;
        if (latestPrice.isNotNullOrEmpty) {
          _newestPriceText = latestPrice.decimal.formatString(digits: digits);
        } else {
          _newestPriceText = "--";
        }
        if (markPriceM.p.isNotNullOrEmpty && markPriceM.s == _symbolM.symbol) {
          _markPriceText = markPriceM.p.decimal.formatString(digits: digits);
        } else {
          _markPriceText = "--";
        }

        ///
        Color textColor = _getLatestPriceColor(latestPrice);
        return Container(
          margin: const EdgeInsets.only(bottom: 4),
          alignment: Alignment.centerLeft,
          child: Column(
            children: [
              InkWell(
                onTap: () {
                  ref
                      .read(futuresStateProvider(type: _coinType).notifier)
                      .updatePriceInputFillValue(_newestPriceText, true);
                },
                child: Container(
                  alignment: Alignment.centerLeft,
                  child: AutoSizeText(
                    _newestPriceText,
                    maxLines: 1,
                    style: textColor.s18W700,
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  showCommonTipsBottomSheetDialog(
                    context,
                    title: context.l10n().futures_mark_price,
                    content: context.l10n().futures_handicap_tips,
                    useInverseButtonStyle: true,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 0),
                  child: Container(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: BoxDecoration(
                        border: RDottedLineBorder(
                          dottedLength: 3,
                          dottedSpace: 2,
                          bottom: BorderSide(
                            color: context.cvColors().textSecond,
                          ),
                        ),
                      ),
                      child: Text(
                        _markPriceText,
                        style: context.cvColors().textSecond.s10W400,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // void _showDepthChooseList() {
  //   late List<String> depthChooseList = [
  //     MSXJCDepthChooseType.defaultText.title(context), // 默认
  //     MSXJCDepthChooseType.onlySeeSellOrder.title(context), // 只看卖单
  //     MSXJCDepthChooseType.onlySeeBuyorder.title(context) // 只看买单
  //   ];
  //   showItemChooseDialog(context,
  //           list: depthChooseList, selectedIndex: _currentDepthChoose.value)
  //       .then((value) {
  //     setState(() {
  //       int index = value["index"];
  //       _currentDepthChoose =
  //           MSXJCDepthChooseType.fromInt(index) ?? MSXJCDepthChooseType.defaultText;
  //       _localDataStore!
  //           .setInt(kJCCurrentDepthChoose, _currentDepthChoose.value);
  //     });
  //   });
  // }

  // 价格 数量
  Widget _topTitleView() {
    String price = context.l10n().price;
    String count = context.l10n().count;
    final priceUnit = _coinType.isUBased ? "USDT" : "USD";
    // 数量单位跟随下单面板的单位设置切换（张/数量/名义价值/成本），与 main 分支一致
    final countUnit = _coinType.amountsUnit(ref: ref);
    return Container(
      margin: const EdgeInsets.only(top: 7),
      height: 30,
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Text(
            "$price\n($priceUnit)",
            style: context.cvColors().textThird.s10W400,
            textAlign: TextAlign.left,
          ),
          const Expanded(child: SizedBox()),
          Text(
            "$count\n($countUnit)",
            style: context.cvColors().textThird.s10W400,
            textAlign: TextAlign.right,
          ),
        ],
      ),
    );
  }
}
