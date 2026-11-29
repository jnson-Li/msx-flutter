import 'package:flutter/foundation.dart';
import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';

/// 风险档位沿用服务端费率，不凭空加入速算扣减额或强平手续费。
class MSXMarkRiskTier {
  MSXMarkRiskTier(Decimal cap, Decimal rate)
      : cap = cap.toRational(),
        rate = rate.toRational();
  final Rational cap;
  final Rational rate;
}

/// quantity 为张数乘面值；正向以币计量，反向以报价币名义金额计量。
class MSXMarkRiskPosition {
  MSXMarkRiskPosition({
    required this.symbol,
    this.contractKey,
    required this.isLinear,
    required this.isLong,
    required Decimal quantity,
    required Decimal entry,
    required Decimal mark,
    required List<MSXMarkRiskTier> tiers,
  })  : quantity = quantity.toRational(),
        entry = entry.toRational(),
        mark = mark.toRational(),
        tiers = [...tiers]..sort((a, b) => a.cap.compareTo(b.cap));

  final String symbol;
  final String? contractKey;
  final bool isLinear;
  final bool isLong;
  final Rational quantity;
  final Rational entry;
  final Rational mark;
  final List<MSXMarkRiskTier> tiers;

  bool get valid => validationIssue == null;

  /// 只暴露字段类别，供风险输入诊断使用；不包含账户、持仓数量或金额。
  /// 保持原有保护：所有档位均需有效，且上限递增、维持保证金率不递减。
  String? get validationIssue {
    if (symbol.isEmpty) return 'symbol_missing';
    if (quantity <= Rational.zero) return 'quantity_invalid';
    if (entry <= Rational.zero) return 'entry_invalid';
    if (mark <= Rational.zero) return 'mark_missing';
    if (tiers.isEmpty) return 'tiers_missing';
    for (var i = 0; i < tiers.length; i++) {
      final tier = tiers[i];
      if (tier.cap <= Rational.zero) return 'tier_cap_invalid';
      if (tier.rate < Rational.zero || tier.rate >= Rational.one) {
        return 'tier_rate_invalid';
      }
      if (i == 0) continue;
      if (tiers[i - 1].cap >= tier.cap) return 'tier_caps_not_increasing';
      if (tiers[i - 1].rate > tier.rate) return 'tier_rate_decreasing';
    }
    return null;
  }

  Rational value(Rational price) =>
      isLinear ? quantity * price : quantity / price;
  Rational rate(Rational price) {
    final nominal = value(price);
    // 超过最高档位仍采用最高档费率，不能退回零维持保证金。
    return tiers
        .firstWhere((t) => nominal <= t.cap, orElse: () => tiers.last)
        .rate;
  }

  Rational maintenance(Rational price) => value(price) * rate(price);
  Rational pnl(Rational price) {
    final change = isLinear
        ? quantity * (price - entry)
        : quantity * (Rational.one / entry - Rational.one / price);
    return isLong ? change : -change;
  }
}

class MSXMarkLiquidation {
  MSXMarkLiquidation(this.price, this.below);
  final Rational price;
  final bool below;

  /// 直接对有理数取整，避免 double 或中间截断把边界推远一个 tick。
  String format(int precision) {
    final factor = BigInt.from(10).pow(precision);
    final scaled = price * Rational(factor);
    final units = below ? scaled.ceil() : scaled.floor();
    final text = units.toString().padLeft(precision + 1, '0');
    if (precision == 0) return text;
    return '${text.substring(0, text.length - precision)}.${text.substring(text.length - precision)}';
  }
}

/// 纯计算：权益等于按候选标记价计算的维持保证金时得到强平边界。
/// 全仓只移动目标合约的标记价，其他合约固定使用当前标记价。
class MSXFuturesMarkRisk {
  static String decimalText(Rational value) =>
      value.toDecimal(scaleOnInfinitePrecision: 32).toString();

