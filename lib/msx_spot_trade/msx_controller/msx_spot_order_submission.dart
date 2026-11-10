import 'package:msx/msx_common/logger.dart';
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

  /// 先关闭 loading 再显示错误反馈；有反馈回调时，等待回调结束才允许再次提交。
  Future<T?> run<T>(
    Future<T> Function() request, {
    Future<void> Function(Object error)? onFailure,
  }) async {
    if (_disposed || value) return null;
    value = true;
    try {
      _ownsLoading = true;
      _showLoading();
      return await request();
    } catch (error) {
      if (onFailure == null) rethrow;
      _finishLoading();
      if (!_disposed) {
        try {
          await onFailure(error);
        } catch (feedbackError) {
          logger.e('现货下单失败反馈异常 type=${feedbackError.runtimeType}');
        }
      }
      return null;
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
