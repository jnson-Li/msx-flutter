import 'package:dartx/dartx.dart';

/// 分享类型
enum MSXFuturesShareType {
  /// 1：持仓页面，
  position(1),

  /// 2：历史委托
  history(2),

  /// 3：多个仓位
  multiple(3),

  /// 分享带单员主页
  leader(4);

  final int value;

  const MSXFuturesShareType(this.value);

  static MSXFuturesShareType? fromString(dynamic value) =>
      MSXFuturesShareType.values.firstOrNullWhere((element) => element.value == value);
}
