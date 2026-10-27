import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/generated/jc_assets.dart';

///历史委托的条目item组件
class MSXHistoryOrderItem extends StatelessWidget {
  const MSXHistoryOrderItem(
      {super.key,
      this.product = MSXSpotProduct.spot,
        this.spotOrderInfo,
        required this.bizType,
        required this.itemTap});

  final MSXSpotProduct product;

  /// 历史记录按产品读取缓存，避免 RWA 名称回退为原始 symbol；build 不发请求。
  MSXSpotMarketConfigRepository get marketConfigRepository =>
      MSXSpotMarketConfigRepository.forProduct(product);

  final MSXBizType bizType;
  final MSXSpotOrderInfo? spotOrderInfo;

  final VoidCallback itemTap;

  @override
  Widget build(BuildContext context) {
    String side = '';
    Color sideColor;
    String orderTypeString = '';

    if (spotOrderInfo?.type == MSXSpotDoOrderModel.limit) {
      orderTypeString = context.l10n().jc_limit_price;
    } else {
      orderTypeString = context.l10n().market_price;
    }
    if (spotOrderInfo?.side == MSXSpotTradeSide.buy) {
      side = context.l10n().flutter_buy;
      sideColor = context.cvColors().positive;
    } else {
      side = context.l10n().flutter_sell;
      sideColor = context.cvColors().negative;
    }

    var config = marketConfigRepository
        .peekSpotMarketConfig(symbol: spotOrderInfo?.symbol ?? '');

    String? executedQty;
    if (bizType == MSXBizType.stock) {
      executedQty = spotOrderInfo?.tradeBase;
    } else {
      executedQty = spotOrderInfo?.executedQty;
    }

    var stateMap = _getOrderStateColor(context,
        state: MSXOrderStatus.fromString(spotOrderInfo?.state),
        executedQty: executedQty,
        activeState: spotOrderInfo?.activeState,
        type: spotOrderInfo?.type);

    bool isMarket = spotOrderInfo?.type == MSXSpotDoOrderModel.market;

    String amountLastContent = ' / --';
    if (spotOrderInfo?.origQty == null) {
      amountLastContent = ' / --';
    } else {
      amountLastContent = ' / ${spotOrderInfo?.origQty?.toDecimalString()}';
    }

    String displayName = '';
    String stockBaseCurrency = '';
    if (bizType == MSXBizType.stock) {
      displayName = spotOrderInfo?.displayName ?? '';
      var stockConfig = stocksDataController.getStockSymbol(spotOrderInfo?.symbol ?? '');
      stockBaseCurrency = '${stockConfig?.baseCurrency?.toUpperCase() ?? ''}.${stockConfig?.market?.toUpperCase()}';
    } else {
      displayName = config?.displayName ??
          spotOrderInfo?.symbol?.toUpperCase() ??
          '';
    }

    String price = '';
    if (isMarket) {
      price = context.l10n().futures_trigger_market_price;
    } else {
      String priceLeft = spotOrderInfo?.avgPrice == null
          ? '--'
          : spotOrderInfo?.avgPrice?.toDecimalString() ??
          '';
      String priceRight = ' / ${isMarket ? '--' : spotOrderInfo?.price == null ? '--' : spotOrderInfo?.price?.toDecimalString() ?? ''}';
      price = spotOrderInfo?.price?.toDecimalString() ?? '--';
    }

    int? showTime = spotOrderInfo?.type == MSXSpotDoOrderModel.profitLoss ||
            spotOrderInfo?.type == MSXSpotDoOrderModel.tracking
        ? spotOrderInfo?.createdTime
        : spotOrderInfo?.time;
    return InkWell(
      onTap: () {
        //跳转详情页面
        if (bizType != MSXBizType.stock) {
          itemTap.call();
        }
      },
      child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(
                      color: context.cvColors().divideSecondLine, width: 0.6))),
          child: Column(
            children: [
              // 交易对：BTC/USDT
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child:
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          // 交易对：BTC/USDT or 股票名称
                          displayName,
                          maxLines: 2,
                          style: context.cvColors().textFirst.s14W600,
                        ),
                      ),
                      if (bizType == MSXBizType.stock)
                        Row(
                          children: [
                            const SizedBox(
                              width: 2,
                            ),
                            Text(
                              stockBaseCurrency,
                              style: context.cvColors().textThird.s12W400,
                            ),
                          ],
                        ),
                      const SizedBox(
                        width: 4,
                      ),
                      SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                            noDark: true),
                        width: 16,
                        height: 16,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textThird, BlendMode.srcIn),
                      ),
                    ],
                  ),
                  ),

                ],
              ),
              const SizedBox(
                height: 8,
              ),
              // 限价/买入
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    alignment: Alignment.center,
                    child: Text(
                      orderTypeString,
                      textAlign: TextAlign.left,
                      style: context.cvColors().textFirst.s10W500,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: sideColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    margin: const EdgeInsets.only(left: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    alignment: Alignment.center,
                    child: Text(
                      side,
                      style: sideColor.s10W500,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    DateFormat('yyyy-MM-dd HH:mm:ss').format(
                        DateTime.fromMillisecondsSinceEpoch(showTime ?? 0)),
                    style: context.cvColors().textThird.s12W400,
                  ),
                ],
              ),
              const SizedBox(
                height: 14,
              ),
              // 成交数量/数量
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().transaction_quantity +
                        "/" +
                        context.l10n().count,
                    style: context.cvColors().textThird.s14W400,
                  ),
                  _isMarketOrLimit(spotOrderInfo?.type)
                      ? Row(
                          children: [
                            Text(
                              spotOrderInfo?.tradeBase
                                          ?.toDecimalString() ??
                                      '--',
                              style: context
                                  .cvColors()
                                  .textFirst.s14W400,
                            ),
                            Text(
                              amountLastContent,
                              style: context
                                  .cvColors()
                                  .textFirst.s14W400,
                            ),
                          ],
                        )
                      : Text(
                          '${spotOrderInfo?.quantity?.toDecimalString() ?? spotOrderInfo?.quoteQty?.toDecimalString() ?? '--'} ${MSXCurrencyConfigRepository().getCurrencyConfig(currency: (spotOrderInfo?.quantity != null ? config?.baseCurrency : config?.quoteCurrency) ?? '')?.displayName ?? ''}',
                          style: context
                              .cvColors()
                              .textFirst.s14W400)
                ],
              ),
              const SizedBox(
                height: 8,
              ),
              // 成交均价
              Visibility(
                  visible: spotOrderInfo?.type == MSXSpotDoOrderModel.market ||
                      spotOrderInfo?.type == MSXSpotDoOrderModel.limit,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n().price,
                        style: context.cvColors().textThird.s14W400,
                      ),
                      Row(
                        children: [
                          Text(
                            spotOrderInfo?.avgPrice == null
                                ? '--'
                                : spotOrderInfo?.avgPrice?.toDecimalString() ??
                                    '',
                            style: context.cvColors().textFirst.s14W400,
                          ),
                          Text(
                            ' / ${isMarket ? context.l10n().futures_trigger_market_price : spotOrderInfo?.price == null ? '--' : spotOrderInfo?.price?.toDecimalString() ?? ''}',
                            style: context.cvColors().textFirst.s14W400,
                          ),
                        ],
                      )
                    ],
                  )),
              // 价格
              Visibility(
                  visible: spotOrderInfo?.type == MSXSpotDoOrderModel.profitLoss,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.l10n().jc_order_price,
                            style: context.cvColors().textThird.s14W400,
                          ),
                          Text(spotOrderInfo?.price?.toDecimalString() ?? '--',
                              style: context.cvColors().textFirst.s14W400)
                        ],
                      ),
                    ],
                  )),
              const SizedBox(
                height: 8,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().status,
                    style: context.cvColors().textThird.s14W400,
                  ),
                  Text(
                    stateMap['content'],
                    style: (stateMap['textColor'] as Color).s14W400,
                  )
                ],
              )
            ],
          )),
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
      case MSXOrderStatus.newError: // 报单失败
        content = context.l10n().spot_new_error;
        textColor = context.cvColors().textError;
        bgColor = context.cvColors().mainA10;
        break;
      case MSXOrderStatus.pendingCancel: // 撤单中
        content = context.l10n().spot_pending_cancel;
        textColor = context.cvColors().textWarning;
        bgColor = context.cvColors().mainA10;
        break;
      case MSXOrderStatus.canceled:
      case MSXOrderStatus.rejected:
        if (type == MSXSpotDoOrderModel.profitLoss ||
            type == MSXSpotDoOrderModel.tracking) {
          content = context.l10n().spot_canceled;
          textColor = context.cvColors().textDisable;
          bgColor = context.cvColors().bgStrokePrimaryLine;
        } else {
          if ((executedQty ?? '0').toDouble() > 0) {
            if (bizType == MSXBizType.stock) {
              content = context.l10n().spot_partially_filled;
              textColor = context.cvColors().green;
              bgColor = context.cvColors().greenA10;
            } else {
              content = context.l10n().spot_partially_filled;
              textColor = context.cvColors().main;
              bgColor = context.cvColors().mainA10;
            }
          } else {
            content = context.l10n().spot_canceled;
            textColor = context.cvColors().textDisable;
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
        textColor = context.cvColors().textDisable;
        bgColor = context.cvColors().bgStrokePrimaryLine;
    }
    var map = <String, dynamic>{};
    map['content'] = content;
    map['textColor'] = textColor;
    map['bgColor'] = bgColor;
    return map;
  }

  bool _isMarketOrLimit(MSXSpotDoOrderModel? type) {
    return type == MSXSpotDoOrderModel.limit || type == MSXSpotDoOrderModel.market;
  }
}
