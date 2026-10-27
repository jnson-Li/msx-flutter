import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';

///当前委托单的条目item组件
class MSXOnChainCurrentOrderItem extends StatelessWidget {
  const MSXOnChainCurrentOrderItem({
    super.key,
    this.onChainOrderModel,
    this.symbolTap,
  });

  final MSXOnChainOrderModel? onChainOrderModel;
  // final String? chainCoinSymbol;

  /// symbol的点击，切换当前交易页面代币
  final VoidCallback? symbolTap;

  // //撤单的点击
  // final ValueChanged<String?> cancelTap;

  //修改的点击
  // final ValueChanged<MSXSpotOrderInfo?> modifyTap;

  final double _textHeight = 16;

  @override
  Widget build(BuildContext context) {
    return Stack(// 0.5底部边距有时候不显示，解决像素对齐问题，将边框单独作为一个组件
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: symbolTap,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    MSXOnChainSymbolAvatarWidget(
                      name: onChainOrderModel?.baseSymbol ?? '',
                      chainName: onChainOrderModel?.quotaSymbol ?? '',
                      symbolImage: onChainOrderModel?.baseSymbolIcon,
                      chainImage: onChainOrderModel?.chainIconUrl,
                      height: 30,
                      width: 30,
                      chainWidth: 14,
                      chainHeight: 14,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      onChainOrderModel?.baseSymbol ?? '',
                      style: context.font16().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: MSXFontWeightXT.medium,
                          ),
                      strutStyle: const StrutStyle(forceStrutHeight: true),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      onChainOrderModel?.direction == 1
                          ? context.l10n().flutter_buy
                          : context.l10n().flutter_sell,
                      style: context.font11().copyWith(
                          color: onChainOrderModel?.direction == 1
                              ? context.cvColors().positive
                              : context.cvColors().negative),
                      strutStyle: const StrutStyle(forceStrutHeight: true),
                    ),
                    const Spacer(),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.cvColors().textFirst,
                        borderRadius: const BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                    const SizedBox(
                      width: 4,
                    ),
                    Text(
                      onChainOrderModel?.getStatusStr(context) ?? '',
                      style: context.font11().copyWith(
                          color: context.cvColors().textFirst),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    '${context.l10n().on_chain_trade_price}(USDT)',
                    style: context.font13().copyWith(
                        // color: spotOrderInfo?.side == MSXSpotTradeSide.buy
                        //     ? context.cvColors().positive
                        //     : context.cvColors().negative,
                        color: context.cvColors().textSecond),
                  ),
                  // const SizedBox(width: 12),
                  const Spacer(),
                  Text(
                    context.l10n().market_price,
                    style: context.font13().medium().copyWith(
                        color: context.cvColors().textFirst),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // 成交数量/数量
              Row(
                children: [
                  Text(
                    '${context.l10n().count}(${onChainOrderModel?.baseSymbol})',
                    style: context.font14().copyWith(
                        fontWeight: MSXFontWeightXT.regular,
                        color: context.cvColors().textSecond),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Text(
                        onChainOrderModel?.tokenQuantity?.onChainQuantityFormat(showK: false) ?? '--',
                        style: context.font13().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                      )
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // 价格
              Row(
                children: [
                  Text(
                    '${context.l10n().amount}(${onChainOrderModel?.quotaSymbol ?? ''})',
                    style: context.font13().copyWith(
                          color: context.cvColors().textSecond,
                          // height: 1,
                        ),
                  ),
                  const Spacer(),
                  Text(
                    onChainOrderModel?.orderAmount?.onChainQuantityFormat(showK: false) ?? '--',
                    style: context.font13().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium,
                        ),
                  ),
                ],
              ),

              // SizedBox(
              //   height: 12,
              // ),
              // Row(
              //   children: [
              //     Expanded(
              //         child: MSXCommonButton(
              //       context.l10n().futures_modify,
              //       height: 32,
              //       enable: false,
              //       disableBackgroundColor: context.cvColors().bgSecond,
              //       disableTextColor: context.cvColors().buttonDisabledColor,
              //     )),
              //     SizedBox(
              //       width: 12,
              //     ),
              //     Expanded(
              //         child: MSXCommonButton(
              //       context.l10n().spot_cancel_order,
              //       height: 32,
              //       enable: false,
              //       disableBackgroundColor: context.cvColors().bgSecond,
              //       disableTextColor: context.cvColors().buttonDisabledColor,
              //     ))
              //   ],
              // )
            ],
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: MSXCommonDividerLine(),
        ),
      ],
    );
  }
}
