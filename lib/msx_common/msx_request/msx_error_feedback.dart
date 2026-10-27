/// 记录同一个异常是否已向用户提示或处理鉴权；弱引用避免长期保留请求和凭证。
class MSXErrorFeedback {
  static final _handled = Expando<bool>('userErrorFeedback');

  static void markHandled(Object error) {
    if (error is Exception || error is Error) _handled[error] = true;
  }

  static bool wasHandled(Object error) =>
      (error is Exception || error is Error) && _handled[error] == true;
}
