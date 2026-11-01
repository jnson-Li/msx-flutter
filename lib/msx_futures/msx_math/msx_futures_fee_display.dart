import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';

/// 订单汇总使用列表接口的 totalDeductFee，不能用逐笔 deductFee 替代。
/// 仅 totalDeductFee 为 null 时回退原手续费，零值和空字符串均不额外过滤。
String formatFuturesOrderFee({
  required MSXFuturesOrderModel order,
  required String fallbackText,
}) {
  final amount = order.totalDeductFee;
  if (amount == null) return fallbackText;
  final coin = order.deductCoin?.toUpperCase();
  return coin == null ? amount : '$amount $coin';
}

/// 抵扣金额和币种必须成对展示；任一字段缺失时保留原手续费文本。
/// 仅将展示币种转为大写，金额沿用接口精度，不作换算或额外舍入。
String formatFuturesFee({
  required String fallbackText,
  String? deductFee,
  String? deductCoin,
}) {
  if (deductFee != null && deductCoin != null) {
    return '$deductFee ${deductCoin.toUpperCase()}';
  }
  return fallbackText;
}
