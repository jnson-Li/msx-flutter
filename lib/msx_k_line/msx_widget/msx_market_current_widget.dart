import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_info_widget.dart';

class MSXMarketCurrentHeaderWidgetModel {
  /// 交易对
  String? symbol;

  /// 标的币种
  String? base;

  /// 报价币种
  String? quote;

  /// 最新价
  String? price;

  /// 折合价
  String? eqPrice;

  /// 折合币单位
  String? eqUnit;

  /// 价格比较
  int? priceCompare;

  /// 价格变动百分比
  String? changeRate;

  /// 是否展示标记价格
  bool isEnableMarkPrice;

  /// 标记价格
  String? markPrice;

  /// 最低
  String? low;

  /// 最高
  String? high;

  /// 成交量
  String? quantity;

  /// 成交额
  String? volume;

  /// 价格精度
  int? pricePrecision;

  /// 数量精度
  int? quantityPrecision;

  /// 买方币精度
  int? quotePrecision;

  /// 是否展示净值
  bool isEnableNetAsset;

  String? netAsset;

  /// ticker 原始开盘价
  String? rawOpen;

  /// 涨跌额
  String? changeValue;

  /// 交易时段代码
  String? marketSession;

  /// 供应商事件时间，毫秒
  int? eventTime;

  /// RWA ticker 附加字段，详情页用来展示行情质量和来源。
  MSXRwaTickerExtra? rwaExtra;

  MSXMarketCurrentHeaderWidgetModel({
    this.symbol,
    this.base,
    this.quote,
    this.price,
    this.eqPrice,
    this.eqUnit,
    this.priceCompare,
    this.changeRate,
    this.isEnableMarkPrice = false,
    this.markPrice,
    this.low,
    this.high,
    this.quantity,
    this.volume,
    this.pricePrecision,
    this.quantityPrecision,
    this.quotePrecision,
    this.isEnableNetAsset = false,
    this.netAsset,
    this.rawOpen,
    this.changeValue,
    this.marketSession,
    this.eventTime,
    this.rwaExtra,
  });

  MSXMarketCurrentHeaderWidgetModel copyWith({
    String? symbol,
    String? base,
    String? quote,
    String? price,
    String? eqPrice,
    String? eqUnit,
    int? priceCompare,
    String? changeRate,
    bool? isEnableMarkPrice,
    String? markPrice,
    String? low,
    String? high,
    String? quantity,
    String? volume,
    int? pricePrecision,
    int? quantityPrecision,
    int? quotePrecision,
    bool? isEnableNetAsset,
    String? netAsset,
    String? rawOpen,
    String? changeValue,
    String? marketSession,
    int? eventTime,
    MSXRwaTickerExtra? rwaExtra,
  }) {
    return MSXMarketCurrentHeaderWidgetModel(
      symbol: symbol ?? this.symbol,
      base: base ?? this.base,
      quote: quote ?? this.quote,
      price: price ?? this.price,
      eqPrice: eqPrice ?? this.eqPrice,
      eqUnit: eqUnit ?? this.eqUnit,
      priceCompare: priceCompare ?? this.priceCompare,
      changeRate: changeRate ?? this.changeRate,
      isEnableMarkPrice: isEnableMarkPrice ?? this.isEnableMarkPrice,
      markPrice: markPrice ?? this.markPrice,
      low: low ?? this.low,
      high: high ?? this.high,
      quantity: quantity ?? this.quantity,
      volume: volume ?? this.volume,
      pricePrecision: pricePrecision ?? this.pricePrecision,
      quantityPrecision: quantityPrecision ?? this.quantityPrecision,
      quotePrecision: quotePrecision ?? this.quotePrecision,
      isEnableNetAsset: isEnableNetAsset ?? this.isEnableNetAsset,
      netAsset: netAsset ?? this.netAsset,
      rawOpen: rawOpen ?? this.rawOpen,
      changeValue: changeValue ?? this.changeValue,
      marketSession: marketSession ?? this.marketSession,
      eventTime: eventTime ?? this.eventTime,
      rwaExtra: rwaExtra ?? this.rwaExtra,
    );
  }
}

class MSXMarketCurrentHeaderWidget extends StatelessWidget {
  const MSXMarketCurrentHeaderWidget(
      {super.key,
      this.model,
      required this.base,
      required this.quote,
      required this.plates});

  // final double height;

  final MSXMarketCurrentHeaderWidgetModel? model;

  final String base;

  final String quote;

  final List<String> plates;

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

    final baseConfig =
        MSXCurrencyConfigRepository().getCurrencyConfig(currency: base);
    final quoteConfig =
        MSXCurrencyConfigRepository().getCurrencyConfig(currency: quote);

