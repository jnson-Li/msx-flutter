import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

/// 首次加载时模拟图标、标的代码和价格，超出视口的占位在边缘裁切。
class MSXNewsPointTickerSkeleton extends StatelessWidget {
  const MSXNewsPointTickerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final placeholder = colors.borderSubtle;

    Widget block(double width, double height, double radius) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: placeholder,
            borderRadius: BorderRadius.circular(radius),
          ),
        );

    return ColoredBox(
      color: colors.bgSecond,
      child: ClipRect(
        child: OverflowBox(
          alignment: AlignmentDirectional.centerStart,
          minWidth: 0,
          maxWidth: double.infinity,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 4; i++) ...[
                const SizedBox(width: 12),
                block(24, 24, 12),
                const SizedBox(width: 8),
                block(44, 12, 4),
                const SizedBox(width: 16),
                block(48, 12, 4),
                const SizedBox(width: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 涨跌方向对应颜色：涨跌色跟随用户「绿涨红跌 / 红涨绿跌」设置，平盘为中性色
Color msxNewsPointTrendColor(BuildContext context, MSXNewsPointTrend trend) {
  final colors = context.cvColors();
  switch (trend) {
    case MSXNewsPointTrend.up:
      return colors.positive;
    case MSXNewsPointTrend.down:
      return colors.negative;
    case MSXNewsPointTrend.flat:
      return colors.textSecond;
  }
}

/// 麦点行情跑马灯
///
/// - 内容超出屏宽时连续无缝横向滚动（两份内容首尾拼接），手指按下暂停、抬起恢复；
/// - 页面被覆盖时 TickerMode 关闭，动画自动停止；
/// - 系统关闭动画时退化为可手动横滑的静态列表；
/// - 标的代码、图标、价格与涨跌全部来自 `hot_us` 接口（由首页控制器每 10 秒轮询），
///   本组件只负责展示，不再单独请求行情。
class MSXNewsPointTickerBar extends StatefulWidget {
  static const double height = 48;

  final List<MSXNewsPointTickerSymbol> symbols;
  final ValueChanged<MSXNewsPointTickerSymbol> onTap;

  /// 滚动速度（逻辑像素 / 秒）
  final double pixelsPerSecond;

  const MSXNewsPointTickerBar({
    super.key,
    required this.symbols,
    required this.onTap,
    this.pixelsPerSecond = 30,
  });

  @override
  State<MSXNewsPointTickerBar> createState() => _MSXNewsPointTickerBarState();
}

class _MSXNewsPointTickerBarState extends State<MSXNewsPointTickerBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _contentKey = GlobalKey();

  /// 单份内容宽度；为 0 表示无需滚动
  double _contentWidth = 0;
  bool _measureScheduled = false;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(vsync: this)
      ..addListener(() {
        if (_contentWidth <= 0 || !_scrollController.hasClients) return;
        _scrollController.jumpTo(_animation.value * _contentWidth);
      });
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant MSXNewsPointTickerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 轮询返回新的价格 / 涨跌后文字宽度可能变化，内容有差异时重新测量滚动距离
    if (!_sameSymbols(oldWidget.symbols, widget.symbols)) {
      _scheduleMeasure();
    }
  }

  static bool _sameSymbols(
      List<MSXNewsPointTickerSymbol> a, List<MSXNewsPointTickerSymbol> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!a[i].sameContentAs(b[i])) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _animation.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool get _animationsDisabled => MediaQuery.disableAnimationsOf(context);

  void _scheduleMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (mounted) _measure();
    });
  }

  /// 测量单份内容宽度：超出可视宽度才启动滚动，速度恒定
  void _measure() {
    final contentBox =
        _contentKey.currentContext?.findRenderObject() as RenderBox?;
    final viewportBox = context.findRenderObject() as RenderBox?;
    if (contentBox == null || viewportBox == null || !contentBox.hasSize) {
      return;
    }
    final width = contentBox.size.width;
    final shouldScroll = !_animationsDisabled && width > viewportBox.size.width;

    if (!shouldScroll) {
      final wasScrolling = _contentWidth > 0;
      _contentWidth = 0;
      _animation.stop();
      if (_scrollController.hasClients && !_animationsDisabled) {
        _scrollController.jumpTo(0);
      }
      // 仅在滚动状态切换时重建，避免每次报价推送都刷新整条
      if (wasScrolling) setState(() {});
      return;
    }
    if (width == _contentWidth && _animation.isAnimating) return;

    final wasStatic = _contentWidth <= 0;
    _contentWidth = width;
    _animation.duration =
        Duration(milliseconds: (width / widget.pixelsPerSecond * 1000).round());
    if (wasStatic) setState(() {});
    _animation.repeat();
  }

  void _pause() => _animation.stop();

  void _resume() {
    if (_contentWidth > 0 && !_animation.isAnimating) _animation.repeat();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.symbols.isEmpty) return const SizedBox.shrink();
    final colors = context.cvColors();
    final scrolling = _contentWidth > 0;
    final manual = _animationsDisabled;

    Widget content({Key? key}) => Row(
          key: key,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final symbol in widget.symbols)
              _TickerItem(
                symbol: symbol,
                onTap: () => widget.onTap(symbol),
              ),
          ],
        );

    return Container(
      height: MSXNewsPointTickerBar.height,
      color: colors.bgSecond,
      child: Listener(
        onPointerDown: (_) => _pause(),
        onPointerUp: (_) => _resume(),
        onPointerCancel: (_) => _resume(),
        child: SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: manual
              ? const BouncingScrollPhysics()
              : const NeverScrollableScrollPhysics(),
          child: Row(
            children: [
              content(key: _contentKey),
              // 第二份内容只在滚动时出现，用于首尾无缝衔接
              if (scrolling) content(),
            ],
          ),
        ),
      ),
    );
  }
}

/// 单个标的：图标 + 代码 + 最新价 + 趋势图标，价格与趋势同色
/// 设计稿尺寸：左右各 12（相邻标的间距 24）、图标 24、图标与代码 8、代码与价格 16、价格与趋势图标 8
class _TickerItem extends StatelessWidget {
  final MSXNewsPointTickerSymbol symbol;
  final VoidCallback onTap;

  const _TickerItem({
    required this.symbol,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 图标按当前主题选择浅色 / 深色版本
            MSXQuotaCoinIcon(
                logo: symbol.logoFor(
                    dark: Theme.of(context).brightness == Brightness.dark),
                symbol: symbol.displaySymbol,
                size: 24),
            const SizedBox(width: 8),
            Text(
              symbol.displaySymbol,
              style: TextStyle(
                color: colors.textFirst,
                fontSize: 14,
                height: 1.3,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 16),
            // 价格与涨跌取 hot_us 返回的快照；无有效价格时展示 `--`。
            // 设计稿：价格前用 +/- 表示涨跌并按涨跌色着色，不再显示趋势图标
            Text(
              symbol.snapshot?.signedPriceText ?? '--',
              style: TextStyle(
                color: msxNewsPointTrendColor(
                    context, symbol.snapshot?.trend ?? MSXNewsPointTrend.flat),
                fontSize: 14,
                height: 1.3,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
