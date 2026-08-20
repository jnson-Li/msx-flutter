import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_k_line/msx_stock/msx_controller/msx_stock_k_line_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_state_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXStockKlineHeaderFullscreenWidget extends StatelessWidget {
  MSXStockKlineHeaderFullscreenWidget({
    super.key,
  });

  MSXStockKLineController kLineController = Get.find<MSXStockKLineController>();

  @override
  Widget build(BuildContext context) {
    var titles = <String>[];

    titles.addAll([
      context.l10n().stock_kline_high_price,
      context.l10n().stock_kline_low_price,
      'VOL(${kLineController.stocksMarketModel.value?.symbol.quoteCurrency?.toUpperCase() ?? ''})',
      'VOL',
    ]);

    return Obx(() {
      //监听ws数据刷新
      kLineController.wsUpdateSignal.value;

      MSXStocksMarketModel? marketModel = kLineController.stocksMarketModel.value;

      MSXStocksTicker24h? tickerModel = kLineController.ticker ?? marketModel?.ticker.value;
      var values = <String>[];
      values.addAll([
        tickerModel?.high?.toDecimalString(scale: marketModel?.symbol.pricePrecision ?? 4) ??
            '--',
        tickerModel?.low?.toDecimalString(scale: marketModel?.symbol.pricePrecision ?? 4) ?? '--',
        tickerModel?.volume?.toAbbreviationString(context) ??
            '--',
        tickerModel?.quantity?.toAbbreviationString(context) ??
            '--',
      ]);
      Color priceColor = context.cvColors().textFirst;
      String? currentPrice =
          kLineController.currentPrice;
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
      //
      // if (tickerModel != null) {
      //   var unit = MSXConvertRepository().getLegalTenderUnit();
      //   eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
      //       coin: quote,
      //       amount: tickerModel.price ?? '',
      //       fiat: MSXConvertRepository().currency);
      //   eqPrice = '≈ $unit${eqPrice?.toIndentString()}';
      // }

      Decimal rate = (tickerModel?.changeRate?.decimal ?? Decimal.zero) * Decimal.fromInt(100);
      String? rateStr =
          '${rate < Decimal.zero ? '' : '+'}${rate.toString().toDecimalString(minDigits: 2, scale: 2)}%';


      String name = marketModel?.symbol.displayName?.split("/")[0].toUpperCase() ?? '--';
      String code = '--';
      if (marketModel != null) {
        code = '${marketModel.symbol.baseCurrency?.toUpperCase() ?? ''}.${marketModel.symbol.market}';
      }
      return Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    constraints: BoxConstraints(maxWidth: kJCScreenUtil.screenHeight - 650),
                    child: Text(
                      name,
                      style: context.h1(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GetBuilder<MSXStockStateController>(
                      tag: 'kline',
                      id: MSXStockStateController.stockStateUpdateId,
                      builder: (controller) {
                        String tagName = controller.getTagName(context);
                        return Visibility(
                          visible: tagName.isNotEmpty,
                          child: Container(
                            height: 18,
                            margin: EdgeInsets.only(left: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.all(
                                Radius.circular(4),
                              ),
                              border: BoxBorder.all(
                                color:
                                controller.getTagBorderColor(context),
                              ),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 4,),
                            alignment: Alignment.center,
                            child: Text(
                              tagName,
                              style:
                              controller.getTagColor(context).s10W500,
                            ),
                          ),
                        );
                      }),
                ],
              ),
              Text(
                code,
                style: context
                    .cvColors()
                    .textThird.s12W400,
              )
            ],
          ),
          const SizedBox(width: 25),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tickerModel?.close?.toDecimalString(scale: marketModel?.symbol.pricePrecision ?? 4) ?? '--',
                style: context.h2().copyWith(color: priceColor),
              ),
              Row(
                children: [
                  // Text(
                  //   eqPrice ?? '--',
                  //   style: context.h4().copyWith(
                  //         color: eqPrice == null
                  //             ? context.cvColors().textDisable
                  //             : context.cvColors().textFirst,
                  //       ),
                  // ),
                  // const SizedBox(width: 6),
                  Text(
                    rateStr ?? '--',
                    style: context.h4().copyWith(
                          color: rate == Decimal.zero
                              ? context.cvColors().textDisable
                              : rate < Decimal.zero
                                  ? context.cvColors().negative
                                  : context.cvColors().positive,
                        ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: _quickRow(
                  titles: titles,
                  values: values,
                  titleStyle: context.font12(),
                  valueStyle: context.font12().copyWith(
                        color: context.cvColors().textFirst,
                      )),
            ),
          ),
        ],
      );
    });
  }

  Row _quickRow(
      {required List<String> titles,
      required List<String> values,
      required TextStyle titleStyle,
      required TextStyle valueStyle,
      MainAxisSize mainAxisSize = MainAxisSize.min,
      MainAxisAlignment mainAxisAlignment = MainAxisAlignment.start,
      CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center}) {
    assert(titles.length == values.length);

    var list = <Widget>[];
    for (var i = 0; i < titles.length; i++) {
      list.add(Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            alignment: Alignment.center,
            height: 15,
            child: Text(
              titles[i],
              style: titleStyle.copyWith(height: 1),
            ),
          ),
          const SizedBox(height: 3),
          Container(
            alignment: Alignment.center,
            height: 15,
            child: Text(
              values[i],
              style: valueStyle.copyWith(height: 1),
            ),
          ),
        ],
      ));
      if (i < titles.length - 1) {
        list.add(const SizedBox(width: 10));
      }
    }

    return Row(
      mainAxisSize: mainAxisSize,
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      children: list,
    );
  }
}
