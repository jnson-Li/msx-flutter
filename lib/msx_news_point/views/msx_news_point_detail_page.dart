import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_detail_controller.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_quote_controller.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_watch_controller.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_link_handler.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_html_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_immersive_scaffold.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_related_symbols.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_state_view.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_text_group.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_share_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 麦点文章详情页面
///
/// 两种结构由后端下发决定：标准结构（白底 AppBar，中间显示「麦点」）与沉浸式结构（通栏头图 + 导航渐变），
/// 沉浸式头图加载失败时整页降级为标准结构。正文统一为六段：
/// 标题 → 来源 · 时间 → 标签 → 关联标的 → 富文本正文 → 相关文章，后四项缺失时整块不渲染、不留间距。
class MSXNewsPointDetailPage extends StatefulWidget {
  final int articleId;

  /// 数据仓库、行情与自选数据源，缺省使用真实实现；单测注入假数据源
  final MSXNewsPointRepository? repository;
  final MSXNewsPointQuoteSource? quoteSource;
  final MSXNewsPointWatchStore? watchStore;

  /// 沉浸式头图构建器，仅供单测模拟图片加载失败
  @visibleForTesting
  final MSXNewsPointCoverBuilder? coverBuilder;

  const MSXNewsPointDetailPage({
    Key? key,
    required this.articleId,
    this.repository,
    this.quoteSource,
    this.watchStore,
    this.coverBuilder,
  }) : super(key: key);

  @override
  State<MSXNewsPointDetailPage> createState() => _MSXNewsPointDetailPageState();
}

class _MSXNewsPointDetailPageState extends State<MSXNewsPointDetailPage> {
  late final String controllerTag;
  late final MSXNewsPointDetailController controller;
  late final MSXNewsPointQuoteController quoteController;
  late final MSXNewsPointWatchController watchController;
  Worker? _detailWorker;

  /// 页面可见性：被其他页面覆盖时为 false，用于暂停关联标的行情轮询
  ValueListenable<bool>? _tickerModeNotifier;

  /// 沉浸式头图加载失败后降级为标准结构
  bool _coverFailed = false;

