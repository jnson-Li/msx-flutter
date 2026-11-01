import 'package:flutter/foundation.dart';

/// 页面级下单状态：实际请求期间展示 loading，阻止重复提交，不自动重试订单。
class MSXSpotOrderSubmission extends ValueNotifier<bool> {
  MSXSpotOrderSubmission({
    required VoidCallback showLoading,
    required VoidCallback dismissLoading,
  })  : _showLoading = showLoading,
        _dismissLoading = dismissLoading,
        super(false);

  final VoidCallback _showLoading;
  final VoidCallback _dismissLoading;
  bool _disposed = false;
  bool _ownsLoading = false;

  /// 同步求参失败、接口异常和空响应都统一结束 loading，结果回调执行前即释放。
  Future<T?> run<T>(Future<T> Function() request) async {
    if (_disposed || value) return null;
    value = true;
    try {
      _ownsLoading = true;
      _showLoading();
      return await request();
    } finally {
      _finishLoading();
      if (!_disposed) value = false;
    }
  }

  void _finishLoading() {
    if (!_ownsLoading) return;
    _ownsLoading = false;
    _dismissLoading();
  }

  @override
  void dispose() {
    _disposed = true;
    _finishLoading();
    super.dispose();
  }
}
