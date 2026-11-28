import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_announcement_repository.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_information_controller.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_announcement_detail_page.dart';
import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_news_point/views/msx_news_point_page.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

export 'package:msx/msx_home/msx_new/msx_service/msx_home_information_controller.dart';

/// 12px 与首页导航之间的留白随标签一起吸顶。
class MSXHomeInformationHeader extends SliverPersistentHeaderDelegate {
  MSXHomeInformationHeader(
    this.controller, {
    this.onSelect,
    this.docked = false,
    this.topInset = 0,
  });
  final MSXHomeInformationController controller;
  final ValueChanged<int>? onSelect;
  final bool docked;
  final double topInset;
  @override
  double get minExtent => 50 + topInset;
  @override
  double get maxExtent => 50 + topInset;
  @override
  bool shouldRebuild(covariant MSXHomeInformationHeader oldDelegate) =>
      oldDelegate.controller != controller ||
      oldDelegate.onSelect != onSelect ||
      oldDelegate.docked != docked ||
      oldDelegate.topInset != topInset;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => MSXHomeInformationSwipe(
          controller: controller,
          onSelect: onSelect,
          child: Container(
            key: Key(
                docked ? 'home_information_dock' : 'home_information_header'),
            height: 50 + topInset,
            color: context.cvColors().whiteBlack,
            padding: EdgeInsets.only(top: 12 + topInset),
            child: Container(
              decoration: BoxDecoration(
                color: context.cvColors().whiteBlack,
                border: Border(
                  bottom: BorderSide(
                    color: context.cvColors().borderStrong,
                    width: 0.5,
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _tab(context, context.l10n().home_announcement, 0),
                  const SizedBox(width: 16),
                  _tab(context, context.l10n().news_m_point_title, 1),
                ],
              ),
            ),
          )),
    );
  }

  Widget _tab(BuildContext context, String text, int index) => InkWell(
        onTap: () {
          controller.select(index);
          onSelect?.call(index);
        },
        child: Text(
          text,
          style: (controller.selected == index
                  ? context.cvColors().textFirst
                  : context.cvColors().textThird)
              .s16W500,
        ),
      );
}

/// 仅在资讯栏接近导航栏时增加避让，避免未吸顶时留下空白。
class MSXHomeInformationHeaderSliver extends StatelessWidget {
  const MSXHomeInformationHeaderSliver({
    super.key,
    required this.controller,
    required this.scrollController,
    required this.cardsKey,
    this.topInset = 0,
  });

  final MSXHomeInformationController controller;
  final ScrollController scrollController;
  final GlobalKey cardsKey;
  final double topInset;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: scrollController,
        builder: (context, _) {
          final cards = cardsKey.currentContext?.findRenderObject();
          final cardsHeight = cards is RenderBox && cards.hasSize
              ? cards.size.height
              : 0.0;
          final offset = scrollController.hasClients ? scrollController.offset : 0.0;
          final inset = cardsHeight > 0
              ? (topInset - cardsHeight + offset).clamp(0.0, topInset)
              : 0.0;
          return SliverPersistentHeader(
            pinned: true,
            delegate: MSXHomeInformationHeader(controller, topInset: inset),
          );
        },
      );
}

/// 横向子列表和轮播优先接收手势，空白及正文区域的横滑用于切换资讯标签。
class MSXHomeInformationSwipe extends StatefulWidget {
  const MSXHomeInformationSwipe(
      {super.key,
      required this.controller,
      required this.child,
      this.onSelect});
  final MSXHomeInformationController controller;
  final Widget child;
  final ValueChanged<int>? onSelect;

  @override
  State<MSXHomeInformationSwipe> createState() =>
      _MSXHomeInformationSwipeState();
}

class _MSXHomeInformationSwipeState extends State<MSXHomeInformationSwipe> {
  double _distance = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: (_) => _distance = 0,
        onHorizontalDragUpdate: (details) => _distance += details.delta.dx,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          final direction = _distance.abs() >= 50
              ? _distance
              : (velocity.abs() >= 400 ? velocity : 0);
          if (direction < 0 && widget.controller.selected == 0) {
            final next = widget.controller.adjacentCategory(1);
            if (next != null) {
              widget.controller.loadAnnouncements(target: next);
            } else {
              widget.controller.select(1);
              widget.onSelect?.call(1);
            }
          } else if (direction > 0 && widget.controller.selected == 0) {
            final previous = widget.controller.adjacentCategory(-1);
            if (previous != null)
              widget.controller.loadAnnouncements(target: previous);
          } else if (direction > 0 && widget.controller.selected == 1) {
            widget.controller.select(0);
            widget.onSelect?.call(0);
          }
          _distance = 0;
        },
        onHorizontalDragCancel: () => _distance = 0,
        child: widget.child,
      );
}

