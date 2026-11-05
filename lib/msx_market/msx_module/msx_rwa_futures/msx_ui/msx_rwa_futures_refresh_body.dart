import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 刷新资源属于当前刷新子树，业务 Controller 只返回加载结果。
/// 子树重建或弹窗关闭时释放资源，新子树不会复用尚未解绑的旧刷新控制器。
class MSXRwaFuturesRefreshBody extends StatefulWidget {
  const MSXRwaFuturesRefreshBody({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<bool> Function() onRefresh;
  final Widget child;

  @override
  State<MSXRwaFuturesRefreshBody> createState() =>
      _MSXRwaFuturesRefreshBodyState();
}

class _MSXRwaFuturesRefreshBodyState extends State<MSXRwaFuturesRefreshBody> {
  final _controller = RefreshController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final succeeded = await widget.onRefresh();
      if (!mounted) return;
      if (succeeded) {
        _controller.refreshCompleted();
      } else {
        _controller.refreshFailed();
      }
    } catch (error) {
      // 关闭弹窗后仍要接住请求异常，但不能更新已销毁的刷新通知器。
      logger.w('RWA futures refresh body failed: ${error.runtimeType}');
      if (mounted) _controller.refreshFailed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SmartRefresher(
      controller: _controller,
      enablePullUp: false,
      enablePullDown: true,
      onRefresh: _refresh,
      child: widget.child,
    );
  }
}
