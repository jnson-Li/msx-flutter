import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXOnChainHeaderFullscreenWidget extends StatelessWidget {
  MSXOnChainHeaderFullscreenWidget({
    super.key,
    required this.quote,
  });

  final String quote;

  final MSXOnChainKLineController kLineController = Get.find<MSXOnChainKLineController>();

  @override
  Widget build(BuildContext context) {
    var titles = <String>[];

    titles.addAll([
      context.l10n().k_line_24h_vol.format([quote]),
      '${context.l10n().on_chain_kline_liquidity_label}(USDT)',
      '${context.l10n().on_chain_kline_marketcap}($quote)',
      context.l10n().on_chain_kline_holder_numbers,
    ]);

    return Obx(() {
      MSXOnChainTokenDetailModel? tokenDetail =
          kLineController.tokenDetail.value;
      return GetBuilder<MSXOnChainKLineController>(
        id: MSXOnChainKLineController.tickerDataUpdate,
        builder: (c) {
          MSXOnChainTickerModel? tickerModel = c.ticker;
          var values = <String>[];
          values.addAll([
            tickerModel?.vol ?? tokenDetail?.formattedTradingVolume ?? '--',
            tickerModel?.poolCap ?? tokenDetail?.formattedPoolCap ?? '--',
            tickerModel?.marketCap ?? tokenDetail?.formattedFullyMarketCap ?? '--',
            tickerModel?.holders ?? tokenDetail?.numberOfHolder?.toString() ?? '--',
          ]);
          Color priceColor = context.cvColors().textFirst;
          String? currentPrice = kLineController.currentPrice ??
              tokenDetail?.latestPriceInUsdF.toString();
          if (c.lastPrice.isNotEmpty) {
            Decimal price = currentPrice?.decimal ?? Decimal.zero;
            Decimal lastPrice = c.lastPrice.decimal;

            if (price > lastPrice) {
              priceColor = context.cvColors().positive;
            } else if (price < lastPrice) {
              priceColor = context.cvColors().negative;
            }
          }

          String? eqPrice;

          if (currentPrice != null) {
            var unit = MSXConvertRepository().getLegalTenderUnit();
            eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
                coin: quote,
                amount: currentPrice,
                fiat: MSXConvertRepository().currency);
            eqPrice = '≈ $unit${eqPrice?.onChainQuantityFormat()}';
          }
          String? rateStr;
          double rate = tickerModel?.priceChange ?? tokenDetail?.priceChange ?? 0;
          rateStr =
              '${rate < 0 ? '' : '+'}${rate.toDecimalString(minDigits: 2, scale: 2)}%';
          return Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              Text(
                c.symbol.value,
                style: context.h1(),
              ),
              const SizedBox(width: 25),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentPrice?.onChainQuantityFormat() ?? '--',
                    style: context.h2().copyWith(color: priceColor),
                  ),
                  Row(
                    children: [
                      Text(
                        eqPrice ?? '--',
                        style: context.h4().copyWith(
                          color: eqPrice == null
                              ? context.cvColors().textDisable
                              : context.cvColors().textFirst,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        rateStr,
                        style: context.h4().copyWith(
                          color: rate < 0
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
        },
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
