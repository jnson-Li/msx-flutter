import 'dart:math';

import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 解析单档数量：优先取不带分隔符的十进制字符串，避免地区分隔符导致解析失败；
/// 非法值和非正数统一按 0 处理。
double depthItemAmount(MSXDepthItemModel? item) {
  final amount = double.tryParse(item?.amountDecimal ?? item?.amount ?? '') ?? 0;
  if (!amount.isFinite || amount <= 0) {
    return 0;
  }
  return amount;
}

/// 按 RN 订单簿规则计算单侧盘口柱宽：每档原始数量除以该侧最大数量。
///
/// 只接收当前可见档位，避免未展示的深度数据改变用户看到的比例。
double maxDepthAmount(Iterable<MSXDepthItemModel> items) {
  return items.fold<double>(
      0, (currentMax, item) => max(currentMax, depthItemAmount(item)));
}

double depthAmountProgress(MSXDepthItemModel? item, double maxAmount) {
  if (item == null || maxAmount <= 0 || !maxAmount.isFinite) {
    return 0;
  }
  final amount = depthItemAmount(item);
  if (amount <= 0) {
    return 0;
  }
  return (amount / maxAmount).clamp(0.0, 1.0).toDouble();
}

/// 是否展示买卖占比条。现货、杠杆、RWA 现货和合约展示；链上盘口不展示。
bool msxDepthShowsProportion(MSXKlineMarketType type) {
  if (type == MSXKlineMarketType.onChainType) {
    return false;
  }
  return true;
}

/// 盘口买卖占比：取前 [levels] 档的买卖数量之和，返回买盘占比。
///
/// 两侧都没有挂单时返回 null，调用方据此隐藏占比条，避免出现 0/0 的比例。
double? depthBidProportion(
  List<MSXDepthItemWidgetModel> items, {
  int levels = 20,
}) {
  double bidAmount = 0;
  double askAmount = 0;
  for (final item in items.take(levels)) {
    bidAmount += depthItemAmount(item.bid);
    askAmount += depthItemAmount(item.ask);
  }
  final total = bidAmount + askAmount;
  if (total <= 0) {
    return null;
  }
  return bidAmount / total;
}

/// 占比条的伸缩权重：占比为 0 的一侧也保留 1 份，
/// 避免 Expanded 拿到 flex 为 0 的非法值。
int depthProportionFlex(double rate) =>
    (rate * 100).round().clamp(1, 100).toInt();

/// 占比文案按设计稿取整展示，例如 0.6432 -> 64%
String depthProportionPercentText(double rate) =>
    stringToPercentValue(rate.toString(), minDigits: 0, scale: 0);

/// 比例条左右文案。
class MSXDepthProportionSideText {
  const MSXDepthProportionSideText({required this.left, required this.right});

  final String left;
  final String right;
}

/// 盘口表头。卖盘在左时左侧是卖盘，买盘在左时左侧是买盘。
/// [unit] 不为空时拼成 `买盘(AAPL)`，和现货 `卖盘(BTC)` 同一格式。
String msxDepthBookSideTitle({
  required bool sellOnLeft,
  required bool isLeft,
  required String buyLabel,
  required String sellLabel,
  String? unit,
}) {
  final showSell = sellOnLeft ? isLeft : !isLeft;
  final title = showSell ? sellLabel : buyLabel;
  final name = unit?.trim() ?? '';
  if (name.isEmpty) {
    return title;
  }
  return '$title($name)';
}

/// 卖盘在左时左边是「卖盘 37%」，买盘在左时左边是「买盘 50%」。
MSXDepthProportionSideText msxDepthProportionSideText({
  required bool sellOnLeft,
  required String buyLabel,
  required String sellLabel,
  required String bidPercent,
  required String askPercent,
}) {
  if (sellOnLeft) {
    return MSXDepthProportionSideText(
      left: '$sellLabel $askPercent',
      right: '$bidPercent $buyLabel',
    );
  }
  return MSXDepthProportionSideText(
    left: '$buyLabel $bidPercent',
    right: '$askPercent $sellLabel',
  );
}
