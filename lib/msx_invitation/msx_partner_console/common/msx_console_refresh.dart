import 'package:flutter/widgets.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 代理商中心统一的下拉刷新样式。
class MSXConsoleRefresh extends StatefulWidget {
  const MSXConsoleRefresh(
      {super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<MSXConsoleRefresh> createState() => _MSXConsoleRefreshState();
}

class _MSXConsoleRefreshState extends State<MSXConsoleRefresh> {
  final RefreshController _controller = RefreshController();

  Future<void> _refresh() async {
    try {
      await widget.onRefresh();
      if (mounted) _controller.refreshCompleted();
    } catch (_) {
      if (mounted) _controller.refreshFailed();
      rethrow;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SmartRefresher(
        controller: _controller,
        header: const MSXLogoRefreshHeader(),
        onRefresh: _refresh,
        child: widget.child,
      );
}
