import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_current_widget.dart';
import 'package:msx/msx_theme/msx_typography.dart';

class MSXMarketCurrentFullscreenHeaderWidget extends StatelessWidget {
  const MSXMarketCurrentFullscreenHeaderWidget(
      {super.key, required this.symbolName, this.model});

  final String symbolName;

  final MSXMarketCurrentHeaderWidgetModel? model;

  @override
  Widget build(BuildContext context) {
    String? price;
    String? eqPrice;
    String? markPrice;
    double rate = 0;
    String? rateStr;
    String? netAsset;
    String? high;
    String? low;
    String? quantity;
    String? volume;

    if (model != null) {
      price = model?.price?.toDecimalString(
          minDigits: model?.pricePrecision ?? 0,
          scale: model?.pricePrecision ?? 18);
      if (model?.eqUnit != null && model?.eqPrice != null) {
        eqPrice = '≈ ${model!.eqUnit}${model!.eqPrice!}';
      }
      markPrice = model?.markPrice?.toDecimalString(
          minDigits: model?.pricePrecision ?? 0,
          scale: model?.pricePrecision ?? 18);
      rate = model?.changeRate?.toDouble() ?? 0;
      if (model?.changeRate != null) {
        rateStr =
            '${rate < 0 ? '' : '+'}${(model!.changeRate!.toDouble() * 100).toDecimalString(minDigits: 2, scale: 2)}%';
      }
      netAsset = model?.netAsset
          ?.toDecimalString(
              minDigits: model?.pricePrecision ?? 0,
              scale: model?.pricePrecision ?? 18)
          ?.toIndentString();
      high = model?.high
          ?.toDecimalString(
              minDigits: model?.pricePrecision ?? 0,
              scale: model?.pricePrecision ?? 18)
          ?.toIndentString();
      low = model?.low
          ?.toDecimalString(
              minDigits: model?.pricePrecision ?? 0,
              scale: model?.pricePrecision ?? 18)
          ?.toIndentString();
      quantity = model?.quantity
          ?.toAbbreviationString(context,
              minDigits: model?.quantityPrecision ?? 0,
              scale: model?.quantityPrecision ?? 18)
          ?.toIndentString();
      volume = model?.volume
          ?.toAbbreviationString(context,
              minDigits: model?.quotePrecision ?? 0,
              scale: model?.quotePrecision ?? 18)
          ?.toIndentString();
    }

    var titles = <String>[];
    var values = <String>[];
    if (model?.isEnableMarkPrice == true) {
      titles.add(context.l10n().flutter_futures_mark_price);
      values.add(markPrice ?? '--');
    } else if (model?.isEnableNetAsset == true) {
      titles.add(context.l10n().net_worth);
      values.add(netAsset ?? '--');
    }
    final baseConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: model?.base ?? '');
    final quoteConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: model?.quote ?? '');
    titles.addAll([
      context.l10n().k_line_24h_high,
      context.l10n().k_line_24h_low,
      context.l10n().k_line_24h_vol.format(
          [quoteConfig?.displayName ?? model?.quote?.toUpperCase() ?? '-']),
      context.l10n().k_line_24h_vol.format(
          [baseConfig?.displayName ?? model?.base?.toUpperCase() ?? '-'])
    ]);
    values.addAll([
      high ?? '--',
      low ?? '--',
      volume ?? '--',
      quantity ?? '--',
    ]);

    return Row(
      mainAxisSize: MainAxisSize.max,
      children: [
        Text(
          symbolName,
          style: context.h1(),
        ),
        const SizedBox(width: 25),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              price?.toIndentString() ?? '--',
              style: context.h2().copyWith(
                  color: price == null
                      ? context.cvColors().textFirst
                      : (model?.priceCompare ?? 0) == 0
                          ? context.cvColors().textFirst
                          : (model?.priceCompare ?? 0) == -1
                              ? context.cvColors().negative
                              : context.cvColors().positive),
            ),
            Row(
              children: [
                Text(
                  eqPrice?.toIndentString() ?? '--',
                  style: context.h4().copyWith(
                        color: eqPrice == null
                            ? context.cvColors().textDisable
                            : context.cvColors().textFirst,
                      ),
                ),
                const SizedBox(width: 6),
                Text(
                  rateStr ?? '--',
                  style: context.h4().copyWith(
                        color: rateStr == null
                            ? context.cvColors().textDisable
                            : rate < 0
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
      ),
      );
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
