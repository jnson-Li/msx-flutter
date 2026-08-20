import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:intl/intl.dart';

class MSXStockTradeRecordWidgetModel {
  /// 成交时间
  int? time;

  /// 成交价
  String? price;

  /// 成交量
  String? amount;

  /// 交易对
  String? symbol;


  /// 方向 0默认方向 1买入 2卖出
  int? direction;

  MSXStockTradeRecordWidgetModel(
      {this.time, this.price, this.amount, this.symbol, this.direction});
}

class MSXStockTradeRecordPage extends StatefulWidget {
  const MSXStockTradeRecordPage({super.key, this.datas, this.quoteToken, required this.pricePrecision});

  final List<MSXStockTradeRecordWidgetModel>? datas;
  final String? quoteToken;
  final int pricePrecision;

  @override
  State<MSXStockTradeRecordPage> createState() => MSX_StockTradeRecordPageState();
}

class MSX_StockTradeRecordPageState extends State<MSXStockTradeRecordPage> {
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
                      child: Text('${context.l10n().price}(${widget.quoteToken?.toUpperCase() ?? ''})',
                          textAlign: TextAlign.center, style: context.cvColors().textSecond.s10W400)),
                  Expanded(
                      child: Text(context.l10n().stock_kline_amount,
                          textAlign: TextAlign.end, style: context.cvColors().textSecond.s10W400)),
                ],
              ),
            ),
            AnimatedList(
              physics: NeverScrollableScrollPhysics(),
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

      Color directionColor;
      if (item.direction == 1) {
        directionColor = context.cvColors().positive;
      } else if (item.direction == 2) {
        directionColor = context.cvColors().negative;
      } else {
        directionColor = context.cvColors().textWarning;
      }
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
                          scale: widget.pricePrecision)?.toIndentString() ??
                      '--',
                  textAlign: TextAlign.center,
                  style: directionColor.s12W400),
            )),
            Expanded(
                child: Container(
              alignment: Alignment.centerRight,
              child: Text(item.amount?.toIndentString() ?? '--',
                  textAlign: TextAlign.end,
                  style: context.cvColors().textFirst.s12W400),
            )),
          ],
        ),
      );
    }
  }
}