/// 首屏将资讯入口放在可见区域底部，到达真实标题后交还给滚动布局。
class MSXHomeInformationDock extends StatefulWidget {
  const MSXHomeInformationDock({
    super.key,
    required this.controller,
    required this.scrollController,
    required this.cardsKey,
    required this.child,
  });
  final MSXHomeInformationController controller;
  final ScrollController scrollController;
  final GlobalKey cardsKey;
  final Widget child;

  @override
  State<MSXHomeInformationDock> createState() => _MSXHomeInformationDockState();
}

class _MSXHomeInformationDockState extends State<MSXHomeInformationDock> {
  bool _remeasureScheduled = false;
  bool _loadMoreScheduled = false;
  StreamSubscription<MSXLanChangeNotify>? _languageSubscription;

  bool _onContentSizeChanged(SizeChangedLayoutNotification notification) {
    if (!_remeasureScheduled) {
      _remeasureScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _remeasureScheduled = false;
        if (mounted) setState(() {});
      });
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
    _languageSubscription = eventBus.on<MSXLanChangeNotify>().listen((_) {
      widget.controller.reloadForLanguage();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant MSXHomeInformationDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_onScroll);
      widget.scrollController.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    _languageSubscription?.cancel();
    super.dispose();
  }

  bool get _canLoadMore {
    final controller = widget.controller;
    if (!widget.scrollController.hasClients ||
        controller.selected != 0 ||
        controller.noticeLoading ||
        controller.noticeFailed ||
        !controller.hasMoreNotices ||
        controller.notices.isEmpty) {
      return false;
    }
    final position = widget.scrollController.position;
    return position.maxScrollExtent > 0 && position.extentAfter <= 16;
  }

  void _onScroll() {
    if (_loadMoreScheduled || !_canLoadMore) return;
    _loadMoreScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMoreScheduled = false;
      if (mounted && _canLoadMore) {
        unawaited(widget.controller.loadMoreAnnouncements());
      }
    });
  }

  void _revealInformation(int index) {
    final box = widget.cardsKey.currentContext?.findRenderObject();
    if (box is! RenderBox ||
        !box.hasSize ||
        !widget.scrollController.hasClients) {
      return;
    }
    final position = widget.scrollController.position;
    final destination = box.size.height.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    widget.scrollController.animateTo(
      destination,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedBuilder(
            animation: widget.scrollController,
            child: widget.child,
            builder: (context, child) {
              final box = widget.cardsKey.currentContext?.findRenderObject();
              final cardHeight =
                  box is RenderBox && box.hasSize ? box.size.height : null;
              final offset = widget.scrollController.hasClients
                  ? widget.scrollController.offset
                  : 0.0;
              final showDock = cardHeight == null ||
                  cardHeight - offset >= constraints.maxHeight - 50;
              return NotificationListener<SizeChangedLayoutNotification>(
                onNotification: _onContentSizeChanged,
                child: Stack(
                  children: [
                    child!,
                    if (showDock)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: MSXHomeInformationHeader(
                          widget.controller,
                          docked: true,
                          onSelect: _revealInformation,
                        ).build(context, 0, false),
                      ),
                  ],
                ),
              );
            },
          );
        },
      );
}

/// 内容短于一屏时仍保留吸顶所需的滚动范围，切换分类不会回拉首页。
class MSXHomeInformationContentSliver extends StatelessWidget {
  const MSXHomeInformationContentSliver({super.key, required this.controller});
  final MSXHomeInformationController controller;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (context, constraints) => SliverToBoxAdapter(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.viewportMainAxisExtent - 50)
                  .clamp(0.0, double.infinity),
            ),
            child: _MSXHomeInformationPager(controller: controller),
          ),
        ),
      );
}

class _MSXHomeInformationPager extends StatefulWidget {
  const _MSXHomeInformationPager({required this.controller});
  final MSXHomeInformationController controller;

