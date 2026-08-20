import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_stock/msx_controller/msx_stock_k_line_controller.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_info_widget.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

class MSXStockKlineHeaderWidget extends StatelessWidget {
  const MSXStockKlineHeaderWidget({
    super.key,
    required this.height,
  });

  final double height;

  @override
  Widget build(BuildContext context) {
    MSXStockKLineController kLineController = Get.find<MSXStockKLineController>();

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Obx(() {
        //监听ws数据刷新
        kLineController.wsUpdateSignal.value;

        MSXStocksTicker24h? tickerModel = kLineController.ticker ??
            kLineController.stocksMarketModel.value?.ticker.value;
        MSXStocksMarketModel? marketModel =
            kLineController.stocksMarketModel.value;
        Color priceColor = context.cvColors().textFirst;
        String? currentPrice = kLineController.currentPrice;
        if (kLineController.lastPrice.isNotEmpty) {
          Decimal price = currentPrice?.decimal ?? Decimal.zero;
          Decimal lastPrice = kLineController.lastPrice.decimal;

          if (price > lastPrice) {
            priceColor = context.cvColors().positive;
          } else if (price < lastPrice) {
            priceColor = context.cvColors().negative;
          }
        }

        // String? eqPrice;
        // var unit = MSXConvertRepository().getLegalTenderUnit();
        // if (currentPrice != null) {
        //   eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
        //       coin: quote,
        //       amount: currentPrice,
        //       fiat: MSXConvertRepository().currency);
        //   eqPrice = '≈$unit${eqPrice?.onChainQuantityFormat()}';
        // }
        Decimal rate = (tickerModel?.changeRate?.decimal ?? Decimal.zero) *
            Decimal.fromInt(100);
        String? rateStr =
            '${rate < Decimal.zero ? '' : '+'}${rate.toString().toDecimalString(minDigits: 2, scale: 2)}%';

        return Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  SizedBox(
                    height: 34,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        currentPrice?.toDecimalString(
                                scale:
                                    marketModel?.symbol.pricePrecision ?? 4) ??
                            '--',
                        style: priceColor.s26W600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 20,
                    child: Row(
                      children: [
                        // Text(
                        //   eqPrice ?? '--',
                        //   style: (eqPrice == null
                        //       ? context.cvColors().textDisable
                        //       : context.cvColors().textFirst).s12W600,
                        // ),
                        // const SizedBox(width: 5),
                        Text(
                          rateStr ?? '--',
                          style: (rate < Decimal.zero
                                  ? context.cvColors().negative
                                  : context.cvColors().positive)
                              .s12W500,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            MSXMarketInfoWidget(
              item1Title: context.l10n().stock_kline_high_price,
              item1Value: tickerModel?.high?.toDecimalString(
                      scale: marketModel?.symbol.pricePrecision ?? 4) ??
                  '--',
              item2Title: context.l10n().stock_kline_low_price,
              item2Value: tickerModel?.low?.toDecimalString(
                      scale: marketModel?.symbol.pricePrecision ?? 4) ??
                  '--',
              item3Title:
                  'VOL(${marketModel?.symbol.quoteCurrency?.toUpperCase() ?? ''})',
              item3Value:
                  tickerModel?.volume?.toAbbreviationString(context) ?? '--',
              item4Title: 'VOL',
              item4Value:
                  tickerModel?.quantity?.toAbbreviationString(context) ?? '--',
            ),
          ],
        );
      }),
    );
  }

  Widget infoColumn(BuildContext context, String left, String right) {
    return SizedBox(
      height: 14,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              left,
              style: context.cvColors().textThird.s10W400,
              maxLines: 1,
            ),
          ),
          SizedBox(
            width: 12,
          ),
          Text(
            right,
            style: context.cvColors().textFirst.s10W500,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}
