import 'package:msx/msx_widgets/msx_order_book_depth_area.dart';
import 'package:msx/msx_widgets/msx_order_book_ratio.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_precision_controller.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_depth_type_dialog.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_depth_progress.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_pair_labels.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

enum MSXCompare {
  small, //成交价比上次小
  big, //成交价比上次大
  custom, //显示普通字体颜色
}

///现货中间交易区域的右边盘口区域组件
class MSXSpotTradeRightWidget extends StatefulWidget {
  //系统时间
  final int? systemTime;

  final double height;

  ///当前市场的24h涨跌幅
  final MSXTickerModel? spotTicker24h;

  //当前市场最新价的折合价
  final String? convertAmount;

  //折合价币种符号
  final String? convertCoin;

  //当前市场配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  /// 父页面已从对应产品仓库取配置，RWA 最新价不能再查询普通现货缓存。
  int get lastPricePrecision => currentSymbolConfig?.pricePrecision ?? 0;

  //最新价的点击事件
  final ValueChanged<String?> lastPriceOnclick;

  //当前市场的精度列表
  final List<String> depthPrecisionList;

  //点击精度选择的回调
  final ValueChanged<String> precisionCallback;

  ///当前的精度：父页面持有的权威值，组件重建后据此恢复选中态
  final String? currentPrecision;

  final MSXDepthPrecisionController depthPrecisionController;

  //点击价格的点击回调
  final ValueChanged<Pair<MSXDepthType, MSXDepthItemModel?>> priceClickCallback;

  final List<MSXDepthItemModel>? askLists;

  final List<MSXDepthItemModel>? bidLists;
  final String depthPath;

  const MSXSpotTradeRightWidget(
      {super.key,
      required this.height,
      this.spotTicker24h,
      this.currentSymbolConfig,
      this.convertAmount,
      this.convertCoin,
      this.askLists,
      this.bidLists,
      this.systemTime,
      // required this.orderType,
      required this.priceClickCallback,
      required this.depthPrecisionList,
      this.currentPrecision,
      // required this.controller,
      required this.depthPrecisionController,
      required this.lastPriceOnclick,
      required this.precisionCallback,
      required this.depthPath});

  @override
  State<StatefulWidget> createState() {
    return MSXSpotTradeRightWidgetState();
  }
}