  @override
  State<_MSXHomeInformationPager> createState() =>
      _MSXHomeInformationPagerState();
}

class _MSXHomeInformationPagerState extends State<_MSXHomeInformationPager>
    with SingleTickerProviderStateMixin {
  // 内容跟手只走 AnimatedBuilder，不再每帧 setState 整页，避免上方分类 Tab 被拖拽动画反复重建。
  late final AnimationController _page = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.controller.selected.toDouble())
    ..addStatusListener(_onStatus);
  final _pageKeys = [GlobalKey(), GlobalKey()];
  late int _base = widget.controller.selected;
  late int _observedSelection = widget.controller.selected;
  bool _moving = false;
  bool _settling = false;
  bool _dragging = false;
  bool _keepNews = false;
  int _categoryDirection = 0;
  MSXHomeAnnouncementCategory? _previewCategory;
  double _width = 1;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSelectionChanged);
  }

  @override
  void didUpdateWidget(covariant _MSXHomeInformationPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onSelectionChanged);
      widget.controller.addListener(_onSelectionChanged);
      _page.value = widget.controller.selected.toDouble();
      _base = widget.controller.selected;
      _observedSelection = widget.controller.selected;
    }
  }

  void _onSelectionChanged() {
    final selection = widget.controller.selected;
    if (selection == _observedSelection) return;
    _observedSelection = selection;
    if (_settling || !mounted) return;
    final target = selection.toDouble();
    if ((_page.value - target).abs() < 0.001) return;
    if (selection == 1) _keepNews = true;
    setState(() => _moving = true);
    _page.animateTo(target, curve: Curves.easeOutCubic);
  }

  void _onStatus(AnimationStatus status) {
    if (!mounted ||
        _dragging ||
        (status != AnimationStatus.completed &&
            status != AnimationStatus.dismissed)) {
      return;
    }
    if (_categoryDirection != 0) {
      final category = _page.value >= 0.5 ? _previewCategory : null;
      _settling = true;
      _categoryDirection = 0;
      _previewCategory = null;
      _dragging = true;
      _page.value = 0;
      _dragging = false;
      if (category != null) {
        unawaited(widget.controller.loadAnnouncements(target: category));
      }
      _settling = false;
      setState(() => _moving = false);
      return;
    }
    final target = _page.value.round();
    _settling = true;
    if (widget.controller.selected != target) {
      widget.controller.select(target);
    }
    _settling = false;
    setState(() {
      _base = target;
      _moving = false;
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSelectionChanged);
    _page.dispose();
    super.dispose();
  }

  Widget _content(int index, {MSXHomeAnnouncementCategory? preview}) =>
      KeyedSubtree(
        key: preview == null
            ? _pageKeys[index]
            : ValueKey('announcement_preview_${preview.id}'),
        child: TickerMode(
          enabled:
              index != 1 || _base == 1 || (_moving && _categoryDirection == 0),
          child: MSXHomeInformationBody(
            controller: widget.controller,
            pageIndex: index,
            previewCategory: preview,
            showCategoryTabs: false,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          _width = constraints.maxWidth;
          final other = 1 - _base;
          final showCategoryTabs =
              _base == 0 || _categoryDirection != 0 || (_moving && _base == 1);
          // 分类 Tab 叠在内容横滑层之上且不在 GestureDetector 内，避免左滑切页与胶囊条抢手势。
          return ClipRect(
            child: Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: (_) {
                    _page.stop();
                    _dragging = true;
                    setState(() => _moving = true);
                  },
                  onHorizontalDragUpdate: (details) {
                    if (_width <= 0) return;
                    if (_base == 0 &&
                        _page.value == 0 &&
                        _categoryDirection == 0) {
                      final direction = details.delta.dx < 0 ? 1 : -1;
                      final category =
                          widget.controller.adjacentCategory(direction);
                      if (category != null) {
                        setState(() {
                          _categoryDirection = direction;
                          _previewCategory = category;
                        });
                      }
                    }
                    if (_categoryDirection != 0) {
                      _page.value = (_page.value -
                              details.delta.dx * _categoryDirection / _width)
                          .clamp(0.0, 1.0);
                    } else {
                      if (_base == 0 && details.delta.dx < 0 && !_keepNews) {
                        setState(() => _keepNews = true);
                      }
                      _page.value = (_page.value - details.delta.dx / _width)
                          .clamp(0.0, 1.0);
                    }
                  },
                  onHorizontalDragEnd: (details) {
                    _dragging = false;
                    final velocity = details.primaryVelocity ?? 0;
                    final target = velocity.abs() >= 400
                        ? (_categoryDirection != 0
                            ? (velocity * _categoryDirection < 0 ? 1 : 0)
                            : (velocity < 0 ? 1 : 0))
                        : _page.value.round();
                    _page.animateTo(target.toDouble(),
                        curve: Curves.easeOutCubic);
                    if ((_page.value - target).abs() < 0.001) {
                      _onStatus(target == 0
                          ? AnimationStatus.dismissed
                          : AnimationStatus.completed);
                    }
                  },
                  onHorizontalDragCancel: () {
                    _dragging = false;
                    if ((_page.value - _base).abs() < 0.001) {
                      _onStatus(_base == 0
                          ? AnimationStatus.dismissed
                          : AnimationStatus.completed);
                    } else {
                      _page.animateTo(_base.toDouble(),
                          curve: Curves.easeOutCubic);
                    }
                  },
                  child: AnimatedBuilder(
                    animation: _page,
                    builder: (context, _) => Stack(
                      children: [
                        Transform.translate(
                          offset: Offset(
                              (_categoryDirection != 0
                                      ? -_categoryDirection * _page.value
                                      : _base - _page.value) *
                                  _width,
                              0),
                          child: _content(_base),
                        ),
                        if (_moving && _categoryDirection != 0)
                          Positioned(
                            top: 0,
                            left:
                                _categoryDirection * (1 - _page.value) * _width,
                            width: _width,
                            child: _content(0, preview: _previewCategory),
                          ),
                        if (_base == 0 && _keepNews)
                          Positioned(
                            top: 0,
                            left: (_categoryDirection != 0
                                    ? 1
                                    : 1 - _page.value) *
                                _width,
                            width: _width,
                            child: _content(1),
                          ),
                        if (_base == 1 && _moving)
                          Positioned(
                            top: 0,
                            left: (other - _page.value) * _width,
                            width: _width,
                            child: _content(other),
                          ),
                      ],
                    ),
                  ),
                ),
                if (showCategoryTabs)
                  Positioned(
                    top: 8,
                    left: 16,
                    width: _width - 32,
                    child: AnimatedBuilder(
                      animation: _page,
                      child: AnimatedBuilder(
                        animation: widget.controller,
                        builder: (context, _) {
                          if (widget.controller.categories.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return _AnnouncementCategoryTabs(
                            controller: widget.controller,
                            selectedId: widget.controller.category?.id,
                          );
                        },
                      ),
                      builder: (context, child) {
                        // 公告页（含分类横滑）Tab 固定；从麦点滑回时跟手滑入。
                        final dx = (_base == 0 || _categoryDirection != 0)
                            ? 0.0
                            : -_page.value * _width;
                        return Transform.translate(
                          offset: Offset(dx, 0),
                          child: child,
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      );
}

class MSXHomeInformationBody extends StatelessWidget {
  const MSXHomeInformationBody(
      {super.key,
      required this.controller,
      this.pageIndex,
      this.previewCategory,
      this.showCategoryTabs = true});
  final MSXHomeInformationController controller;
  final int? pageIndex;
  final MSXHomeAnnouncementCategory? previewCategory;
  final bool showCategoryTabs;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          if ((pageIndex ?? controller.selected) == 0) {
            return _announcements(context);
          }
          return MSXNewsPointPage(
            key: ValueKey('home_news_${controller.newsRevision}'),
            embedded: true,
            repository: controller.newsRepository,
          );
        },
      );
  Widget _announcements(BuildContext context) {
    // 横滑预览优先读目标分类缓存，避免滑入过程中一律显示 loading。
    final preview = previewCategory;
    final previewCache =
        preview == null ? null : controller.cachedNoticesOf(preview.id);
    final displayNotices = preview != null
        ? (previewCache ?? const <MSXHomeAnnouncement>[])
        : controller.notices;
    final showBlockingLoading = preview != null
        ? previewCache == null
        : (controller.noticeLoading && controller.notices.isEmpty);
    final categorySlug = (preview ?? controller.category)?.slug ?? '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Pager 将分类条叠在手势层外，这里只保留等高占位，避免正文顶到胶囊条下方。
        if (controller.categories.isNotEmpty)
          if (showCategoryTabs)
            _AnnouncementCategoryTabs(
              controller: controller,
              selectedId: (preview ?? controller.category)?.id,
            )
          else
            const SizedBox(height: 30),
        if (showBlockingLoading)
          const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: MSXLogoLoadingIndicator()))
        else if (displayNotices.isEmpty)
          Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                  child: InkWell(
                onTap: preview == null && controller.noticeFailed
                    ? () => controller.loadAnnouncements()
                    : null,
                child: Text(preview == null && controller.noticeFailed
                    ? context.l10n().news_point_load_failed
                    : context.l10n().news_point_empty),
              )))
        else
          for (final notice in displayNotices)
            InkWell(
              onTap: notice.id.trim().isEmpty
                  ? null
                  : () {
                      Navigator.of(context).push(MSXPerformancePageRoute(
                        builder: (_) => MSXHomeAnnouncementDetailPage(
                          notice: notice,
                          categorySlug: categorySlug,
                          repository: controller.announcementRepository,
                        ),
                      ));
                    },
              child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                              color: context.cvColors().borderStrong,
                              width: 0.5))),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(notice.title,
                            style: context.cvColors().textFirst.s14W500),
                        const SizedBox(height: 8),
                        Text(
                            MSXNewsPointTimeHelper.formatAbsolute(
                                notice.publishTime),
                            style: context.cvColors().textThird.s12W400),
                      ])),
            ),
        if (preview == null &&
            controller.notices.isNotEmpty &&
            controller.noticeLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: MSXLogoLoadingIndicator()),
          )
        else if (preview == null &&
            controller.notices.isNotEmpty &&
            controller.noticeFailed)
          Center(
            child: TextButton(
              onPressed: controller.loadMoreAnnouncements,
              child: Text(context.l10n().news_point_load_failed),
            ),
          ),
      ]),
    );
  }
}