    if (model != null) {
      price = model?.price?.toDecimalString(
          minDigits: model?.pricePrecision ?? 0,
          scale: model?.pricePrecision ?? 18);
      if (model?.eqUnit != null && model?.eqPrice != null) {
        eqPrice = '≈${model!.eqUnit}${model!.eqPrice!}';
      }
      markPrice = model?.markPrice?.toDecimalString(
          minDigits: model?.pricePrecision ?? 0,
          scale: model?.pricePrecision ?? 18);
      rate = model?.changeRate?.toDouble() ?? 0;
      if (model?.changeRate != null) {
        rateStr =
            '${rate < 0 ? '' : '+'}${(model!.changeRate!.toDouble() * 100).toDecimalString(minDigits: 2, scale: 2)}%';
      }
      netAsset = model?.netAsset?.toDecimalString(
          minDigits: model?.pricePrecision ?? 0,
          scale: model?.pricePrecision ?? 18);
      high = model?.high?.toDecimalString(
          minDigits: model?.pricePrecision ?? 0,
          scale: model?.pricePrecision ?? 18);
      low = model?.low?.toDecimalString(
          minDigits: model?.pricePrecision ?? 0,
          scale: model?.pricePrecision ?? 18);
      quantity = model?.quantity?.toAbbreviationString(context,
          minDigits: model?.quantityPrecision ?? 0,
          scale: model?.quantityPrecision ?? 18);
      volume =
          model?.volume?.toAbbreviationString(context, minDigits: 2, scale: 2);
    }

    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  price?.toIndentString() ?? '--',
                  style: (price == null
                          ? context.cvColors().textFirst
                          : (model?.priceCompare ?? 0) == 0
                              ? context.cvColors().textFirst
                              : (model?.priceCompare ?? 0) == -1
                                  ? context.cvColors().negative
                                  : context.cvColors().positive)
                      .s28W600,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    eqPrice?.toIndentString() ?? '--',
                    style: context.cvColors().textFirst.s12W400,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    rateStr ?? '--',
                    style: (rateStr == null
                            ? context.cvColors().textThird
                            : rate < 0
                                ? context.cvColors().negative
                                : context.cvColors().positive)
                        .s10W500,
                  ),
                ],
              ),
              ..._leftBottomWidgets(
                context,
                markPrice: markPrice,
                netAsset: netAsset,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        MSXMarketInfoWidget(
          stacked: true,
          item1Title: context.l10n().k_line_24h_high,
          item1Value: high?.toIndentString() ?? '--',
          item2Title: context.l10n().k_line_24h_low,
          item2Value: low?.toIndentString() ?? '--',
          item3Title: context
              .l10n()
              .k_line_24h_vol
              .format([baseConfig?.displayName ?? base.toUpperCase()]),
          item3Value: quantity?.toIndentString() ?? '--',
          item4Title: context
              .l10n()
              .k_line_24h_vol
              .format([quoteConfig?.displayName ?? quote.toUpperCase()]),
          item4Value: volume?.toIndentString() ?? '--',
        )
      ],
    );
  }

  /// 左侧底部：合约展示标记价格，ETF 展示净值，现货仅在有板块时展示。
  /// 不展示 Figma 中的 No.1 / Exchange Tokens；现货 ticker 接口无 markPrice。
  List<Widget> _leftBottomWidgets(BuildContext context,
      {String? markPrice, String? netAsset}) {
    final children = _additionWidgets(
      context,
      markPrice: markPrice,
      netAsset: netAsset,
    );
    if (children.isEmpty) {
      return const [];
    }
    return [
      const SizedBox(height: 4),
      Row(
        children: children,
      ),
    ];
  }

  /// 板块/标记价格/净值
  List<Widget> _additionWidgets(BuildContext context,
      {String? markPrice, String? netAsset}) {
    if (model?.isEnableMarkPrice == true) {
      // 标记价格：合约独立 markPrice 通道才有数据，现货 ticker 不返回该字段
      return [
        Flexible(
          child: Text(
            '${context.l10n().flutter_futures_mark_price} ${markPrice ?? '--'}',
            style: context.cvColors().textThird.s10W400,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ];
    } else if (model?.isEnableNetAsset == true) {
      // 净值
      return [
        Container(
          height: 16,
          alignment: Alignment.center,
          child: Text(
            context.l10n().net_worth,
            style: context.cvColors().textThird.s10W400,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(width: 10),
        Container(
          height: 16,
          alignment: Alignment.center,
          child: Text(
            netAsset ?? '--',
            textAlign: TextAlign.center,
            style: context.cvColors().textThird.s10W400,
          ),
        ),
      ];
    } else {
      // 板块
      List<Widget> plateWidgets = [];
      for (var i = 0; i < plates.length; i++) {
        final plate = plates[i];
        plateWidgets.add(Container(
          height: 16,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.cvColors().mainA10,
            borderRadius: BorderRadius.circular(2),
          ),
          child: Text(
            plate,
            style: context.cvColors().main.s10W400,
          ),
        ));
        if (i < plates.length - 1) {
          plateWidgets.add(const SizedBox(width: 6));
        }
      }
      return plateWidgets;
    }
  }
}