class MSXSpotTradeRightWidgetState extends State<MSXSpotTradeRightWidget>
    with LifecycleAware, LifecycleMixin {
  final GlobalKey key = GlobalKey();

  //以下两个变量都是为了比较最新价的变动
  MSXStepLast? _stepLast;
  var type = MSXCompare.custom;

  ///本组件内用户最近一次选择的步进，可能因组件重建而丢失
  String _localPrecision = '';

  String get _selectedPrecision => resolveSelectedDepthPrecision(
        precisionList: widget.depthPrecisionList,
        localPrecision: _localPrecision,
        pagePrecision: widget.currentPrecision,
      );

  //默认,只看卖单,只看买单
  List<String> depthChooseList = [];

  //当前选择的是上面哪个
  int currentDepthChoose = 0;

  MSXDepthType _depthType = MSXDepthType.countBase;

  /// 绿涨红跌
  bool _isGreenUpRedDown = true;

  Color get _upColor => _isGreenUpRedDown
      ? context.cvColors().tradeBuy
      : context.cvColors().tradeSell;

  Color get _downColor => _isGreenUpRedDown
      ? context.cvColors().tradeSell
      : context.cvColors().tradeBuy;

  Color get _upBgColor => _isGreenUpRedDown
      ? context.cvColors().tradeBuyDisable
      : context.cvColors().tradeSellDisable;

  Color get _downBgColor => _isGreenUpRedDown
      ? context.cvColors().tradeSellDisable
      : context.cvColors().tradeBuyDisable;

  String get getDepthPath {
    if (_isGreenUpRedDown) {
      switch (currentDepthChoose) {
        case 0:
          return MsximageAsset.assetSvgMsxSpotBuySellDefaultIcon;

        case 1:
          return MsximageAsset.assetSvgMsxSpotOnlySellIcon;

        case 2:
          return MsximageAsset.assetSvgMsxSpotOnlyBuyIcon;

        default:
          return MsximageAsset.assetSvgMsxSpotBuySellDefaultIcon;
      }
    } else {
      switch (currentDepthChoose) {
        case 0:
          return MsximageAsset.assetSvgMsxSpotSellBuyDefaultIcon;

        case 1:
          return MsximageAsset.assetSvgMsxSpotOnlyBuyIcon;

        case 2:
          return MsximageAsset.assetSvgMsxSpotOnlySellIcon;
        default:
          return MsximageAsset.assetSvgMsxSpotSellBuyDefaultIcon;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    depthChooseList.clear();
    depthChooseList.add(context.l10n().default_text);
    depthChooseList.add(context.l10n().only_see_sell_order); //只看卖单
    depthChooseList.add(context.l10n().only_see_buy_order); //只看买单
    return _getBody();
  }

  MSXDepthItemModel getTotalAmount(
      {required int index, required List<MSXDepthItemModel>? subList}) {
    String? amountTotal = '0';
    if (index != 0) {
      Decimal total = Decimal.fromInt(0);
      for (int i = 0; i <= index; i++) {
        total += Decimal.parse(subList?[i].amount?.doubleSubmit() ?? '0');
      }
      amountTotal = total.toString();
    } else {
      amountTotal = subList?[index].amount?.doubleSubmit();
    }
    var bean = subList?[index];
    var newBean = MSXDepthItemModel(
        price: bean?.price,
        amount: bean?.amount,
        showAmount: bean?.showAmount,
        progress: bean?.progress,
        hasOrder: bean?.hasOrder,
        totalAmount: amountTotal
            ?.toDecimalString(
                scale: widget.currentSymbolConfig?.baseCurrencyPrecision ?? 8,
                isNeedGroupSeparator: false,
                mode: MSXRoundingMode.floor)
            ?.doubleSubmit());
    return newBean;
  }

  @override
  void initState() {
    super.initState();
    _getSpotDepthType();

    widget.depthPrecisionController.addListener(_onPrecisionChanged);
  }

  @override
  void dispose() {
    widget.depthPrecisionController.removeListener(_onPrecisionChanged);
    super.dispose();
  }

  /// 父页面重置步进时同步本地选中值；控制器是一次性通知，值取完即被清空。
  void _onPrecisionChanged() {
    final precision = widget.depthPrecisionController.currentPrecision;
    if (precision != null && precision != _localPrecision) {
      setState(() {
        _localPrecision = precision;
      });
    }
    _refreshUpDownColorPreference();
  }

  /// 读取涨跌色偏好（空配置按默认绿涨红跌），只在与当前取值不同时刷新，
  /// 避免精度回调和页面可见事件每次都重建整个盘口。
  void _refreshUpDownColorPreference() {
    final value = MSXMMKVUtil.getString(
        MSXMmkvKeyConstants.MSXUpDownColorSettingsPage,
        defaultValue: "")!;
    final isGreenUpRedDown = value.isEmpty || value.toBool();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || isGreenUpRedDown == _isGreenUpRedDown) {
        return;
      }
      setState(() {
        _isGreenUpRedDown = isGreenUpRedDown;
      });
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _getSpotDepthType();
      _refreshUpDownColorPreference();
    }
  }

  Widget _getBody() {
    return SizedBox(
      height: widget.height,
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: [
          Column(
            key: key,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              _getTitle(),
              Expanded(
                  child: Column(
                children: [
                  // 使用标题、最新价和底栏布局后的实际剩余高度计算盘口档位。
                  Expanded(
                    child: MSXOrderBookDepthArea(
                      ticker: _getLastPriceWidget(),
                      askBuilder: _getSellDepth,
                      bidBuilder: _getBuyDepth,
                      showAsks: currentDepthChoose != 2,
                      showBids: currentDepthChoose != 1,
                    ),
                  ),
                  // 现货与 RWA 现货共用双侧原始数量，单边显示不改变统计口径。
                  Padding(
                    padding: const EdgeInsets.only(left: MSXUIConstants.px_6),
                    child: MSXOrderBookRatio(
                      bidRatio: orderBookBidRatio(
                        (widget.bidLists ?? <MSXDepthItemModel>[])
                            .map((item) => item.rawAmountDecimal ??
                                item.amountDecimal ?? item.amount),
                        (widget.askLists ?? <MSXDepthItemModel>[])
                            .map((item) => item.rawAmountDecimal ??
                                item.amountDecimal ?? item.amount),
                      ),
                      buyColor: _upColor,
                      sellColor: _downColor,
                      buyLabel: context.l10n().k_line_depth_buy,
                      sellLabel: context.l10n().k_line_depth_sell,
                    ),
                  ),
                  _getPrecisionMerge()
                ],
              ))
            ],
          ),
          //暂停交易
          Offstage(
            offstage: widget.currentSymbolConfig?.tradingEnabled != false,
            child: _getPauseTrade(),
          ),
        ],
      ),
    );
  }

  //买盘盘口
  Widget _getBuyDepth(int count) {
    var endIndex = count;
    if ((widget.bidLists?.length ?? 0) < count) {
      endIndex = widget.bidLists?.length ?? 0;
    }

    var subList = widget.bidLists?.sublist(0, endIndex);
    final maxAmount = maxDepthAmount(subList ?? const <MSXDepthItemModel>[]);

    return ListView.builder(
        padding: const EdgeInsets.only(top: 0),
        itemCount: count,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          var price = '--';
          var amount = '--';
          var progress = 0.0;
          var hasOrder = false;
          if (subList != null &&
              subList.isNotEmpty == true &&
              subList.length > index) {
            subList[index].price?.let((self) => price = self);
            switch (_depthType) {
              case MSXDepthType.countBase:
                subList[index].showAmount?.let((self) => amount = self);
                break;
              case MSXDepthType.accumulateBase:
                subList[index].showTotalAmount?.let((self) => amount = self);
                break;
              case MSXDepthType.countQuote:
                subList[index].showAmountInQuote?.let((self) => amount = self);
                break;
              case MSXDepthType.accumulateQuote:
                subList[index]
                    .showTotalAmountInQuote
                    ?.let((self) => amount = self);
                break;
            }
            try {
              progress = depthAmountProgress(subList[index], maxAmount);
            } catch (e) {
              progress = 0;
            }
            subList[index].hasOrder?.let((self) => hasOrder = self);
          }
          return InkWell(
            onTap: () {
              widget.priceClickCallback.call(Pair(_depthType, subList?[index]));
            },
            child: Row(
              children: [
                Visibility(
                    visible: hasOrder,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.cvColors().main,
                      ),
                    )),
                Expanded(
                  child: Container(
                    color: context.cvColors().bgFirst,
                    height: 20,
                    width: double.infinity,
                    child: Stack(
                      alignment: AlignmentDirectional.centerEnd,
                      children: [
                        AnimatedFractionallySizedBox(
                          alignment: Alignment.center,
                          widthFactor: (progress.isFinite
                                  ? progress.clamp(0.0, 1.0)
                                  : 0.0)
                              .toDouble(),
                          curve: Curves.easeInOut,
                          duration: const Duration(milliseconds: 500),
                          child: Container(
                            color: _upBgColor,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 2, left: 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: AutoSizeText(
                                    price.toIndentString() ?? price,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    minFontSize: 1,
                                    style: _upColor.s12W400),
                              ),
                              AutoSizeText(amount.toIndentString() ?? amount,
                                  textAlign: TextAlign.end,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  minFontSize: 1,
                                  style: context.cvColors().textFirst.s12W400),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        });
  }

  //最新价，折合价
  Widget _getLastPriceWidget() {
    if (_stepLast == null ||
        _stepLast?.symbol != widget.spotTicker24h?.symbol) {
      _stepLast = null;
      type = MSXCompare.custom;
    } else {
      if ((widget.spotTicker24h?.close?.toDoubleOrNull() ?? 0) >
          (_stepLast?.stepLastPrice?.toDoubleOrNull() ?? 0)) {
        type = MSXCompare.big;
      } else if ((widget.spotTicker24h?.close?.toDoubleOrNull() ?? 0) <
          (_stepLast?.stepLastPrice?.toDoubleOrNull() ?? 0)) {
        type = MSXCompare.small;
      }
    }
    _stepLast = MSXStepLast(
        stepLastPrice: widget.spotTicker24h?.close,
        symbol: widget.spotTicker24h?.symbol);

    final pricePrecision = widget.lastPricePrecision;
    return InkWell(
      onTap: () {
        widget.lastPriceOnclick.call(widget.spotTicker24h?.close);
      },
      child: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: MSXUIConstants.px_6, bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AutoSizeText(
                widget.spotTicker24h?.close
                        ?.toDecimalString(
                            minDigits: pricePrecision, scale: pricePrecision)
                        ?.toIndentString() ??
                    '--',
                maxLines: 1,
                style: context.cvColors().textFirst.s18W600.copyWith(
                    color: type == MSXCompare.small
                        ? _downColor
                        : type == MSXCompare.big
                            ? _upColor
                            : context.cvColors().textFirst)),
            Container(
              decoration: BoxDecoration(
                border: RDottedLineBorder(
                  dottedLength: 3,
                  dottedSpace: 2,
                  bottom: BorderSide(
                    color: context.cvColors().textSecond,
                  ),
                ),
              ),
              child: AutoSizeText(
                  '${widget.convertCoin ?? ''} ${widget.convertAmount?.toIndentString() ?? '--'}',
                  maxLines: 1,
                  style: context.cvColors().textSecond.s10W400),
            ),
          ],
        ),
      ),
    );
  }

  //暂停交易的ui组件
  Widget _getPauseTrade() {
    return Container(
      width: double.infinity,
      // height: key.globalPaintBounds?.height,
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          image: DecorationImage(
            fit: BoxFit.fill,
            image: AssetImage(
                context.asset(MsximageAsset.assetWebpMsxSpotDepthBg)),
          )),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.currentSymbolConfig?.symbol
                    ?.replaceAll('_', '/')
                    .toUpperCase() ??
                '',
            style: context.font16().copyWith(height: 1),
          ),
          const SizedBox(
            height: 4,
          ),
          Text(
            context.l10n().pause_trade, //暂停交易
            style:
                context.font16().copyWith(color: context.cvColors().textSecond),
          )
        ],
      ),
    );
  }

  //精度合并，买卖盘口小图标
  Widget _getPrecisionMerge() {
    return Container(
      padding: const EdgeInsets.only(left: MSXUIConstants.px_6, top: 8),
      child: Row(
        children: [
          Expanded(
              child: Container(
            margin: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                var showList = widget.depthPrecisionList
                    .map((e) => e.toIndentString() ?? e)
                    .toList();
                showItemChooseDialog(context,
                        title: context.l10n().futures_order_book_depth,
                        list: widget.depthPrecisionList,
                        showList: showList,
                        selectedText: _selectedPrecision)
                    .then((value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _localPrecision = value["selectItem"];
                  });
                  widget.precisionCallback.call(_localPrecision);
                });
              },
              child: Container(
                height: 24,
                padding: const EdgeInsets.only(left: 12, right: 8),
                decoration: BoxDecoration(
                    color: context.cvColors().bgInput,
                    borderRadius: BorderRadius.circular(4)),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(
                            _selectedPrecision.toIndentString() ??
                                _selectedPrecision,
                            style: context.cvColors().textFirst.s12W400)),
                    context.walletDropDownImage(height: 14, width: 14)
                  ],
                ),
              ),
            ),
          )),
          InkWell(
            onTap: () {
              setState(() {
                if (currentDepthChoose == 0) {
                  currentDepthChoose = 1;
                } else if (currentDepthChoose == 1) {
                  currentDepthChoose = 2;
                } else {
                  currentDepthChoose = 0;
                }
              });
            },
            child: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: BorderRadius.circular(4),
              ),
              child: SvgPicture.asset(
                context.asset(getDepthPath),
                width: 24,
                height: 24,
              ),
            ),
          )
        ],
      ),
    );
  }

  //卖盘盘口
  Widget _getSellDepth(int count) {
    var endIndex = count;
    if ((widget.askLists?.length ?? 0) < count) {
      endIndex = widget.askLists?.length ?? 0;
    }

    var subList = widget.askLists?.sublist(0, endIndex);
    final maxAmount = maxDepthAmount(subList ?? const <MSXDepthItemModel>[]);
    return ListView.builder(
        padding: const EdgeInsets.only(top: 0),
        itemCount: count,
        reverse: true,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          var price = '--';
          var amount = '--';
          var progress = 0.0;
          var hasOrder = false;
          if (subList != null &&
              subList.isNotEmpty == true &&
              subList.length > index) {
            subList[index].price?.let((self) => price = self);
            switch (_depthType) {
              case MSXDepthType.countBase:
                subList[index].showAmount?.let((self) => amount = self);
                break;
              case MSXDepthType.accumulateBase:
                subList[index].showTotalAmount?.let((self) => amount = self);
                break;
              case MSXDepthType.countQuote:
                subList[index].showAmountInQuote?.let((self) => amount = self);
                break;
              case MSXDepthType.accumulateQuote:
                subList[index]
                    .showTotalAmountInQuote
                    ?.let((self) => amount = self);
                break;
            }
            try {
              progress = depthAmountProgress(subList[index], maxAmount);
            } catch (e) {
              progress = 0;
            }
            subList[index].hasOrder?.let((self) => hasOrder = self);
          }
          return InkWell(
            onTap: () {
              widget.priceClickCallback.call(Pair(_depthType, subList?[index]));
            },
            child: Row(
              children: [
                Visibility(
                    visible: hasOrder,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.cvColors().main,
                      ),
                    )),
                Expanded(
                  child: Container(
                    color: context.cvColors().bgFirst,
                    height: 20,
                    child: Stack(
                      alignment: AlignmentDirectional.centerEnd,
                      children: [
                        AnimatedFractionallySizedBox(
                          alignment: Alignment.center,
                          widthFactor: (progress.isFinite
                                  ? progress.clamp(0.0, 1.0)
                                  : 0.0)
                              .toDouble(),
                          curve: Curves.easeInOut,
                          duration: const Duration(milliseconds: 500),
                          child: Container(
                            color: _downBgColor,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 2, left: 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: AutoSizeText(
                                    price.toIndentString() ?? price,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    minFontSize: 1,
                                    style: _downColor.s12W400),
                              ),
                              AutoSizeText(amount.toIndentString() ?? amount,
                                  textAlign: TextAlign.end,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  minFontSize: 1,
                                  style: context.cvColors().textFirst.s12W400),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        });
  }

  void _getSpotDepthType() {
    MSXSpotTradePrefs.getSpotDepthType().then((value) {
      if (value != _depthType) {
        setState(() {
          _depthType = value;
        });
      }
    });
  }

  //价格，数量标题栏
  Widget _getTitle() {
    // 与可买/可卖和输入框使用同一单位规则；普通缓存缺少 RWA 时从币对保留 .M。
    // 表头和数量类型弹框共用这两个名称，切换数量/累计后单位保持一致。
    final labels = MSXSpotPairLabels(config: widget.currentSymbolConfig);
    final baseCurrency = labels.availableBaseUnit(MSXCurrencyConfigRepository()
            .getCurrencyConfig(
                currency: widget.currentSymbolConfig?.baseCurrency ?? '')
            ?.displayName);
    final quoteCurrency = labels.availableQuoteUnit(MSXCurrencyConfigRepository()
            .getCurrencyConfig(
                currency: widget.currentSymbolConfig?.quoteCurrency ?? '')
            ?.displayName);

    return Container(
      padding: const EdgeInsets.only(
          left: MSXUIConstants.px_6, bottom: 8, right: 0),
      child: Row(
        children: [
          Text('${context.l10n().price}\n($quoteCurrency)',
              textAlign: TextAlign.left,
              style: context.cvColors().textSecond.s10W400),
          Expanded(
              child: InkWell(
            onTap: () {
              showDepthTypeDialog(context,
                      baseCurrency: baseCurrency,
                      quoteCurrency: quoteCurrency,
                      initDepthType: _depthType)
                  .then((value) {
                if (value != null) {
                  setState(() {
                    _depthType = value;
                  });
                  MSXSpotTradePrefs.setSpotDepthType(depthType: value);
                }
              });
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                    depthTypeToString(context, true,
                        depthType: _depthType,
                        baseCurrency: baseCurrency,
                        quoteCurrency: quoteCurrency),
                    textAlign: TextAlign.right,
                    style: context.cvColors().textSecond.s10W400),
                const SizedBox(
                  width: 2,
                ),
                context.walletDropDownImage()
              ],
            ),
          ))
        ],
      ),
    );
  }
}

//上一次最新的成交价，以及对应的市场
class MSXStepLast {
  String? stepLastPrice;
  String? symbol;

  MSXStepLast({this.stepLastPrice, this.symbol});
}
