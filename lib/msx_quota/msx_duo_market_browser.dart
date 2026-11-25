import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_title.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_k_line/msx_controller/msx_mini_k_line_market_controller.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_mini_k_line_widget.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';
import 'package:visibility_detector/visibility_detector.dart';

@immutable
class MSXDuoMarketSelection {
  const MSXDuoMarketSelection(this.type, this.symbol, this.initPrice);
  final MSXKlineMarketType type;
  final String symbol;
  final String? initPrice;
}

/// 只在行情主页面的宽屏列表接管选择；抽屉、搜索等复用列表保留原路由。
void msxOpenQuotaDetail(
  BuildContext context, {
  required MSXKlineMarketType type,
  required String symbol,
  String? initPrice,
}) {
  final scope = context.dependOnInheritedWidgetOfExactType<_MarketScope>();
  final selection = MSXDuoMarketSelection(type, symbol, initPrice);
  if (scope != null && scope.wide) {
    scope.select(selection);
  } else {
    context.push(MSXRouterManifest.kLineMainPage(
      type: type,
      symbol: symbol,
      initPrice: initPrice,
    ));
  }
}

class _MarketScope extends InheritedWidget {
  const _MarketScope(
      {required this.wide, required this.select, required super.child});
  final bool wide;
  final ValueChanged<MSXDuoMarketSelection> select;
  @override
  bool updateShouldNotify(_MarketScope oldWidget) => oldWidget.wide != wide;
}

class MSXDuoMarketBrowser extends StatefulWidget {
  const MSXDuoMarketBrowser(
      {super.key,
      required this.child,
      this.detailBuilder,
      this.previewChartBuilder});
  final Widget child;
  /// 测试仅隔离行情图表，预览标题及跳转仍走真实接线。
  final Widget Function(MSXDuoMarketSelection)? previewChartBuilder;

  /// 图表边界允许测试隔离行情服务，生产环境使用原有迷你 K 线。
  final Widget Function(BuildContext, MSXDuoMarketSelection)? detailBuilder;
  @override
  State<MSXDuoMarketBrowser> createState() => _MSXDuoMarketBrowserState();
}

class _MSXDuoMarketBrowserState extends State<MSXDuoMarketBrowser> {
  MSXDuoMarketSelection? _selection;
  bool _visible = true;
  final _visibilityKey = UniqueKey();

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final wide = MSXDuoLayout.twoPane(context, constraints);
        final selection = _selection;
        return VisibilityDetector(
          key: _visibilityKey,
          onVisibilityChanged: (info) {
            final visible = info.visibleFraction > .5;
            if (mounted && visible != _visible) {
              setState(() => _visible = visible);
            }
          },
          child: _MarketScope(
            wide: wide,
            select: (value) => setState(() => _selection = value),
            child: MSXDuoSplitView(
              primaryWidth: 420,
              primary: widget.child,
              secondary: !wide || !_visible || selection == null
                  ? const _MarketPreviewEmpty()
                  : widget.detailBuilder?.call(context, selection) ??
                      _MarketDetail(
                        key: ValueKey(
                            '${selection.type.value}:${selection.symbol}'),
                        selection: selection,
                        chartBuilder: widget.previewChartBuilder,
                      ),
              compactBuilder: (context, list, detail) => list,
            ),
          ),
        );
      });
}

/// 未选择交易对时提供文字引导，图标仅装饰，不表现为一个可点击的控件。
class _MarketPreviewEmpty extends StatelessWidget {
  const _MarketPreviewEmpty();

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 普通内屏居中展示提示；视口被键盘压缩时可滚动，避免大字号提示溢出。
    // 仅替换空状态，选中交易对后的图表、路由和离屏资源释放保持原接线。
    return Center(
      key: const ValueKey('market-preview-empty'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ExcludeSemantics(
              child: Icon(Icons.candlestick_chart_outlined,
                  size: 40, color: colors.textThird)),
          const SizedBox(height: 16),
          Text(context.l10n().copytrade_choose_symbol,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecond)),
          const SizedBox(height: 8),
          Text(context.l10n().market_preview_select_hint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: colors.textThird)),
        ]),
      ),
    );
  }
}

class _MarketDetail extends StatefulWidget {
  const _MarketDetail({super.key, required this.selection, this.chartBuilder});
  final MSXDuoMarketSelection selection;
  final Widget Function(MSXDuoMarketSelection)? chartBuilder;
  @override
  State<_MarketDetail> createState() => _MarketDetailState();
}

class _MarketDetailState extends State<_MarketDetail> {
  final _controller = MSXMiniKlineMarketController();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final header = MSXDuoMarketPreviewHeader(
            selection: widget.selection,
            onOpen: () => context.push(
              MSXRouterManifest.kLineMainPage(
                type: widget.selection.type,
                symbol: widget.selection.symbol,
                initPrice: widget.selection.initPrice,
              ),
            ),
          );
          // 只给当前预览指定高度，沿用同一图表 State/行情仓储；标题按真实高度排版，
          // 剩余视口扣除周期栏后全部给主图，不再沿用手机迷你图的固定 204。
          Widget chart(double mainHeight) => SizedBox(
                height: mainHeight + MSXMiniKlineWidget.intervalHeaderHeight,
                child: widget.chartBuilder?.call(widget.selection) ??
                    MSXMiniKlineWidget(
                      controller: _controller,
                      marketType: widget.selection.type.value,
                      symbol: widget.selection.symbol,
                      isOpen: true,
                      isTop: true,
                      mainChartHeight: mainHeight,
                    ),
              );
          if (!constraints.hasBoundedHeight) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(children: [
                header,
                chart(MSXMiniKlineWidget.defaultMainChartHeight)
              ]),
            );
          }
          // 顶部与左侧内容区对齐，不额外留白；小窗口或键盘压缩视口时
          // 主图至少保留原迷你图高度，通过局部滚动查看，
          // 避免强行缩小坐标和周期按钮；普通内屏则铺满标题下方的可用空间。
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(children: [
              header,
              Expanded(
                  child: LayoutBuilder(
                      builder: (context, viewport) => SingleChildScrollView(
                            child: chart(math.max(
                              MSXMiniKlineWidget.defaultMainChartHeight,
                              viewport.maxHeight -
                                  MSXMiniKlineWidget.intervalHeaderHeight,
                            )),
                          ))),
            ]),
          );
        },
      );
}

/// 预览标题与原 K 线展示规则一致，原始标识保持不变。
class MSXDuoMarketPreviewHeader extends StatelessWidget {
  const MSXDuoMarketPreviewHeader({
    super.key,
    required this.selection,
    required this.onOpen,
  });
  final MSXDuoMarketSelection selection;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final type = selection.type;
    final title =
        type == MSXKlineMarketType.stock ||
            type == MSXKlineMarketType.rwaFutures
        ? msxRwaKlineTitle(
            selection.symbol,
            showSlash: type == MSXKlineMarketType.stock,
          )
        : type.getSliderViewShowName(selection.symbol);
    return ListTile(
      // 预览头部使用紧凑工具栏，仍保留至少 44 的完整详情入口点击高度。
      minTileHeight: 44,
      title: Text(title),
      trailing: const Icon(Icons.open_in_new),
      onTap: onOpen,
    );
  }
}
