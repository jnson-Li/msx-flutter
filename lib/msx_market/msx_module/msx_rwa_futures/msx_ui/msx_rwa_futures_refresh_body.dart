import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 刷新资源属于当前刷新子树，业务 Controller 只返回加载结果。
/// 子树重建或弹窗关闭时释放资源，新子树不会复用尚未解绑的旧刷新控制器。
class MSXRwaFuturesRefreshBody extends StatefulWidget {
  const MSXRwaFuturesRefreshBody({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<MSXRwaFuturesRefreshResult> Function() onRefresh;
  final Widget child;

  @override
  State<MSXRwaFuturesRefreshBody> createState() =>
      _MSXRwaFuturesRefreshBodyState();
}

class _MSXRwaFuturesRefreshBodyState extends State<MSXRwaFuturesRefreshBody> {
  final _controller = RefreshController();
  int _requestSequence = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final sequence = ++_requestSequence;
    try {
      final result = await widget.onRefresh();
      if (!mounted || sequence != _requestSequence) return;
      // 被新请求取代或跳过的刷新只收起指示器，不能显示成网络失败。
      switch (result) {
        case MSXRwaFuturesRefreshResult.success:
          _controller.refreshCompleted();
          break;
        case MSXRwaFuturesRefreshResult.failure:
          _controller.refreshFailed();
          break;
        case MSXRwaFuturesRefreshResult.cancelled:
          _controller.refreshToIdle();
          break;
      }
    } catch (error) {
      logger.w('RWA futures refresh body failed: ${error.runtimeType}');
      if (mounted && sequence == _requestSequence) _controller.refreshFailed();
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
