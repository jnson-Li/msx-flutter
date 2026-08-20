import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_apis/msx_config/msx_stocks_market_config_repository.dart';
import 'package:msx/msx_spot_trade/msx_btc_sn/msx_nft_utils.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';

///当前委托单的条目item组件
class MSXStockCurrentOrderItem extends StatelessWidget {
  const MSXStockCurrentOrderItem({
    super.key,
    this.spotOrderInfo,
    this.symbolTap,
    this.showArrow = true,
    required this.cancelTap,
    required this.orderType,
  });

  final MSXSpotOrderInfo? spotOrderInfo;

  final MSXSpotDoOrderModel orderType;

  //symbol的点击：交易页面触发，订单页面不触发
  final ValueChanged<String?>? symbolTap;

  //撤单的点击
  final ValueChanged<String?> cancelTap;

  final double _textHeight = 16;
  final bool showArrow;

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
    var config = stocksDataController.getStockSymbol(spotOrderInfo?.symbol ?? '');
    String currencyName = config?.displayNameFirst ?? '';

    var itemSymbol = spotOrderInfo?.displayName ?? '';
    if (itemSymbol.isEmpty) {
      itemSymbol = config?.displayNameFirst ?? '--';
    }

    bool showModifyBtn = config?.type == MSXSymbolType.normal.value;

    // 成交数量/数量
    // 成交数量：tradeBase / 委托数量：origQty，委托金额：origQuoteQty，
    final amountLeft = spotOrderInfo?.tradeBase?.decimal;
    final amountRight = spotOrderInfo?.origQty?.decimal ?? Decimal.zero;
    double p = 0;
    int max = 30;
    Decimal percent = Decimal.zero;
    if (amountLeft != null && amountRight > Decimal.zero) {
      percent =
          (amountLeft / amountRight).toDecimal(scaleOnInfinitePrecision: 4);
      p = (Decimal.fromInt(max) * percent).toDouble();
    }

    // 成交数量/数量
    // 委托数量：origQty，委托金额：origQuoteQty，成交数量：tradeBase
    String dealCount = spotOrderInfo?.tradeBase?.toDecimalString() ?? '--';
    String allCount = spotOrderInfo?.origQty?.toDecimalString() ?? '--';
    String countStr = "$dealCount / $allCount";


    // 价格
    String price = '';
    if (spotOrderInfo?.type == MSXSpotDoOrderModel.market) {
      price = context.l10n().futures_trigger_market_price;
    } else {
      price = spotOrderInfo?.price?.toDecimalString() ?? '--';
    }

    return Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    color: context.cvColors().borderGutter, width: 1))),
        child: Stack(
          children: [
            InkWell(
              onTap: () {
                symbolTap?.call(spotOrderInfo?.symbol);
              },
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              // 股票名称
                              itemSymbol,
                              maxLines: 2,
                              style: context.cvColors().textFirst.s14W600,
                            ),
                          ),
                          const SizedBox(
                            width: 2,
                          ),
                          Text(
                            // 股票代码+类型
                            '${config?.baseCurrency?.toUpperCase() ?? ''}.${config?.market?.toUpperCase()}',
                            style: context.cvColors().textThird.s12W400,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(
                            width: 4,
                          ),
                          if (showArrow)
                            SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                                  noDark: true),
                              width: 16,
                              height: 16,
                              colorFilter: ColorFilter.mode(
                                  context.cvColors().textThird, BlendMode.srcIn),
                            ),
                        ],
                      )),
                      // todo: zoe 0929本版本先隐藏股票进度
                      // const SizedBox(
                      //   width: 12,
                      // ),
                      // Container(
                      //   child: Column(
                      //     children: [
                      //       Text(
                      //         // 成交比例
                      //         '${(percent * Decimal.fromInt(100)).toString().toPercentsString(scale: 2)}%',
                      //         style: context.cvColors().textFirst.s10W400,
                      //       ),
                      //       Row(
                      //         children: [
                      //           Container(
                      //             width: p,
                      //             height: 2,
                      //             decoration: BoxDecoration(
                      //               borderRadius: const BorderRadius.all(
                      //                   Radius.circular(5)),
                      //               color: context.cvColors().main,
                      //             ),
                      //           ),
                      //           Container(
                      //             width: max - p,
                      //             height: 2,
                      //             decoration: BoxDecoration(
                      //               borderRadius: const BorderRadius.all(
                      //                   Radius.circular(5)),
                      //               color: context.cvColors().borderStrong,
                      //             ),
                      //           ),
                      //         ],
                      //       ),
                      //     ],
                      //   ),
                      // ),
                      const SizedBox(
                        width: 12,
                      ),
                      InkWell(
                        onTap: () {
                          // 撤单
                          cancelTap(orderType == MSXSpotDoOrderModel.market
                              ? spotOrderInfo?.orderId
                              : spotOrderInfo?.id);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 2, horizontal: 8),
                          decoration: BoxDecoration(
                            color: context.cvColors().bgSecond,
                            borderRadius:
                                const BorderRadius.all(Radius.circular(4)),
                          ),
                          height: 24,
                          alignment: Alignment.center,
                          child: Text(
                            context.l10n().spot_cancel_order, //撤单
                            style: context.cvColors().textFirst.s12W400,
                          ),
                        ),
                      ),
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
                      Text(
                        countStr,
                        style: context.cvColors().textFirst.s14W400,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // 价格
                  Row(
                    children: [
                      Text(
                        context.l10n().price +
                            "(${config?.quoteCurrency?.toUpperCase() ?? ''})",
                        style: context.cvColors().textThird.s14W400,
                      ),
                      const Spacer(),
                      Text(
                        price,
                        style: context.cvColors().textFirst.s14W400,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ));
  }
}