class _AnnouncementCategoryTabs extends StatefulWidget {
  const _AnnouncementCategoryTabs(
      {required this.controller, required this.selectedId});
  final MSXHomeInformationController controller;
  final int? selectedId;

  @override
  State<_AnnouncementCategoryTabs> createState() =>
      _AnnouncementCategoryTabsState();
}

class _AnnouncementCategoryTabsState extends State<_AnnouncementCategoryTabs> {
  final _scroll = ScrollController();
  final _keys = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _revealSelected();
  }

  @override
  void didUpdateWidget(covariant _AnnouncementCategoryTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId != widget.selectedId) _revealSelected();
  }

  void _revealSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final object =
          _keys[widget.selectedId]?.currentContext?.findRenderObject();
      final viewport =
          _scroll.position.context.notificationContext?.findRenderObject();
      if (object is! RenderBox ||
          viewport is! RenderBox ||
          !object.attached ||
          !viewport.attached ||
          !object.hasSize ||
          !viewport.hasSize) {
        return;
      }
      final itemLeft = object.localToGlobal(Offset.zero).dx;
      final viewportLeft = viewport.localToGlobal(Offset.zero).dx;
      final itemRight = itemLeft + object.size.width;
      final viewportRight = viewportLeft + viewport.size.width;
      if (itemLeft >= viewportLeft && itemRight <= viewportRight) return;
      // 超长分类无法完整落入视口时只贴左缘，避免 alignment 0/1 来回校正造成抖动。
      final alignment =
          object.size.width >= viewport.size.width || itemLeft < viewportLeft
              ? 0.0
              : 1.0;
      _scroll.position.ensureVisible(
        object,
        alignment: alignment,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        child: Row(children: [
          for (final item in widget.controller.categories)
            InkWell(
              key: _keys.putIfAbsent(item.id, () => GlobalKey()),
              onTap: () => widget.controller.loadAnnouncements(target: item),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: item.id == widget.selectedId
                      ? (MSXAppInfoManager().isDark()
                          ? context.cvColors().bgCommonQuaternary
                          : context.cvColors().bgSecond)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(item.name,
                    style: (item.id == widget.selectedId
                            ? context.cvColors().textFirst
                            : context.cvColors().textThird)
                        .s12W400),
              ),
            ),
        ]),
      );
}
