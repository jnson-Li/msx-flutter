import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_pair_labels.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_spot_trade/msx_btc_sn/msx_nft_utils.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_widgets/msx_order_price_edit.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

///当前委托单的条目item组件
class MSXCurrentOrderItem extends StatelessWidget {
  const MSXCurrentOrderItem(
      {super.key,
      this.spotOrderInfo,
      this.product = MSXSpotProduct.spot,
      this.symbolTap,
        required this.bizType,
      required this.cancelTap,
      required this.modifyTap,
      required this.orderType});

  final MSXBizType bizType;
  final MSXSpotProduct product;

  final MSXSpotOrderInfo? spotOrderInfo;

  final MSXSpotDoOrderModel orderType;

  //symbol的点击：交易页面触发，订单页面不触发
  final ValueChanged<String?>? symbolTap;

  //撤单的点击
  final ValueChanged<String?> cancelTap;

  //修改的点击
  final ValueChanged<MSXSpotOrderInfo?> modifyTap;

  final double _textHeight = 16;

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
    MSXSpotMarketConfig? config;
    var itemSymbol = '';
    if (bizType == MSXBizType.stock) {
      config = stocksDataController.getStockSymbol(spotOrderInfo?.symbol ?? '');
      var displayName = spotOrderInfo?.displayName ?? '';
      if (displayName.isEmpty) {
        displayName = config?.displayNameFirst ?? '--';
      }
      itemSymbol = displayName;
    } else {
      // RWA 与普通现货分别读本栏交易对配置，配置未到时使用订单 symbol 兜底。
      config = MSXSpotMarketConfigRepository.forProduct(product)
          .peekSpotMarketConfig(symbol: spotOrderInfo?.symbol ?? '');
      itemSymbol = MSXSpotPairLabels(config: config,
          symbol: spotOrderInfo?.symbol, displayName: spotOrderInfo?.displayName).pair;
    }

    bool showModifyBtn = config?.type == MSXSymbolType.normal.value;

    Decimal? amountLeft = Decimal.zero;
    Decimal amountRight = Decimal.zero;
    String amountLeftStr = '';
    String amountRightStr = '';
    String countStr = '';
    if (bizType == MSXBizType.stock) {
      amountLeft = spotOrderInfo?.tradeBase?.decimal;
      amountRight = spotOrderInfo?.origQty?.decimal ?? Decimal.zero;

      // 成交数量：tradeBase / 委托数量：origQty，委托金额：origQuoteQty，
      amountLeftStr = spotOrderInfo?.tradeBase?.toDecimalString() ??
          '--';
      amountRightStr = ' / ${spotOrderInfo?.origQty?.toDecimalString() ?? '--'}';

    } else {
      amountLeft = spotOrderInfo?.executedQty?.decimal;
      amountRight = spotOrderInfo?.origQty?.decimal ?? Decimal.zero;
      amountLeftStr = spotOrderInfo?.executedQty?.toDecimalString() ??
          '--';
      amountRightStr = ' / ${spotOrderInfo?.origQty?.toDecimalString() ?? '--'}';
    }

    double p = 0;
    int max = 30;
    Decimal percent = Decimal.zero;
    if (amountLeft != null && amountRight > Decimal.zero) {
      percent =
          (amountLeft / amountRight).toDecimal(scaleOnInfinitePrecision: 4);
      p = (Decimal.fromInt(max) * percent).toDouble();
    }

    String price = '';
    if (spotOrderInfo?.type == MSXSpotDoOrderModel.market) {
      price = context.l10n().futures_trigger_market_price;
    } else {
      price = spotOrderInfo?.price?.toDecimalString() ?? '--';
    }

    var showPresent = true;
    // todo: zoe 0929此版本先屏蔽股票进度条
    if (bizType == MSXBizType.stock) {
      showPresent = false;
    }

