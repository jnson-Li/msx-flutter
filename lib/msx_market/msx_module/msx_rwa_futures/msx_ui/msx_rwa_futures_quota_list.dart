import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_title.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_future_quota_header.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_item.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_popup_item.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_widgets/msx_quote_list_placeholder.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_refresh_body.dart';

/// RWA 合约单个二级板块的列表。有三级板块时在表头上方展示胶囊筛选。
class MSXRwaFuturesQuotaList extends StatefulWidget {
  const MSXRwaFuturesQuotaList({
    super.key,
    required this.index,
    required this.tabBean,
    this.isPopup = false,
    this.inputKey,
    this.pageTag,
    this.onSymbolSelected,
    this.controllerFactory,
  });

  final int index;
  final MSXQuotaItemModel tabBean;

  /// 弹层内点击回传交易对，长按收藏只留在行情页。
  final bool isPopup;
  final String? inputKey;

  /// 行情页 controller 标签，用来接收同一页的 tickers 推送。
  final String? pageTag;
  final ValueChanged<String>? onSymbolSelected;

  @visibleForTesting
  final MSXRwaFuturesQuotaListController Function()? controllerFactory;

  @override
  State<MSXRwaFuturesQuotaList> createState() => _MSXRwaFuturesQuotaListState();
}

