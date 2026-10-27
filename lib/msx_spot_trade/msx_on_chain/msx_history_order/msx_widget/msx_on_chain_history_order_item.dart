import 'package:flutter/services.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';

import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXOnChainHistoryOrderItem extends StatelessWidget {
  MSXOnChainHistoryOrderItem({required this.order, });

  MSXOnChainOrderModel order;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12,),
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            context.push(
              MSXRouterManifest.onChainKLineMainPage(
                symbol: order.baseSymbol ?? '',
                chain: order.chain?.toLowerCase() ?? '',
                address: order.baseAddress ?? '',
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      MSXOnChainSymbolAvatarWidget(
                        name: order.baseSymbol ?? '',
                        chainName: order.quotaSymbol ?? '',
                        symbolImage: order.baseSymbolIcon,
                        chainImage: order.chainIconUrl,
                        width: 22,
                        height: 22,
                        chainWidth: 11,
                        chainHeight: 11,
                      ),
                      const SizedBox(width: 8,),
                      Text(
                        order.baseSymbol ?? '',
                        style: context.font15().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                              color: context.cvColors().textFirst,
                            ),
                      ),
                    ],
                  ),
                  Text(
                    order.orderTimestamp == null ? '' : formatTime(order.orderTimestamp!),
                    style: context.font11().copyWith(
                      fontWeight: MSXFontWeightXT.w400,
                      color: context.cvColors().textSecond,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4,),
              Text(
                order.direction == 1
                    ? context.l10n().flutter_buy
                    : context.l10n().flutter_sell,
                style: context.font11().copyWith(
                    color: order.direction == 1
                        ? context.cvColors().positive
                        : context.cvColors().negative),
                strutStyle: const StrutStyle(forceStrutHeight: true),
              ),
              const SizedBox(height: 12,),
            ],
          ),
        ),
        _buildContent(context, context.l10n().jc_order_price, context.l10n().market_price),
        const SizedBox(height: 8,),
        _buildContent(context, context.l10n().count, order.tokenQuantity?.onChainQuantityFormat(showK: false) ?? '--'),
        const SizedBox(height: 8,),
        _buildContent(context, '${context.l10n().average_transaction_price}(USDT)', order.price?.onChainPriceFormat() ?? '--'),
        const SizedBox(height: 8,),
        _buildContent(context, '${context.l10n().on_chain_trade_order_amount}(${order.quotaSymbol})', order.orderAmount?.onChainQuantityFormat(showK: false) ?? '--'),
        const SizedBox(height: 8,),
        _buildContent(context, '${context.l10n().on_chain_trade_order_trading_fee}(${order.quotaSymbol})', order.tradingFee?.onChainQuantityFormat(showK: false) ?? '--'),
        const SizedBox(height: 8,),
        _buildTxHashContent(context, context.l10n().on_chain_trade_tx_hash, order.txHash ?? '--'),
        const SizedBox(height: 8,),
        _buildContent(context, context.l10n().on_chain_trade_order_status, order.getStatusStr(context) ?? '--'),
        const SizedBox(height: 12,),
      ],
    );
  }

  Widget _buildContent(BuildContext context, String label, String content) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.font13().copyWith(
              color: context.cvColors().textSecond),
          strutStyle: const StrutStyle(forceStrutHeight: true),
        ),
        Text(
          content,
          style: context.font13().copyWith(
              fontWeight: MSXFontWeightXT.w500,
              color: context.cvColors().textFirst),
          strutStyle: const StrutStyle(forceStrutHeight: true),
        ),
      ],
    );
  }

  Widget _buildTxHashContent(BuildContext context, String label, String content) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.font13().copyWith(
              color: context.cvColors().textSecond),
          strutStyle: const StrutStyle(forceStrutHeight: true),
        ),
        Row(
          children: [
            Text(
              content.omitAddress(),
              style: context.font13().copyWith(
                  fontWeight: MSXFontWeightXT.w500,
                  color: context.cvColors().textFirst),
              strutStyle: const StrutStyle(forceStrutHeight: true),
            ),
            const SizedBox(width: 2,),
            InkWell(
              onTap: () {
                Clipboard.setData(
                    ClipboardData(text: content));
                XCMToast.success(context.l10n().copy_success);
              },
              child: SvgPicture.asset(
                  width: 12,
                  height: 12,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcATop),
                  context
                      .assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletCopy)),
            )
          ],
        ),
      ],
    );
  }
}
