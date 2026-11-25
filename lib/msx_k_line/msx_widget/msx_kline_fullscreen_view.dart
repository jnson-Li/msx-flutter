import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_navigation_safe_area.dart';

/// 全屏 K 线的导航及安全区外壳。退出由路由/页面状态完成，不依赖窗口变成竖屏。
class MSXKlineFullscreenView extends StatefulWidget {
  const MSXKlineFullscreenView({
    super.key,
    required this.header,
    required this.body,
    required this.onBeforeExit,
    this.onExitFullscreen,
  });

  final Widget header;
  final Widget body;
  final VoidCallback onBeforeExit;
  final VoidCallback? onExitFullscreen;

  @override
  State<MSXKlineFullscreenView> createState() => _MSXKlineFullscreenViewState();
}

class _MSXKlineFullscreenViewState extends State<MSXKlineFullscreenView> {
  bool _closing = false;

  void _exit() {
    if (_closing) return;
    _closing = true;
    widget.onBeforeExit();
    if (widget.onExitFullscreen != null) {
      widget.onExitFullscreen!();
    } else {
      context.popHybrid();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Duo 的系统区域可能在任意一侧；先消费真实安全区，再放置固定可见的返回按钮。
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        body: SafeArea(
          // 外层消费系统安全区；导航额外留白，图表保持原有横向空间。
          child: Column(children: [
            MSXNavigationSafeArea(
              includeTop: false,
              child: Row(children: [
                IconButton(
                  key: const ValueKey('kline-fullscreen-exit'),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44),
                  onPressed: _exit,
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(child: widget.header),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: widget.body,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
