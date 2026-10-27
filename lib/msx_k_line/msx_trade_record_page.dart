import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_futures/msx_unit_helper.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:intl/intl.dart';

class MSXTradeRecordWidgetModel {
  /// 成交时间
  int? time;

  /// 成交价
  String? price;

  /// 成交量
  String? amount;

  /// 交易对
  String? symbol;

  /// 方向 是否是买
  bool? isBuy;

  ///股票专用 方向,0默认方向 1买入 2卖出
  int? direction;

  MSXTradeRecordWidgetModel(
      {this.time, this.price, this.amount, this.symbol, this.isBuy, this.direction});
}

class MSXTradeRecordPage extends StatefulWidget {
  const MSXTradeRecordPage({super.key, required this.marketType, this.datas, this.pricePrecision, this.quoteCurrency, this.symbolModel});

  final List<MSXTradeRecordWidgetModel>? datas;

  final MSXKlineMarketType marketType;

  final String? quoteCurrency;
  /// 价格精度
  final int? pricePrecision;
  final MSXFuturesSymbolModel? symbolModel;


  @override
  State<MSXTradeRecordPage> createState() => MSX_TradeRecordPageState();
}

class MSX_TradeRecordPageState extends State<MSXTradeRecordPage> {

  final mGroupingSeparator = MSXAppInfoManager().groupSeparator();
  final mDecimalSeparator = MSXAppInfoManager().decimalSeparator();

  @override
  void initState() {
    super.initState();
  }

  // 成交数量的标签与数据层共享持久化单位及默认值，不把张数标注为币数量。
  String _quantityTitle(BuildContext context) {
    final config = widget.symbolModel;
    if (widget.marketType.futuresType == null || config == null) return context.l10n().count;
    final unit = MSXUnitType.fromInt(MSXMMKVUtil.getInt(widget.marketType.appLocalKey),
        defaultUnit: widget.marketType.isUBased ? MSXUnitType.amount : MSXUnitType.cont);
    final text = MSXUnitHelper.amountsUnit(context, unitType: unit,
        type: widget.marketType, config: config);
    return '${context.l10n().count}($text)';
  }

  @override
  Widget build(BuildContext context) {
    return MSXKeepAliveWrapper(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 5),
              child: Row(
                children: [
                  Expanded(child: Text(context.l10n().time, style: context.cvColors().textSecond.s10W400)),
                  Expanded(
                      child: Text(
                          (widget.quoteCurrency?.isNotEmpty ?? false)
                              ? '${context.l10n().price}(${widget.quoteCurrency!.toUpperCase()})'
                              : context.l10n().price,
                          textAlign: TextAlign.center, style: context.cvColors().textSecond.s10W400)),
                  Expanded(
                      child: Text(_quantityTitle(context),
                          textAlign: TextAlign.end, style: context.cvColors().textSecond.s10W400)),
                ],
              ),
            ),
            AnimatedList(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              initialItemCount: widget.datas == null
                  ? 30
                  : widget.datas!.isEmpty
                  ? 30
                  : widget.datas!.length,
              itemBuilder: _itemBuilder,
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index, Animation<double> animation) {
    if (widget.datas == null) {
      return Container(
        height: 25,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
                child: Container(
              alignment: Alignment.centerLeft,
              child: Text('----- --:--:--', style: context.cvColors().textThird.s10W400)
                  .intoShimmer(context),
            )),
            Expanded(
                child: Container(
              alignment: Alignment.centerLeft,
              child: Text('------',
                      textAlign: TextAlign.center,
                      style: context.cvColors().positive.s10W400)
                  .intoShimmer(context),
            )),
            Expanded(
                child: Container(
              alignment: Alignment.centerRight,
              child:
                  Text('------', textAlign: TextAlign.end, style: context.cvColors().textThird.s10W400)
                      .intoShimmer(context),
            )),
          ],
        ),
      );
    } else if (widget.datas!.isEmpty) {
      return Container(
        height: 25,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
                child: Container(
                    alignment: Alignment.centerLeft,
                    child: Text('--', style: context.cvColors().textThird.s10W400))),
            Expanded(
                child: Container(
              alignment: Alignment.centerLeft,
              child: Text('--',
                  textAlign: TextAlign.center,
                  style: context.cvColors().positive.s10W400),
            )),
            Expanded(
                child: Container(
                    alignment: Alignment.centerRight,
                    child: Text('--',
                        textAlign: TextAlign.end, style: context.cvColors().textThird.s10W400))),
          ],
        ),
      );
    } else {
      final item = widget.datas![index];
      String? amount = item.amount;

      return Container(
        height: 25,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
                child: Container(
              alignment: Alignment.centerLeft,
              child: Text(
                  DateFormat('HH:mm:ss').format(
                      DateTime.fromMillisecondsSinceEpoch(item.time ?? 0)),
                  style: context.cvColors().textFirst.s12W400),
            )),
            Expanded(
                child: Container(
              alignment: Alignment.center,
              child: Text(
                  item.price?.toDecimalString(
                          minDigits: widget.pricePrecision ?? 0,
                          scale: widget.pricePrecision ?? 18)?.toIndentString() ??
                      '--',
                  textAlign: TextAlign.center,
                  style: ((item.isBuy ?? true)
                      ? context.cvColors().negative
                      : context.cvColors().positive).s12W400),
            )),
            Expanded(
                child: Container(
              alignment: Alignment.centerRight,
              child: Text(amount?.toIndentString() ?? '--',
                  textAlign: TextAlign.end,
                  style: context.cvColors().textFirst.s12W400),
            )),
          ],
        ),
      );
    }
  }
}