  static MSXMarkLiquidation? liquidation({
    required List<MSXMarkRiskPosition> positions,
    required String symbol,
    required Decimal balance,
    String? contractKey,
  }) {
    if (positions.isEmpty || positions.any((p) => !p.valid)) return null;
    bool isTarget(MSXMarkRiskPosition position) => contractKey == null
        ? position.symbol == symbol
        : position.contractKey == contractKey;
    final target = positions.where(isTarget).toList();
    if (target.isEmpty ||
        target.any((p) => p.isLinear != target.first.isLinear)) {
      return null;
    }
    final linear = target.first.isLinear;
    final reference = target.first.mark;
    var fixed = balance.toRational();
    for (final p in positions.where((p) => !isTarget(p))) {
      fixed += p.pnl(p.mark) - p.maintenance(p.mark);
    }

    // 使用 x=P（正向）或 x=1/P（反向），每个风险档位内的权益差都是 a*x+b。
    // 穷举档位区间同时覆盖跨档跳变，不能把当前档位固定到强平时。
    final boundaries = <Rational>{Rational.zero};
    for (final p in target) {
      for (final tier in p.tiers.take(p.tiers.length - 1)) {
        boundaries.add(tier.cap / p.quantity);
      }
    }
    final points = boundaries.toList()..sort();
    final candidates = <MSXMarkLiquidation>[];
    // Record rejection reasons without exposing account balances or position sizes.
    final intervalDiagnostics = <String>[];
    Rational? previousAtBoundary;
    for (var i = 0; i < points.length; i++) {
      final low = points[i];
      final high = i + 1 < points.length ? points[i + 1] : null;
      final sample = high == null
          ? low + Rational.one
          : (low + high) / Rational.fromInt(2);
      final samplePrice = linear ? sample : Rational.one / sample;
      var a = Rational.zero;
      var b = fixed;
      for (final p in target) {
        final signed = p.isLong ? p.quantity : -p.quantity;
        a += (linear ? signed : -signed) - p.quantity * p.rate(samplePrice);
        b += linear ? -signed * p.entry : signed / p.entry;
      }
      final root = a == Rational.zero ? null : -b / a;
      final rootInInterval = root != null &&
          root > Rational.zero &&
          root > low &&
          (high == null || root <= high);
      if (rootInInterval) {
        candidates.add(MSXMarkLiquidation(linear ? root : Rational.one / root,
            linear ? a > Rational.zero : a < Rational.zero));
      }
      final atLow = a * low + b;
      // 区间左端属于上一档；新档只在边界右侧确实进入风险区时产生跳变边界。
      final unsafeAfter = atLow < Rational.zero ||
          (atLow == Rational.zero && a < Rational.zero);
      final tierBoundaryCrossing = low > Rational.zero &&
          previousAtBoundary != null &&
          ((previousAtBoundary > Rational.zero && unsafeAfter) ||
              (previousAtBoundary <= Rational.zero && !unsafeAfter));
      if (tierBoundaryCrossing) {
        candidates.add(MSXMarkLiquidation(linear ? low : Rational.one / low,
            linear ? !unsafeAfter : unsafeAfter));
      }
      final displayRoot = root == null
          ? 'flat(slope=0,constantZero=${b == Rational.zero})'
          : root <= Rational.zero
              ? 'nonPositiveCoordinate=${decimalText(root)}'
              : decimalText(linear ? root : Rational.one / root);
      intervalDiagnostics.add(
          'band=$i[${decimalText(low)},${high == null ? '∞' : decimalText(high)}] root=$displayRoot accepted=$rootInInterval tierBoundary=$tierBoundaryCrossing');
      previousAtBoundary = high == null ? null : a * high + b;
    }
    if (candidates.isEmpty) {
      if (kDebugMode) {
        debugPrint(
            '[MarkRisk] no liquidation candidate symbol=$symbol linear=$linear targetCount=${target.length} reference=${decimalText(reference)} bands=${intervalDiagnostics.join('; ')}');
      }
      return null;
    }
    // 对冲仓位也会因维持保证金增长而触发风险，展示离当前标记价最近的边界。
    candidates.sort((a, b) =>
        (a.price - reference).abs().compareTo((b.price - reference).abs()));
    return candidates.first;
  }
}
