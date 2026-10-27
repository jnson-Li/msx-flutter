import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_item/msx_spot/msx_history_deal_item.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_spot/msx_history_deal_page_merge.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_spot/msx_history_order_logo.dart';

///历史委托详情
class MSXHistoryOrderDetailWidget extends StatefulWidget {
  const MSXHistoryOrderDetailWidget(
      {super.key, required this.bizType, this.spotOrderInfo,
      this.product = MSXSpotProduct.spot});

  final MSXBizType bizType;
  final MSXSpotProduct product;

  final MSXSpotOrderInfo? spotOrderInfo;

  @override
  State<MSXHistoryOrderDetailWidget> createState() =>
      MSXHistoryOrderDetailWidgetState();
}

class MSXHistoryOrderDetailWidgetState
    extends State<MSXHistoryOrderDetailWidget> {
  late RefreshController refreshController;
  bool isLoading = true;
  bool _isLoadingDeals = false;
  bool _isLoadingLogo = false;
  String _logo = '';
  final _walletRepository = MSXWalletRepository();

  ///原始数据
  List<MSXSpotDealHistoryItemModel> listData =
      <MSXSpotDealHistoryItemModel>[];

  late final _spotTradeRepository = MSXSpotTradeRepository(product: widget.product);

  @override
  void initState() {
    super.initState();
    if (!_isMarketOrLimit()) {
      isLoading = false;
    }
    refreshController = RefreshController(initialRefresh: false);
    _loadHeaderLogo();
  }

  @override
  void dispose() {
    refreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final symbolConfig = MSXSpotMarketConfigRepository.forProduct(widget.product)
        .getSpotMarketConfig(symbol: widget.spotOrderInfo?.symbol ?? '');
    String symbolName = symbolConfig?.displayName ??
        widget.spotOrderInfo?.symbol?.toUpperCase() ??
        '';
    return Scaffold(
      appBar: MSXJCAppBar(
        title: symbolName,
      ),
      body: LifecycleWrapper(
          onLifecycleEvent: onLifecycleEvent, child: _getBody()),
    );
  }

  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _getData(isRefresh: true);
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
      default:
        break;
    }
  }

  Widget _getBody() {
    return SmartRefresher(
        enablePullUp: _isMarketOrLimit(),
        enablePullDown: _isMarketOrLimit(),
        onRefresh: () {
          _getData(
            isRefresh: true,
          );
        },
        onLoading: () {
          _getData();
        },
        controller: refreshController,
        child: isLoading
            ? const MSXSpotTraderListShimmerWidget()
            : listData.isEmpty
                ? SingleChildScrollView(
                    child: Column(
                      children: [
                        _getHead(context),
                        _isMarketOrLimit()
                            ? const MSXEmptyDataWidget()
                            : Container()
                      ],
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: listData.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _getHead(context);
                      }
                      return MSXHistoryDealItem(
                        product: widget.product,
                        bizType: widget.bizType,
                        itemModel: listData[index - 1],
                        isDetailPage: true,
                      );
                    },
                  ));
  }

  Widget _getHead(BuildContext context) {
    var stateMap = _getOrderStateColor(context,
        state: MSXOrderStatus.fromString(widget.spotOrderInfo?.state),
        executedQty: widget.spotOrderInfo?.executedQty,
        activeState: widget.spotOrderInfo?.activeState,
        type: widget.spotOrderInfo?.type);

    // 图标由独立的产品币种请求加载，返回后刷新，避免首次缓存为空时一直占位。
    var symbolConfig = MSXSpotMarketConfigRepository.forProduct(widget.product)
        .getSpotMarketConfig(symbol: widget.spotOrderInfo?.symbol ?? '');

    String side = '';
    switch (widget.spotOrderInfo?.type) {
      case MSXSpotDoOrderModel.market:
      case MSXSpotDoOrderModel.limit:
        if (widget.spotOrderInfo?.side == MSXSpotTradeSide.buy) {
          if (widget.spotOrderInfo?.type == MSXSpotDoOrderModel.limit) {
            side =
                "${context.l10n().jc_limit_price} / ${context.l10n().flutter_buy}"; //限价买入
          } else {
            side =
                "${context.l10n().market_price} / ${context.l10n().flutter_buy}"; //市价买入
          }
        } else {
          if (widget.spotOrderInfo?.type == MSXSpotDoOrderModel.limit) {
            side =
                "${context.l10n().jc_limit_price} / ${context.l10n().flutter_sell}"; //限价卖出
          } else {
            side =
                "${context.l10n().market_price} / ${context.l10n().flutter_sell}"; //市价卖出
          }
        }
        break;
      case MSXSpotDoOrderModel.profitLoss:
      case MSXSpotDoOrderModel.tracking:
        side =
            '${widget.spotOrderInfo?.type == MSXSpotDoOrderModel.profitLoss ? context.l10n().futures_tp_sl : context.l10n().futures_tracking}/${widget.spotOrderInfo?.side == MSXSpotTradeSide.buy ? context.l10n().flutter_buy : context.l10n().flutter_sell}';
        break;
      case null:
        break;
    }

    String feeContent = '';

    /// 平台手续费抵扣可能存在多笔手续费
    if (widget.spotOrderInfo?.deductServices == null ||
        widget.spotOrderInfo?.deductServices?.isEmpty == true) {
      String feeCurrency = MSXCurrencyConfigRepository()
              .getCurrencyConfig(
                  currency: widget.spotOrderInfo?.feeCurrency ?? '')
              ?.displayName ??
          '';
      feeContent = widget.spotOrderInfo?.fee == null
          ? '--'
          : '${widget.spotOrderInfo?.fee} $feeCurrency';
    } else {
      StringBuffer buffer = StringBuffer();
      widget.spotOrderInfo?.deductServices?.forEach((element) {
        if (element.fee.isNotNullOrBlank &&
            element.fee != "null" &&
            (element.fee?.toDouble() ?? 0) > 0) {
          String feeCurrency = MSXCurrencyConfigRepository()
                  .getCurrencyConfig(currency: element.feeCurrency ?? '')
                  ?.displayName ??
              '';
          buffer.write(
              element.fee == null ? '--' : '${element.fee} $feeCurrency');
          buffer.write(" + ");
        }
      });
      feeContent = buffer.toString().trim();
      feeContent = feeContent.substring(0, feeContent.length - 1);
    }

    return Column(
      children: [
        // Align(
        //   alignment: Alignment.centerRight,
        //   child: Container(
        //     padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
        //     decoration: BoxDecoration(
        //         color: stateMap['bgColor'],
        //         borderRadius: const BorderRadius.only(
        //             topLeft: Radius.circular(20),
        //             bottomLeft: Radius.circular(20))),
        //     child: Text(
        //       stateMap['content'],
        //       style: context.h4().copyWith(color: stateMap['textColor']),
        //     ),
        //   ),
        // ),
        const SizedBox(
          height: 20,
        ),
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: context.cvColors().blackWhiteA8,
            shape: BoxShape.circle,
          ),
          // 与现货资产列表一致：SVG 和加载失败都走统一网络图，避免出现红叉
          child: _logo.isEmpty
              ? const SizedBox.shrink()
              : MSXJCNetWorkImage(
                  _logo,
                  isCircle: true,
                  fit: BoxFit.cover,
                  placeholderWidget: const SizedBox.shrink(),
                ),
        ),
        const SizedBox(
          height: 12,
        ),
        Text(
          stateMap['content'],
          style: context.h7().copyWith(color: context.cvColors().main),
        ),

        const SizedBox(
          height: 26,
        ),
        Container(
          color: context.cvColors().bgStrokeTertiaryLine,
          height: 1,
        ),
        const SizedBox(
          height: 20,
        ),
        getLineBgWidget(context,
            leftTitle: context.l10n().wallet_fiat_order_id,
            rightWidget: InkWell(
              onTap: () {
                Clipboard.setData(
                    ClipboardData(text: widget.spotOrderInfo?.orderId ?? ''));
                XCMToast.success(context.l10n().copy_success); //copy
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Image.asset(
                  //   context.asset(MsximageAsset.assetWebpMsxSpotCopyIcon),
                  //   width: 18,
                  //   height: 18,
                  // ),
                  SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxUserCopyIcon),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textThird,
                        BlendMode.srcATop,
                      )),
                  const SizedBox(
                    width: 4,
                  ),
                  Text(
                    widget.spotOrderInfo?.orderId ??
                        widget.spotOrderInfo?.id ??
                        '',
                    style: context.cvColors().textFirst.s14W500,
                  )
                ],
              ),
            )),
        const SizedBox(
          height: 10,
        ),
        getLineBgWidget(context,
            leftTitle: context.l10n().jc_type,
            rightWidget: Text(side,
                style: context.cvColors().textFirst.s14W500.copyWith(
                    color: widget.spotOrderInfo?.side == MSXSpotTradeSide.buy
                        ? context.cvColors().positive
                        : context.cvColors().negative))),
        const SizedBox(
          height: 10,
        ),
        Visibility(
            visible: _isMarketOrLimit(),
            child: Column(
              children: [
                getLineBgWidget(context,
                    leftTitle: context.l10n().spot_avg_price,
                    rightWidget: Row(
                      children: [
                        Text(
                          '${widget.spotOrderInfo?.avgPrice == null || widget.spotOrderInfo?.avgPrice?.toDouble() == 0 ? '--' : widget.spotOrderInfo?.avgPrice?.toDecimalString()}',
                          style: context.cvColors().textFirst.s14W500,
                        ),
                        Text(
                            '/${widget.spotOrderInfo?.type == MSXSpotDoOrderModel.market ? context.l10n().market_price : '${widget.spotOrderInfo?.price?.toDecimalString()}'}',
                            style: context.cvColors().textSecond.s14W500),
                      ],
                    )),
                const SizedBox(
                  height: 10,
                ),
              ],
            )),
        Visibility(
            visible: !_isMarketOrLimit(),
            child: Column(
              children: [
                getLineBgWidget(context,
                    leftTitle: context.l10n().wallet_fiat_deposit_amount,
                    rightWidget: Text(
                        '${widget.spotOrderInfo?.quantity?.toDecimalString() ?? widget.spotOrderInfo?.quoteQty?.toDecimalString() ?? '--'} ${MSXCurrencyConfigRepository().getCurrencyConfig(currency: (widget.spotOrderInfo?.quantity != null ? symbolConfig?.baseCurrency : symbolConfig?.quoteCurrency) ?? '')?.displayName ?? ''}',
                        style: context.cvColors().textSecond.s14W500)),
                const SizedBox(
                  height: 10,
                ),
              ],
            )),
        Visibility(
            visible: widget.spotOrderInfo?.type == MSXSpotDoOrderModel.tracking,
            child: Column(
              children: [
                getLineBgWidget(context,
                    leftTitle: context.l10n().futures_callback_amplitude,
                    rightWidget: Text(
                        widget.spotOrderInfo?.priceDiff.isNotNullOrEmpty == true
                            ? '${widget.spotOrderInfo?.priceDiff?.toDecimalString()} ${symbolConfig?.quoteCurrency?.toUpperCase()}'
                            : '${widget.spotOrderInfo?.turnRate}',
                        style: context.cvColors().textSecond.s14W500)),
                const SizedBox(
                  height: 10,
                ),
              ],
            )),
        Visibility(
            visible: !_isMarketOrLimit(),
            child: Column(
              children: [
                getLineBgWidget(context,
                    leftTitle: context.l10n().jc_trigger_price,
                    rightWidget: Text(
                        widget.spotOrderInfo?.triggerPrice?.toDecimalString() ??
                            '--',
                        style: context.cvColors().textSecond.s14W500)),
                const SizedBox(
                  height: 10,
                ),
              ],
            )),
        Visibility(
            visible: widget.spotOrderInfo?.type == MSXSpotDoOrderModel.profitLoss,
            child: getLineBgWidget(context,
                leftTitle: context.l10n().jc_order_price,
                rightWidget: Text(
                    widget.spotOrderInfo?.price?.toDecimalString() ?? '--',
                    style: context.cvColors().textSecond.s14W500))),
        Visibility(
            visible: widget.spotOrderInfo?.type == MSXSpotDoOrderModel.tracking,
            child: getLineBgWidget(context,
                leftTitle: context.l10n().futures_activate_price,
                rightWidget: Text(
                    widget.spotOrderInfo?.activePrice.isNotNullOrEmpty == true
                        ? '${context.l10n().last_price}${(widget.spotOrderInfo?.activePrice ?? '0').toDouble() < (widget.spotOrderInfo?.currentPrice ?? '0').toDouble() ? '<=' : '>='}${widget.spotOrderInfo?.activePrice?.toDecimalString(minDigits: symbolConfig?.pricePrecision ?? 18, scale: symbolConfig?.pricePrecision ?? 18) ?? '--'}'
                        : '--',
                    style: context.cvColors().textSecond.s14W500))),
        Visibility(
            visible: _isMarketOrLimit(),
            child: Column(
              children: [
                getLineBgWidget(context,
                    leftTitle: context.l10n().futures_filled_amount,
                    rightWidget: Row(
                      children: [
                        Text(
                          widget.spotOrderInfo?.tradeBase?.toDecimalString() ??
                              '',
                          style: context.cvColors().textFirst.s14W500,
                        ),
                        Text(
                            '/${widget.spotOrderInfo?.origQty?.toDecimalString() ?? '--'}',
                            style: context.cvColors().textSecond.s14W500),
                      ],
                    )),
                const SizedBox(
                  height: 10,
                ),
              ],
            )),
        Visibility(
          visible: _isMarketOrLimit(),
          child: getLineBgWidget(context,
              leftTitle: context.l10n().spot_turnover_price,
              rightWidget: Row(
                children: [
                  Text(
                    widget.spotOrderInfo?.tradeQuote?.toDecimalString() ?? '',
                    style: context.cvColors().textFirst.s14W500,
                  ),
                  Text(
                      '/${widget.spotOrderInfo?.origQuoteQty?.toDecimalString() ?? '--'}',
                      style: context.cvColors().textSecond.s14W500),
                ],
              )),
        ),
        Container(
          height: 1,
          margin: const EdgeInsetsDirectional.all(20),
          color: context.cvColors().bgStrokeTertiaryLine,
        ),
        Visibility(
            visible: _isMarketOrLimit(),
            child: Column(
              children: [
                getLineBgWidget(context,
                    leftTitle: context.l10n().fee_softnote,
                    rightWidget: Row(
                      children: [
                        Text(
                          feeContent,
                          style: context.cvColors().textFirst.s14W500,
                        )
                      ],
                    )),
                const SizedBox(
                  height: 10,
                ),
              ],
            )),
        getLineBgWidget(context,
            leftTitle: _isMarketOrLimit()
                ? context.l10n().spot_create_order_time
                : context.l10n().futures_entrust_time,
            rightWidget: Row(
              children: [
                Text(
                  DateFormat('yyyy-MM-dd HH:mm:ss').format(
                      DateTime.fromMillisecondsSinceEpoch(_isMarketOrLimit()
                          ? widget.spotOrderInfo?.time ?? 0
                          : widget.spotOrderInfo?.createdTime ?? 0)),
                  style: context.cvColors().textFirst.s14W500,
                )
              ],
            )),
        const SizedBox(
          height: 10,
        ),
        Visibility(
          visible: widget.spotOrderInfo?.type != MSXSpotDoOrderModel.profitLoss,
          child: getLineBgWidget(context,
              leftTitle: widget.spotOrderInfo?.type == MSXSpotDoOrderModel.tracking
                  ? context.l10n().spot_update_time
                  : context.l10n().end_time,
              rightWidget: Row(
                children: [
                  Text(
                    widget.spotOrderInfo?.updatedTime == null
                        ? '--'
                        : DateFormat('yyyy-MM-dd HH:mm:ss').format(
                            DateTime.fromMillisecondsSinceEpoch(
                                widget.spotOrderInfo?.updatedTime ?? 0)),
                    style: context.cvColors().textFirst.s14W500,
                  )
                ],
              )),
        ),
        Visibility(
            visible: widget.spotOrderInfo?.type == MSXSpotDoOrderModel.profitLoss,
            child: getLineBgWidget(context,
                leftTitle: context.l10n().futures_reality_entrust_number,
                rightWidget: Text(
                  '${widget.spotOrderInfo?.isCanceledState() == true ? '--' : widget.spotOrderInfo?.quantity?.toDecimalString() ?? '--'} ${MSXCurrencyConfigRepository().getCurrencyConfig(currency: symbolConfig?.baseCurrency ?? '')?.displayName}',
                  style: context.cvColors().textFirst.s14W500,
                ))),
        Visibility(
          visible: _isMarketOrLimit(),
          child: Column(
            children: [
              // Container(
              //   height: 1,
              //   margin: const EdgeInsets.only(top: 26),
              //   color: context.cvColors().bgStrokeTertiaryLine,
              // ),
              Container(
                margin: const EdgeInsets.only(top: 16, left: 20, right: 20),
                alignment: Alignment.centerLeft,
                child: Text(
                  context.l10n().spot_traded_details,
                  style: context.cvColors().textFirst.s16W500,
                ),
              )
            ],
          ),
        )
      ],
    );
  }

  // 页面进入和刷新时加载图标；共用仓库保留 RWA version，重复可见事件不并发请求。
  // 即使成交记录请求失败或订单不支持成交列表，图标也能独立返回并刷新。
  Future<void> _loadHeaderLogo() async {
    if (_isLoadingLogo) return;
    _isLoadingLogo = true;
    try {
      final symbol = widget.spotOrderInfo?.symbol ?? '';
      final config = MSXSpotMarketConfigRepository.forProduct(widget.product)
          .peekSpotMarketConfig(symbol: symbol);
      final logo = await loadHistoryOrderLogo(
        product: widget.product,
        baseCurrency: config?.baseCurrency ?? symbol.split('_').first,
        loadRwaCurrencies: _walletRepository.getRwaCurrencies,
        loadSpotCurrency: (currency) async {
          final currencies = await MSXCurrencyConfigRepository()
              .asynGetAllCurrencyConfig();
          return currencies?.firstWhereOrNull(
              (config) => config.currency?.toLowerCase() == currency);
        },
      );
      if (!mounted) return;
      setState(() => _logo = logo);
    } catch (error) {
      logger.w('History order logo load failed: '
          'product=${widget.product.name}, errorType=${error.runtimeType}');
    } finally {
      _isLoadingLogo = false;
    }
  }

  Future<void> _getData({bool isRefresh = false}) async {
    if (isRefresh) _loadHeaderLogo();
    if (!_isMarketOrLimit() || _isLoadingDeals) {
      return;
    }
    _isLoadingDeals = true;
    try {
      final value = await _spotTradeRepository.getHistoryDeal(
            bizType: widget.bizType,
            fromId: isRefresh || listData.isEmpty ? null : listData.last.orderId,
            orderId: widget.spotOrderInfo?.orderId,
            screenData: MSXScreenData(
              hasSelectSymbol:
                  MSXSpotMarketConfig(symbol: widget.spotOrderInfo?.symbol),
            ));
      if (!mounted) return;
      final hasNext = value?.hasNext == true;
      // 页面重新可见时会刷新第一页；必须替换旧列表，只有翻页才追加。
      setState(() {
        isLoading = false;
        listData = mergeHistoryDealPage(
          listData,
          value?.items,
          isRefresh: isRefresh,
        );
      });
      if (!hasNext) {
        refreshController.loadNoData();
      } else {
        refreshController.loadComplete();
      }
      refreshController.refreshCompleted(resetFooterState: hasNext);
    } catch (_) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        refreshController.refreshFailed();
        refreshController.loadComplete();
        refreshController.refreshCompleted();
      }
    } finally {
      _isLoadingDeals = false;
    }
  }

  Widget getLineBgWidget(BuildContext context,
      {required String leftTitle, required Widget rightWidget}) {
    return Container(
      padding: const EdgeInsets.all(4),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      // decoration:
      //     BoxDecoration(border: Border.all(color: context.cvColors().bgIconBg)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            leftTitle,
            style: context.cvColors().textSecond.s14W500,
          ),
          rightWidget
        ],
      ),
    );
  }

  //获取状态文字颜色，背景颜色以及状态文案
  Map<String, dynamic> _getOrderStateColor(BuildContext context,
      {MSXOrderStatus? state,
      String? executedQty,
      MSXSpotDoOrderModel? type,
      String? activeState}) {
    String content = '';
    Color textColor = context.cvColors().main;
    Color bgColor = context.cvColors().mainA10;
    switch (state) {
      case MSXOrderStatus.partiallyFilled:
        content = context.l10n().spot_partially_filled;
        textColor = context.cvColors().main;
        bgColor = context.cvColors().mainA10;
        break;
      case MSXOrderStatus.filled:
        content = context.l10n().spot_full_trade;
        textColor = context.cvColors().green;
        bgColor = context.cvColors().greenA10;
        break;
      case MSXOrderStatus.canceled:
      case MSXOrderStatus.rejected:
        if (type == MSXSpotDoOrderModel.profitLoss ||
            type == MSXSpotDoOrderModel.tracking) {
          content = context.l10n().spot_canceled;
          textColor = context.cvColors().textSecond;
          bgColor = context.cvColors().bgStrokePrimaryLine;
        } else {
          if ((executedQty ?? '0').toDouble() > 0) {
            content = context.l10n().spot_partially_filled;
            textColor = context.cvColors().main;
            bgColor = context.cvColors().mainA10;
          } else {
            content = context.l10n().spot_canceled;
            textColor = context.cvColors().textSecond;
            bgColor = context.cvColors().bgStrokePrimaryLine;
          }
        }
        break;
      case MSXOrderStatus.expired:
        if (type == MSXSpotDoOrderModel.profitLoss ||
            type == MSXSpotDoOrderModel.tracking) {
          content = context.l10n().welfare_center_coupon_status_expire;
          textColor = context.cvColors().red;
          bgColor = context.cvColors().redA10;
        } else {
          if ((executedQty ?? '0').toDouble() > 0) {
            content = context.l10n().spot_partially_filled;
            textColor = context.cvColors().main;
            bgColor = context.cvColors().mainA10;
          } else {
            content = context.l10n().welfare_center_coupon_status_expire;
            textColor = context.cvColors().red;
            bgColor = context.cvColors().redA10;
          }
        }
        break;
      case MSXOrderStatus.triggered:
        content = context.l10n().triggered;
        textColor = context.cvColors().green;
        bgColor = context.cvColors().greenA10;
        break;
      case MSXOrderStatus.news:
        if (type == MSXSpotDoOrderModel.tracking && activeState == 'INACTIVE') {
          content = context.l10n().welfare_center_coupon_status_init;
        } else {
          content = context.l10n().to_be_triggered;
        }
        textColor = context.cvColors().main;
        bgColor = context.cvColors().mainA10;
        break;
      default:
        content = context.l10n().spot_canceled;
        textColor = context.cvColors().textSecond;
        bgColor = context.cvColors().bgStrokePrimaryLine;
    }
    var map = <String, dynamic>{};
    map['content'] = content;
    map['textColor'] = textColor;
    map['bgColor'] = bgColor;
    return map;
  }

  bool _isMarketOrLimit() {
    return widget.spotOrderInfo?.type == MSXSpotDoOrderModel.limit ||
        widget.spotOrderInfo?.type == MSXSpotDoOrderModel.market;
  }
}
