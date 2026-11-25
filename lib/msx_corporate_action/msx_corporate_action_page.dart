import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_controller.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_routers.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_filter_sheet.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_item_card.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_list_footer.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 公司行动主页：个人中心「公司行动」入口的落地页。
///
/// 结构：标题栏 → 顶部 Tabs（进行中 / 已结束，右侧筛选图标）→ 列表区。
/// 两个列表由 [MSXCorporateActionController] 请求 C-1 接口，各自分页、下拉刷新。
class MSXCorporateActionPage extends StatefulWidget {
  const MSXCorporateActionPage({super.key, this.repository});

  /// 测试可注入仓库；为空时使用真实接口
  final MSXCorporateActionRepository? repository;

  /// 顶部 Tab：进行中
  static const ongoingTabIndex = 0;

  /// 顶部 Tab：已结束
  static const endedTabIndex = 1;

  @override
  State<MSXCorporateActionPage> createState() => _MSXCorporateActionPageState();
}

class _MSXCorporateActionPageState extends State<MSXCorporateActionPage> {
  int _tabIndex = MSXCorporateActionPage.ongoingTabIndex;

  /// 页面级 Controller：随页面创建，dispose 时释放，不注册到全局依赖。
  late final MSXCorporateActionController _controller =
      MSXCorporateActionController(repository: widget.repository);

  /// 两个 Tab 各自的下拉刷新 / 上拉加载控制器
  final _ongoingRefresh = RefreshController();
  final _endedRefresh = RefreshController();

  /// 防止快速连点筛选图标重复弹出多个弹层
  bool _filterOpening = false;

  MSXCorporateActionTab get _currentTab =>
      _tabIndex == MSXCorporateActionPage.endedTabIndex
          ? MSXCorporateActionTab.finished
          : MSXCorporateActionTab.ongoing;

