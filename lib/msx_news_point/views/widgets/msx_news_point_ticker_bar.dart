import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_quote_controller.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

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
/// - 页面被覆盖时 TickerMode 关闭，动画自动停止，同时暂停行情订阅，返回后恢复；
/// - 系统关闭动画时退化为可手动横滑的静态列表；
/// - 每项报价单独监听，行情推送只刷新对应标的，不重建整条跑马灯。
class MSXNewsPointTickerBar extends StatefulWidget {
  static const double height = 48;

  final List<MSXNewsPointTickerSymbol> symbols;
  final MSXNewsPointQuoteController quoteController;
  final ValueChanged<MSXNewsPointTickerSymbol> onTap;

  /// 滚动速度（逻辑像素 / 秒）
  final double pixelsPerSecond;

  const MSXNewsPointTickerBar({
    super.key,
    required this.symbols,
    required this.quoteController,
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
  StreamSubscription<Map<String, MSXNewsPointQuote>>? _quoteSubscription;
  ValueListenable<bool>? _tickerModeNotifier;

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
    widget.quoteController.watchCoins(_coinRefs(widget.symbols));
    // 报价到达后价格文字变宽，需要重新测量滚动距离
    _quoteSubscription =
        widget.quoteController.quotes.listen((_) => _scheduleMeasure());
    _scheduleMeasure();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 页面可见性：被其他页面覆盖时 TickerMode 为 false，暂停行情订阅
    final notifier = TickerMode.getNotifier(context);
    if (notifier != _tickerModeNotifier) {
      _tickerModeNotifier?.removeListener(_onTickerModeChanged);
      _tickerModeNotifier = notifier..addListener(_onTickerModeChanged);
    }
  }

  @override
  void didUpdateWidget(covariant MSXNewsPointTickerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldKeys = oldWidget.symbols.map((e) => e.symbolKey).toList();
    final newKeys = widget.symbols.map((e) => e.symbolKey).toList();
    if (!listEquals(oldKeys, newKeys)) {
      widget.quoteController.watchCoins(_coinRefs(widget.symbols));
      _scheduleMeasure();
    }
  }

  @override
  void dispose() {
    _tickerModeNotifier?.removeListener(_onTickerModeChanged);
    _quoteSubscription?.cancel();
    _animation.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  static List<MSXNewsPointCoinRef> _coinRefs(
          List<MSXNewsPointTickerSymbol> symbols) =>
      symbols.map((e) => e.coinRef).toList();

  void _onTickerModeChanged() {
    if (_tickerModeNotifier?.value == true) {
      widget.quoteController.resume();
    } else {
      widget.quoteController.pause();
    }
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
                quoteController: widget.quoteController,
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
  final MSXNewsPointQuoteController quoteController;
  final VoidCallback onTap;

  const _TickerItem({
    required this.symbol,
    required this.quoteController,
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
            // 报价单独监听：轮询结果只刷新本项；coin-data 未返回时展示 hot_us 自带快照。
            // 设计稿：价格前用 +/- 表示涨跌并按涨跌色着色，不再显示趋势图标
            Obx(() {
              final quote =
                  quoteController.quotes[symbol.symbolKey] ?? symbol.snapshot;
              final trend = quote?.trend ?? MSXNewsPointTrend.flat;
              return Text(
                quote?.signedPriceText ?? '--',
                style: TextStyle(
                  color: msxNewsPointTrendColor(context, trend),
                  fontSize: 14,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