  @override
  void initState() {
    super.initState();
    // 使用文章 ID 与实例区分 Controller tag，相关文章连续打开同一篇时也不会互相覆盖
    controllerTag =
        'news_point_detail_${widget.articleId}_${identityHashCode(this)}';
    controller = Get.put(
      MSXNewsPointDetailController(repository: widget.repository),
      tag: controllerTag,
    );
    quoteController = Get.put(
      MSXNewsPointQuoteController(source: widget.quoteSource),
      tag: controllerTag,
    );
    watchController = Get.put(
      MSXNewsPointWatchController(store: widget.watchStore),
      tag: controllerTag,
    );
    // 详情返回后按关联标的轮询行情：全部类型按各自 coin_type 请求 coin-data
    _detailWorker = ever<MSXNewsPointDetailModel?>(controller.detail, (detail) {
      quoteController
          .watchCoins(detail?.relatedSymbols.map((e) => e.coinRef) ?? const []);
    });
    controller.loadDetail(widget.articleId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 进入 K 线等页面后详情被覆盖，暂停行情轮询；返回后立即补拉并恢复
    final notifier = TickerMode.getNotifier(context);
    if (notifier != _tickerModeNotifier) {
      _tickerModeNotifier?.removeListener(_onTickerModeChanged);
      _tickerModeNotifier = notifier..addListener(_onTickerModeChanged);
    }
  }

  void _onTickerModeChanged() {
    if (_tickerModeNotifier?.value == true) {
      quoteController.resume();
    } else {
      quoteController.pause();
    }
  }

  @override
  void dispose() {
    _tickerModeNotifier?.removeListener(_onTickerModeChanged);
    _detailWorker?.dispose();
    Get.delete<MSXNewsPointWatchController>(tag: controllerTag);
    Get.delete<MSXNewsPointQuoteController>(tag: controllerTag);
    Get.delete<MSXNewsPointDetailController>(tag: controllerTag);
    super.dispose();
  }

  /// 分享：弹出麦点文章详情分享底部弹窗（支持 Telegram、X、复制、更多）
  void _share(MSXNewsPointDetailModel detail) {
    showMSXNewsPointShareBottomSheet(
      context,
      articleId: detail.id,
      articleAlias: detail.alias,
      categorySlug: detail.classKey,
      articleTitle: detail.title,
    );
  }

  /// 关联标的点击：按标的类型进入对应 K 线页（美股现货 / 币币现货 / U 本位合约 / RWA 合约）
  void _openSymbol(MSXNewsPointRelatedSymbol symbol) {
    final quote = quoteController.quotes[symbol.quoteKey] ?? symbol.snapshot;
    // K 线 symbol 统一转为 `xxx_usdt`（小写、截掉符号后缀），规则见 MSXNewsPointHelper.klineSymbol
    final klineSymbol = MSXNewsPointHelper.klineSymbol(symbol.symbol);
    if (klineSymbol.isEmpty) return;
    context.push(MSXRouterManifest.kLineMainPage(
      type: msxNewsPointKlineMarketType(symbol.coinType),
      symbol: klineSymbol,
      initPrice: quote?.priceText ?? '--',
    ));
  }

  /// 自选切换：按标的类型分发到对应市场自选仓库，成功提示与 K 线页一致，
  /// 失败时控制器已回滚星标
  Future<void> _toggleWatch(MSXNewsPointRelatedSymbol symbol) async {
    final l10n = context.l10n();
    final result = await watchController.toggle(symbol.symbol, symbol.coinType);
    if (!mounted || result == null) return;
    XCMToast.success(
        result ? l10n.collect_success : l10n.cancel_collect_success);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    return Obx(() {
      final detail = controller.detail.value;
      final loaded = !controller.isLoading.value &&
          !controller.isError.value &&
          detail != null;
      final cover = detail?.immersiveCoverUrl;

      // 沉浸式：仅在详情加载成功、后端下发沉浸式且头图未加载失败时使用
      if (loaded &&
          detail.detailStyle == MSXNewsPointDetailStyle.immersive &&
          cover != null &&
          !_coverFailed) {
        return Scaffold(
          backgroundColor: colors.bgFirst,
          body: MSXNewsPointImmersiveScaffold(
            coverUrl: cover,
            onShare: () => _share(detail),
            onCoverError: () => setState(() => _coverFailed = true),
            coverBuilder: widget.coverBuilder,
            child: _buildContent(detail),
          ),
        );
      }

      return Scaffold(
        backgroundColor: colors.bgFirst,
        appBar: MSXJCAppBar(
          title: context.l10n().news_m_point_title,
          backgroundColor: colors.bgFirst,
          actions: [
            if (loaded)
              // 分享：设计稿 Share 图标，复用项目内同款 share_network.svg
              IconButton(
                onPressed: () => _share(detail),
                icon: SvgPicture.asset(
                  ImagesIconAsset.assetSvgShareNetwork,
                  width: 20,
                  height: 20,
                  colorFilter:
                      ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
                ),
              ),
          ],
        ),
        body: _buildStandardBody(detail),
      );
    });
  }

  /// 标准结构正文区：加载中骨架屏 / 失败重试 / 正文滚动区
  Widget _buildStandardBody(MSXNewsPointDetailModel? detail) {
    if (controller.isLoading.value) {
      return const MSXNewsPointSkeletonWidget(isDetail: true);
    }
    if (controller.isError.value || detail == null) {
      return Center(
        child: MSXNewsPointStateView.error(
          context,
          onRetry: () => controller.loadDetail(widget.articleId),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 16),
      child: _buildContent(detail),
    );
  }

  /// 六段式正文：两种结构共用
  Widget _buildContent(MSXNewsPointDetailModel detail) {
    final colors = context.cvColors();
    final subtitle = [
      detail.source,
      MSXNewsPointTimeHelper.formatAbsolute(detail.ctime),
    ].where((e) => e != null && e.isNotEmpty).join(' · ');

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 40 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 标题：最多 3 行
          Text(
            detail.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.textFirst,
              fontSize: 18,
              height: 1.3,
              fontWeight: FontWeight.w600,
            ),
          ),
          // 2. 来源 · 发布时间
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                  color: colors.textSecond, fontSize: 12, height: 1.3),
            ),
          ],
          // 3. 标签：浅灰全圆角胶囊，可换行
          if (detail.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in detail.tags)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: colors.btnSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                          color: colors.textSecond, fontSize: 12, height: 1.3),
                    ),
                  ),
              ],
            ),
          ],
          // 4. 关联标的：行情与自选
          if (detail.relatedSymbols.isNotEmpty) ...[
            const SizedBox(height: 16),
            MSXNewsPointRelatedSymbols(
              symbols: detail.relatedSymbols,
              quoteController: quoteController,
              watchController: watchController,
              onSymbolTap: _openSymbol,
              onWatchTap: _toggleWatch,
            ),
          ],
          // 5. 富文本正文
          const SizedBox(height: 16),
          MSXNewsPointHtmlWidget(
            html: detail.contentHtml,
            onTapUrl: (url) =>
                msxNewsPointHandleLinkTap(context, url, detail.title),
          ),
          // 6. 相关文章：浅灰圆角卡内多条标题，点击打开新的详情页
          Obx(() {
            final related = controller.relatedArticles.toList();
            if (related.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 设计稿：正文与相关文章标题间距 40，标题与列表间距 16
                const SizedBox(height: 40),
                Text(
                  context.l10n().news_point_related_articles,
                  style: TextStyle(
                    color: colors.textFirst,
                    fontSize: 20,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                MSXNewsPointTextGroup(
                  items: related,
                  onItemTap: (item) =>
                      MSXNewsPointRouters.openDetail(context, item.articleId),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