  @override
  void initState() {
    super.initState();
    // 首帧后加载默认的「进行中」Tab，已结束 Tab 切换过去时再懒加载
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.ensureLoaded(MSXCorporateActionTab.ongoing);
    });
  }

  @override
  void dispose() {
    _ongoingRefresh.dispose();
    _endedRefresh.dispose();
    _controller.disposeRequests();
    super.dispose();
  }

  RefreshController _refreshOf(MSXCorporateActionTab tab) =>
      tab == MSXCorporateActionTab.ongoing ? _ongoingRefresh : _endedRefresh;

  /// 下拉刷新：保留旧列表直到新数据返回，失败时只提示刷新失败。
  Future<void> _onRefresh(MSXCorporateActionTab tab) async {
    final result = await _controller.reload(tab, showLoading: false);
    if (!mounted || !result.applied) return;
    final refresh = _refreshOf(tab);
    if (result.success) {
      refresh.refreshCompleted(resetFooterState: true);
    } else {
      refresh.refreshFailed();
    }
  }

  /// 上拉加载下一页，按结果更新底部状态。
  ///
  /// 控件一旦被上拉触发就进入加载中，必须在每个分支都收起它，否则底部 loading 会一直转：
  /// - 已经没有下一页（控制器直接返回、没有发请求）：直接标记没有更多；
  /// - 请求已被更新的刷新或筛选替换：不改控件状态，由替换它的那次请求负责；
  /// - 成功且还有下一页：恢复可再次上拉；成功且没有下一页：标记没有更多；
  /// - 失败：标记失败，保持可再次上拉重试。
  /// 「没有更多」「失败」状态在底部都不显示任何内容。
  Future<void> _onLoadMore(MSXCorporateActionTab tab) async {
    final state = _controller.stateOf(tab);
    final refresh = _refreshOf(tab);
    // 在请求前就已知没有下一页（例如列表只有一页）：不发请求，直接收起
    if (!state.hasMore.value) {
      refresh.loadNoData();
      return;
    }
    final result = await _controller.loadMore(tab);
    if (!mounted) return;
    // 请求已被更新的刷新或筛选取代：底部状态由取代它的那次请求负责，这里什么都不能改。
    // 否则过期响应会把底部误标成「没有更多」，而新的第一页其实还有下一页。
    if (result.isStale) return;
    if (!result.applied) {
      // 控制器因护栏直接返回，没有发请求。控件已经被上拉置为「加载中」，必须收起，
      // 否则底部 loading 会一直转：
      // - 翻页进行中被重复触发：由正在进行的那次请求负责收起，这里不动；
      // - 重载（下拉刷新）进行中：本次上拉被拦截，把底部恢复成可再次上拉。
      //   不能留给刷新结束去收：刷新成功只会把「没有更多」恢复成空闲，
      //   不会收起「加载中」；
      // - 其余（已无更多）：标记没有更多。
      if (state.loadingMore) return;
      if (state.reloading) {
        refresh.loadComplete();
      } else {
        refresh.loadNoData();
      }
      return;
    }
    if (!result.success) {
      refresh.loadFailed();
    } else if (result.hasMore) {
      refresh.loadComplete();
    } else {
      refresh.loadNoData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    // 页面骨架：标题栏、顶部 Tabs 与列表区纵向排布
    return Scaffold(
      backgroundColor: colors.bgFirst,
      // 标题栏：返回箭头 + 居中标题；右侧是 20px 规则说明图标，点击进入规则说明页
      appBar: MSXJCAppBar(
        title: l10n.wallet_new_funding_tab_corporate_action,
        actions: [
          GestureDetector(
            key: const ValueKey('corporate_action_rule_button'),
            behavior: HitTestBehavior.opaque,
            // 点击进入规则说明页
            onTap: () => MSXCorporateActionRouters.openRules(context),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: SvgPicture.asset(
                ImagesIconAsset.assetSvgQuestion,
                width: 20,
                height: 20,
                colorFilter:
                    ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 顶部 Tabs：16 号中粗文案，选中项带 16×3 下划线，右侧筛选图标
          MSXTabs(
            key: const ValueKey('corporate_action_tabs'),
            size: MSXTabsSize.size16,
            items: [
              MSXTabItem(text: l10n.in_progress),
              MSXTabItem(text: l10n.ended),
            ],
            selectedIndex: _tabIndex,
            suffix: MSXTabsSuffix.icon,
            onSuffix: _openFilter,
            onChanged: (index) {
              setState(() => _tabIndex = index);
              // 切换到未加载过的 Tab 时才请求（已结束 Tab 懒加载）
              _controller.ensureLoaded(_currentTab);
            },
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  /// 打开筛选弹层：确认后应用条件并重新请求；关闭或点遮罩放弃修改，保持原有条件。
  Future<void> _openFilter() async {
    if (_filterOpening) return;
    _filterOpening = true;
    try {
      final result = await showMSXCorporateActionFilterSheet(
        context,
        initial: _controller.filter,
      );
      if (!mounted || result == null) return;
      // 条件变化才会请求；当前 Tab 立即重载，另一个 Tab 切换过去时再加载
      final tab = _currentTab;
      final changed = result != _controller.filter;
      await _controller.applyFilter(result, visibleTab: tab);
      // 筛选前列表可能已翻到最后一页，底部还停在「没有更多」；筛选后的第一页若还有下一页，
      // 必须把底部恢复成可再次上拉，否则上拉永远触发不了翻页。只重置当前可见的 Tab，
      // 另一个 Tab 切换过去时会按新条件重新加载，那时它自己的控件由刷新流程处理。
      if (changed && mounted) _refreshOf(tab).resetNoData();
    } finally {
      _filterOpening = false;
    }
  }

  /// 列表区：按当前 Tab 的加载状态展示加载中、失败重试、空状态或记录列表。
  /// 只监听当前 Tab 的状态，另一个 Tab 的刷新不会重建这里。
  Widget _buildBody() {
    final isEnded = _tabIndex == MSXCorporateActionPage.endedTabIndex;
    final tab = _currentTab;
    final state = _controller.stateOf(tab);
    return Obx(() {
      final kind = state.loadKind.value;
      final items = state.items.toList();
      // 只在确实还有下一页时才启用上拉加载：没有下一页时控件不会进入「加载中」，
      // 底部也就不会闪出 loading（只有一页或已翻到最后一页时都是这种情况）
      final canLoadMore = items.isNotEmpty && state.hasMore.value;
      if (kind == MSXCorporateActionLoadKind.loading && items.isEmpty) {
        return _buildLoading(isEnded: isEnded);
      }
      if (kind == MSXCorporateActionLoadKind.failed && items.isEmpty) {
        return _buildFailed(tab: tab, isEnded: isEnded);
      }
      // 空列表也放进 SmartRefresher，保证空状态下仍可下拉刷新
      return SmartRefresher(
        key: ValueKey(isEnded
            ? 'corporate_action_ended_refresher'
            : 'corporate_action_ongoing_refresher'),
        controller: _refreshOf(tab),
        enablePullDown: true,
        enablePullUp: canLoadMore,
        // 上拉加载底部：只在加载下一页时显示 Logo loading，没有文案，也没有「没有更多」
        footer: const MSXCorporateActionListFooter(),
        onRefresh: () => _onRefresh(tab),
        onLoading: () => _onLoadMore(tab),
        child: items.isEmpty
            ? SingleChildScrollView(child: _buildEmpty(isEnded: isEnded))
            : _buildList(
                key: ValueKey(isEnded
                    ? 'corporate_action_ended_list'
                    : 'corporate_action_ongoing_list'),
                items: items,
              ),
      );
    });
  }

  /// 首次加载中：居中的 Logo loading（项目全局统一的加载动画，不再用系统转圈）
  Widget _buildLoading({required bool isEnded}) {
    return Center(
      key: ValueKey(isEnded
          ? 'corporate_action_ended_loading'
          : 'corporate_action_ongoing_loading'),
      child: const MSXLogoLoadingIndicator(),
    );
  }

  /// 加载失败：无网络插画 + 「加载失败」+ 「重新加载」按钮，点击按钮重试
  Widget _buildFailed({
    required MSXCorporateActionTab tab,
    required bool isEnded,
  }) {
    final l10n = context.l10n();
    return Padding(
      key: ValueKey(isEnded
          ? 'corporate_action_ended_failed'
          : 'corporate_action_ongoing_failed'),
      padding: const EdgeInsets.only(top: 80),
      child: MSXEmpty(
        type: MSXEmptyType.network,
        size: MSXEmptySize.small,
        title: l10n.wallet_new_funding_load_failed,
        showDescription: false,
        buttonLabel: l10n.reload_again,
        onButtonTap: () => _controller.reload(tab),
      ),
    );
  }

  /// 空状态（Figma「Empty 空状态」）：56 订单插画 + 14 中粗标题 + 12 次要色描述，
  /// 内容水平边距 48，距列表区顶部 80；进行中与已结束标题不同，描述相同。
  Widget _buildEmpty({required bool isEnded}) {
    final l10n = context.l10n();
    return Padding(
      key: ValueKey(isEnded
          ? 'corporate_action_ended_empty'
          : 'corporate_action_ongoing_empty'),
      padding: const EdgeInsets.only(top: 80),
      child: MSXEmpty(
        type: MSXEmptyType.order,
        size: MSXEmptySize.small,
        showButton: false,
        title: isEnded
            ? l10n.corporate_action_empty_ended_title
            : l10n.corporate_action_empty_ongoing_title,
        description: l10n.corporate_action_empty_description,
      ),
    );
  }

  /// 记录列表：每条记录后跟一条 1px 分割线（包含最后一条，与设计稿一致）
  Widget _buildList({
    required Key key,
    required List<MSXCorporateActionItem> items,
  }) {
    final colors = context.cvColors();
    return ListView.builder(
      key: key,
      padding: EdgeInsets.zero,
      itemCount: items.length,
      itemBuilder: (context, index) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 点击整条记录进入详情页
          InkWell(
            key: ValueKey('corporate_action_tap_${items[index].id}'),
            onTap: () =>
                MSXCorporateActionRouters.openDetail(context, items[index]),
            child: MSXCorporateActionItemCard(item: items[index]),
          ),
          MSXCommonDividerLine(lineHeight: 1, color: colors.borderSubtle),
        ],
      ),
    );
  }
}
