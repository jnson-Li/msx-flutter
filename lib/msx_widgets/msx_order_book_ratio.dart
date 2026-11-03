import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:rational/rational.dart';

/// 双侧各取前 20 档原始数量，不使用累计量、展示金额、价格或杠杆。
/// Decimal 保留极小数量和大额数量的比例；非法及非正数不计入挂单量。
Rational? orderBookBidRatio(
  Iterable<String?> bids,
  Iterable<String?> asks, {
  int levels = 20,
}) {
  Decimal sum(Iterable<String?> side) => side.take(levels).fold(
        Decimal.zero,
        (total, text) {
          final value = Decimal.tryParse(text ?? '');
          return value != null && value > Decimal.zero ? total + value : total;
        },
      );

  final bid = sum(bids);
  final ask = sum(asks);
  final total = bid + ask;
  if (total == Decimal.zero) return null;
  // 保留精确分数，循环小数也不提前舍入；百分比文案不能使用绘制用的 double。
  return bid / total;
}

/// 在指定显示边界直接缩放精确比例；默认四舍五入，也可显式选择截断。
String orderBookPercentText(
  Rational rate, {
  int fractionDigits = 0,
  bool truncate = false,
}) {
  if (fractionDigits < 0) {
    throw ArgumentError.value(fractionDigits, 'fractionDigits', '不能为负数');
  }
  final factor = BigInt.from(10).pow(fractionDigits);
  final scaled = rate * Rational.fromInt(100) * Rational(factor);
  final units = truncate ? scaled.truncate() : scaled.round();
  final display = Rational(units, factor).toDecimal();
  return '${display.toStringAsFixed(fractionDigits)}%';
}

/// 交易页紧凑占比条：左买右卖，无数据仅保留空白高度，防止盘口高度跳动。
class MSXOrderBookRatio extends StatelessWidget {
  const MSXOrderBookRatio({
    super.key,
    required this.bidRatio,
    required this.buyColor,
    required this.sellColor,
    required this.buyLabel,
    required this.sellLabel,
  });

  final Rational? bidRatio;
  final Color buyColor;
  final Color sellColor;
  final String buyLabel;
  final String sellLabel;

  @override
  Widget build(BuildContext context) {
    final value = bidRatio;
    // 四类交易页共用空状态：不绘制灰条、占位文字或读屏标签，
    // 保留与有数据时相同的 22px，避免加载和切换交易对时盘口、精度栏跳动。
    if (value == null) {
      return const SizedBox(height: 22);
    }
    final rate = value.clamp(Rational.zero, Rational.one);
    final percent = (rate * Rational.fromInt(100)).round().toInt();
    // 两端百分比互补，极小但非零的挂单不误标成零；真正单边盘口显示 100%/0%。
    final tinyBuy = rate > Rational.zero && percent == 0;
    final tinySell = rate < Rational.one && percent == 100;
    final left = tinyBuy
        ? '<1%'
        : tinySell
            ? '>99%'
            : orderBookPercentText(rate);
    final right = tinyBuy
        ? '>99%'
        : tinySell
            ? '<1%'
            : '${100 - percent}%';

    // double 仅用于像素绘制，不参与文案、单双边判定或后续业务计算。
    final paintRate = rate.toDouble();
    // 固定高度预留在精度选择器上方；百分比文字受两端约束，窄屏和大字体也不挤出色条。
    return SizedBox(
      height: 22,
      child: Semantics(
        label: '$buyLabel $left, $sellLabel $right',
        child: ExcludeSemantics(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                _label(left, buyColor),
                const SizedBox(width: 4),
                Expanded(
                  child: SizedBox(
                    height: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LayoutBuilder(builder: (context, constraints) {
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(color: sellColor),
                            if (rate > Rational.zero)
                              Positioned(
                                left: 0,
                                top: 0,
                                bottom: 0,
                                width: constraints.maxWidth * paintRate,
                                child: ColoredBox(color: buyColor),
                              ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                _label(right, sellColor, isRight: true),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text, Color color, {bool isRight = false}) => SizedBox(
        width: 26,
        child: FittedBox(
          alignment: isRight ? Alignment.centerRight : Alignment.centerLeft,
          fit: BoxFit.scaleDown,
          child: Text(text, style: TextStyle(fontSize: 10, color: color)),
        ),
      );
}
