/// 与 RN 一致，WS 不可用不作为 HTTP 下单的阻断条件。
/// 可读取状态保留原协议值；读取异常时记录诊断并省略字段，不伪造连接状态。
void addFuturesOrderWebSocketMetadata({
  required Map<String, dynamic> params,
  required String Function() readStatus,
  required void Function(Object, StackTrace) onUnavailable,
}) {
  try {
    params['futuresUserWSStatus'] = readStatus();
  } catch (error, stackTrace) {
    onUnavailable(error, stackTrace);
  }
}
