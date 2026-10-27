import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

/// 当前委托按订单 ID 合并推送：未完成状态插入或更新，其余状态移除。
/// 不修改输入列表，避免页面共享引用；时间缺失的订单排在末尾。
List<MSXSpotOrderInfo> applySpotOrderUpdate(
  List<MSXSpotOrderInfo> current,
  MSXSpotOrderInfo incoming,
) {
  final result = List<MSXSpotOrderInfo>.from(current);
  final id = incoming.orderId;
  if (id == null || id.isEmpty) return result;
  if (incoming.state == 'NEW' || incoming.state == 'PARTIALLY_FILLED') {
    final index = result.indexWhere((order) => order.orderId == id);
    if (index < 0) {
      result.add(incoming);
    } else {
      result[index] = incoming;
    }
    result.sort((a, b) {
      if (a.time == null) return b.time == null ? 0 : 1;
      if (b.time == null) return -1;
      return b.time!.compareTo(a.time!);
    });
  } else {
    result.removeWhere((order) => order.orderId == id);
  }
  return result;
}