class _MSXRwaFuturesQuotaListState extends State<MSXRwaFuturesQuotaList>
    with TickerProviderStateMixin {
  /// 收藏气泡打开时高亮对应行，关掉气泡后清除。
  int? _pressedIndex;

  // 每个列表实例独占业务 Controller；刷新资源另由刷新子树持有，
  // 列表和刷新子树各自按挂载生命周期释放，避免弹层重入或 Tab 过渡时交叉解绑。
  static int _nextControllerId = 0;
  late final String _controllerTag =
      'rwa_futures_quota_${widget.inputKey ?? 'main'}_${_nextControllerId++}';

  TabController? _subplateController;

  @override
  void initState() {
    super.initState();
    final controller = Get.put<MSXRwaFuturesQuotaListController>(
      widget.controllerFactory?.call() ??
          MSXRwaFuturesQuotaListController(
            tabBean: widget.tabBean,
            index: widget.index,
            pageTag: widget.pageTag,
            preferCachedCatalog: widget.isPopup,
          ),
      tag: _controllerTag,
    );
    if (controller.subplates.isNotEmpty) {
      _subplateController = TabController(
        length: controller.subplates.length,
        vsync: this,
      );
    }
  }

  @override
  void didUpdateWidget(covariant MSXRwaFuturesQuotaList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabBean.id != widget.tabBean.id ||
        !Get.isRegistered<MSXRwaFuturesQuotaListController>(
          tag: _controllerTag,
        )) {
      return;
    }
    // 语言切换后板块名会更新，胶囊数量不变时只替换文案，保留当前选中项。
    final controller =
        Get.find<MSXRwaFuturesQuotaListController>(tag: _controllerTag);
    final next = widget.tabBean.subplates ?? const <MSXQuotaItemModel>[];
    if (next.length != controller.subplates.length) {
      return;
    }
    final selectedId = controller.currentSubplate?.id;
    controller.subplates
      ..clear()
      ..addAll(next);
    for (final plate in controller.subplates) {
      if (plate.id == selectedId) {
        controller.currentSubplate = plate;
        break;
      }
    }
    controller.update([MSXRwaFuturesQuotaListController.listUpdate]);
  }

  @override
  void dispose() {
    _subplateController?.dispose();
    if (Get.isRegistered<MSXRwaFuturesQuotaListController>(
      tag: _controllerTag,
    )) {
      Get.delete<MSXRwaFuturesQuotaListController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXRwaFuturesQuotaListController>(
      tag: _controllerTag,
      autoRemove: false, // 外层 State 是唯一所有者，GetBuilder 只负责监听。
      id: MSXRwaFuturesQuotaListController.listUpdate,
      builder: (controller) {
        return Column(
          children: [
            if (controller.subplates.isNotEmpty) _buildSubplates(controller),
            MSXFutureQuotaHeader(
              isPopup: widget.isPopup,
              sortTypeCallback: controller.sortData,
            ),
            Expanded(child: _buildBody(controller)),
          ],
        );
      },
    );
  }

  /// 二级胶囊：高 28，内边距左右 10、上下 5.5，间距 8，字重 500。
  /// 交易页和 K 线详情弹层底色是浮层色，不再单独铺页面底，避免二级 Tab 出一条色带。
  Widget _buildSubplates(MSXRwaFuturesQuotaListController controller) {
    final tabController = _subplateController;
    if (tabController == null) {
      return const SizedBox();
    }
    return Container(
      height: 36,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: widget.isPopup ? null : context.cvColors().bgFirst,
      child: SizedBox(
        height: 28,
        width: double.infinity,
        child: TabBar(
          controller: tabController,
          dividerHeight: 0,
          indicatorWeight: 0,
          tabAlignment: TabAlignment.start,
          isScrollable: true,
          indicatorSize: TabBarIndicatorSize.label,
          indicator: BoxDecoration(
            color: context.cvColors().container,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
          ),
          labelColor: context.cvColors().textFirst,
          labelStyle: context.cvColors().textFirst.s12W500,
          unselectedLabelColor: context.cvColors().textThird,
          unselectedLabelStyle: context.cvColors().textThird.s12W500,
          labelPadding: const EdgeInsets.only(right: 8),
          onTap: (index) {
            controller.selectSubplate(controller.subplates[index]);
          },
          tabs: controller.subplates
              .map((item) => msxQuotaCapsuleTab(item.name ?? ''))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildBody(MSXRwaFuturesQuotaListController controller) {
    if (controller.isLoading && controller.listData.isEmpty) {
      // 弹层骨架用浮层底色，和普通合约打开时的 loading 一致。
      return MSXSpotListSkeleton(
        showTabHeader: false,
        isPopup: widget.isPopup,
      );
    }
    return MSXRwaFuturesRefreshBody(
      onRefresh: () => controller.refreshData(force: true, notifyPeers: true),
      child: controller.listData.isEmpty
          ? MSXQuoteListPlaceholder(
              failed: controller.loadFailed,
              onRetry: () => controller.refreshData(
                force: true,
                notifyPeers: true,
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.only(
                bottom:
                    widget.isPopup ? MediaQuery.paddingOf(context).bottom : 80,
              ),
              itemExtent: widget.isPopup ? 56 : 60,
              itemCount: controller.listData.length,
              itemBuilder: (context, index) {
                final bean = controller.listData[index];
                if (widget.isPopup) {
                  return MSXRwaFuturesQuotaPopupItem(
                    bean: bean,
                    onTap: () => _onItemTap(context, bean),
                    onToggleFavorite: () => _toggleFavorite(controller, bean),
                  );
                }
                return GestureDetector(
                  onTap: () => _onItemTap(context, bean),
                  onLongPressStart: (details) =>
                      _handleLongPress(context, index, details, bean),
                  child: MSXRwaFuturesQuotaItem(
                    bean: bean,
                    convertCoinUnit: controller.convertCoinUnit,
                    highlighted: _pressedIndex == index,
                  ),
                );
              },
            ),
    );
  }

  /// 弹层收藏星直接加入或取消当前 RWA 合约自选。
  void _toggleFavorite(
    MSXRwaFuturesQuotaListController controller,
    MSXFuturesQuotaListBean bean,
  ) {
    final symbol = bean.symbol;
    if (symbol == null || symbol.isEmpty) {
      return;
    }
    controller.changeOptional(symbol, type: bean.isOptional == true ? 1 : 0);
  }

  /// 弹层里只切换当前详情；行情页点击才进入 K 线。
  void _onItemTap(BuildContext context, MSXFuturesQuotaListBean bean) {
    final selected = msxRwaPopupSymbol(widget.isPopup, bean.symbol);
    if (selected != null) {
      widget.onSymbolSelected?.call(selected);
      return;
    }
    _openDetail(context, bean);
  }

  /// RWA 合约详情走共用 K 线页，marketType 为 rwaFutures（12），symbol 用列表交易对。
  void _openDetail(BuildContext context, MSXFuturesQuotaListBean bean) {
    final symbol = bean.symbol;
    if (symbol == null || symbol.isEmpty) {
      return;
    }
    context.push(
      MSXRouterManifest.kLineMainPage(
        type: MSXKlineMarketType.rwaFutures,
        symbol: symbol,
      ),
    );
  }

  /// 长按弹出收藏气泡。已收藏时再次点击改为取消，和合约行情列表一致。
  void _handleLongPress(
    BuildContext context,
    int index,
    LongPressStartDetails details,
    MSXFuturesQuotaListBean bean,
  ) {
    final controller =
        Get.find<MSXRwaFuturesQuotaListController>(tag: _controllerTag);
    final addedText = context.l10n().collect_success;
    final removedText = context.l10n().cancel_collect_success;
    final itemTop = details.globalPosition.dy - details.localPosition.dy;
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final statusBarHeight = window.viewPadding.top / window.devicePixelRatio;
    setState(() {
      _pressedIndex = index;
    });
    showSpotItemSelectedDialog(
      context: context,
      isOptionalPage: false,
      isAddOptional: bean.isOptional != true,
      symbol: bean.symbol,
      top: itemTop - statusBarHeight,
    ).then((value) async {
      if (mounted) {
        setState(() {
          _pressedIndex = null;
        });
      }
      if (value == null || !mounted) {
        return;
      }
      final result = value['item'] as List<dynamic>;
      final symbol = result[0] as String? ?? '';
      final type = result[2] == true ? 0 : 1;
      final saved = await controller.changeOptional(symbol, type: type);
      if (!mounted || !saved) {
        return;
      }
      XCMToast.success(type == 0 ? addedText : removedText);
    });
  }
}
