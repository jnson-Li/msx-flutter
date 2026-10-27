/// 将下单参数的同步求值异常与异步请求异常统一交给调用方处理。
/// loading 必须先于结果回调关闭，避免成功后的刷新或错误处理再次抛错时留下遮罩。
/// 本入口不重试、不改变请求结果，避免异常时重复提交交易。
Future<T> runFuturesOrderRequest<T>({
  required Future<T> Function() request,
  required void Function() showLoading,
  required void Function() dismissLoading,
}) async {
  try {
    showLoading();
    return await request();
  } finally {
    dismissLoading();
  }
}