    return Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    color: context.cvColors().divideSecondLine, width: 0.6))),
        child: Column(
          children: [
            InkWell(
              onTap: () {
                symbolTap?.call(orderType == MSXSpotDoOrderModel.market
                    ? spotOrderInfo?.symbol
                    : spotOrderInfo?.symbol);
              },
              child: Column(
                children: [
                  // 交易对与成交进度：左侧交易对，右侧只保留进度条，撤单改到底部全宽按钮
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                // 股票名称
                                itemSymbol,
                                maxLines: 2,
                                style: context.cvColors().textFirst.s14W600,
                              ),
                            ),
                            if (bizType == MSXBizType.stock)
                              Row(children: [
                                const SizedBox(
                                  width: 2,
                                ),
                                Text( // 股票代码+类型
                                  '${config?.baseCurrency?.toUpperCase() ?? ''}.${config?.market?.toUpperCase()}',
                                  style: context.cvColors().textThird.s12W400,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              ],),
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
                      Visibility(
                          visible: showPresent,
                          child:
                      Row(
                        children: [
                          const SizedBox(
                            width: 12,
                          ),
                          Container(
                            child: Column(
                              children: [
                                Text(
                                  '${(percent * Decimal.fromInt(100)).toString().toPercentsString(scale: 2)}%',
                                  style: context.cvColors().textFirst.s10W400,
                                ),
                                Row(
                                  children: [
                                    Container(
                                      width: p,
                                      height: 2,
                                      decoration: BoxDecoration(
                                        borderRadius: const BorderRadius.all(
                                            Radius.circular(5)),
                                        color: context.cvColors().main,
                                      ),
                                    ),
                                    Container(
                                      width: max - p,
                                      height: 2,
                                      decoration: BoxDecoration(
                                        borderRadius: const BorderRadius.all(
                                            Radius.circular(5)),
                                        color: context.cvColors().borderStrong,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      )),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // 限价/买入
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        alignment: Alignment.center,
                        child: Text(
                          side,
                          style: sideColor.s10W500,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Spacer(),
                      Text(
                        DateFormat('yyyy/MM/dd HH:mm:ss').format(
                            DateTime.fromMillisecondsSinceEpoch(
                                orderType == MSXSpotDoOrderModel.market
                                    ? spotOrderInfo?.time ?? 0
                                    : spotOrderInfo?.createdTime ?? 0)),
                        style: context.cvColors().textThird.s12W400,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // 成交数量/数量
                  Row(
                    children: [
                      Text(
                        "${context.l10n().transaction_quantity}/${context.l10n().count}",
                        style: context.cvColors().textThird.s14W400,
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Text(
                            amountLeftStr,
                            style: context.cvColors().textFirst.s14W400,
                          ),
                          Text(
                            amountRightStr,
                            style: context.cvColors().textFirst.s14W400,
                          )
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // 价格：币币及 RWA 共用数字和编辑图标的点击区域，保持原有样式及改单条件。
                  Row(
                    children: [
                      Text(
                        context.l10n().price,
                        style: context.cvColors().textThird.s14W400,
                      ),
                      const Spacer(),
                      MSXOrderPriceEdit(
                        onTap: showModifyBtn
                            ? () => modifyTap(spotOrderInfo)
                            : null,
                        price: Text(
                          price,
                          style: context.cvColors().textFirst.s14W400,
                        ),
                        editIcon: Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: SvgPicture.asset(
                            ImagesIconAsset.assetSvgEditSimpleLine,
                            width: 12,
                            height: 12,
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textThird, BlendMode.srcIn),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // 底部撤单：全宽 36 高圆角按钮，避免与右上进度条抢位置
            InkWell(
              onTap: () {
                cancelTap(orderType == MSXSpotDoOrderModel.market
                    ? spotOrderInfo?.orderId
                    : spotOrderInfo?.id);
              },
              borderRadius: BorderRadius.circular(100),
              child: Container(
                height: 36,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.cvColors().btnSoft,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  context.l10n().spot_cancel_order,
                  style: context.cvColors().textFirst.s14W500,
                ),
              ),
            ),
          ],
        ));
  }
}
