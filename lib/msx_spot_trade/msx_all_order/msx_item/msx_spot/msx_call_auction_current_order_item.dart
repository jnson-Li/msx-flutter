import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

/// 集合竞价当前委托单的条目item组件
class MSXCallAuctionCurrentOrderItem extends StatelessWidget {
  const MSXCallAuctionCurrentOrderItem({
    super.key,
    this.spotOrderInfo,
    required this.cancelTap,
  });

  final MSXSpotOrderInfo? spotOrderInfo;

  //撤单的点击
  final ValueChanged<String?> cancelTap;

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

    MSXSpotMarketConfig? config = MSXSpotMarketConfigRepository()
        .getSpotMarketConfig(symbol: spotOrderInfo?.symbol ?? '');
    var itemSymbol = config?.displayName ?? '';

    /// 订单是否可取消
    bool isListingAllowCancel = _shouldAllowCancel(config);

    return Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    color: context.cvColors().borderGutter, width: 1))),
        child: Stack(
          children: [
            Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      child: Text(
                        itemSymbol,
                        style: context.cvColors().textFirst.s14W600,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () {
                        if (!isListingAllowCancel) {
                          return;
                        }
                        // 撤单
                        cancelTap(spotOrderInfo?.orderId);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 2, horizontal: 8),
                        decoration: BoxDecoration(
                          color: isListingAllowCancel
                              ? context.cvColors().bgSecond
                              : context.cvColors().bgDisable,
                          borderRadius:
                              const BorderRadius.all(Radius.circular(4)),
                        ),
                        height: 24,
                        alignment: Alignment.center,
                        child: Text(
                          isListingAllowCancel
                              ? context.l10n().spot_cancel_order  //撤单
                              : context.l10n().trade_listing_wait_open,  //等待开盘
                          style: context
                              .cvColors()
                              .textFirst
                              .s12W400
                              .copyWith(
                                  color: isListingAllowCancel
                                      ? context.cvColors().textFirst
                                      : context.cvColors().textDisable),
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
                              spotOrderInfo?.time ?? 0)),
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
                          spotOrderInfo?.executedQty?.toDecimalString() ?? '--',
                          style: context.cvColors().textFirst.s14W400,
                        ),
                        Text(
                          ' / ${spotOrderInfo?.origQty?.toDecimalString() ?? '--'}',
                          style: context.cvColors().textFirst.s14W400,
                        )
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // 价格
                Row(
                  children: [
                    Text(
                      context.l10n().price,
                      style: context.cvColors().textThird.s14W400,
                    ),
                    const Spacer(),
                    Text(
                      spotOrderInfo?.price?.toDecimalString() ?? '--',
                      style: context.cvColors().textFirst.s14W400,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ));
  }

  /// 判断是否允许撤单
  /// 倒计时结束时不可撤单，时间为10分钟之内且allowCancel为false时也不可撤单
  bool _shouldAllowCancel(MSXSpotMarketConfig? config) {
    if (config == null) return true;
    
    final currentTime = DateTime.now().millisecondsSinceEpoch;
    final listingEndTime = config.listingEndTime ?? 0;

    final timeUntilOpen = listingEndTime - currentTime;

    if (timeUntilOpen <= 0) {
      return false;
    }

    // 距离结束时间超过10分钟(600000毫秒) 且允许撤单时显示"Cancel Order"按钮
    return timeUntilOpen > 600000 || (config.listingAllowCancel == 1);
  }
}
