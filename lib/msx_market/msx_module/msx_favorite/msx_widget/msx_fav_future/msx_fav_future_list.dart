import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_future_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_edit_entrance_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_future/msx_fav_future_empty_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_future/msx_fav_future_list_item.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_quota_shimmer_widget.dart';
import 'package:msx/msx_widgets/msx_quote_list_placeholder.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

void _msxFavFutureNoopRetry() {}

class MSXFavFutureList extends StatefulWidget {
  const MSXFavFutureList({
    super.key,
    required this.index,
    this.controllerBuilder,
  });

  /// 页面索引
  final int index;

  /// 测试注入控制器。生产环境为空，仍由列表自己创建。
  final MSXFavFutureController Function()? controllerBuilder;

  @override
  State<MSXFavFutureList> createState() => MSX_FavFutureListState();
}

class MSX_FavFutureListState extends State<MSXFavFutureList>
    with AutomaticKeepAliveClientMixin, LifecycleAware, LifecycleMixin {
  /// 页面控制器
  late MSXFavFutureController controller;

  /// 下拉刷新控制器
  late RefreshController refreshController;

  /// 页面是否已执行LifecycleEvent.push
  bool isPushed = false;

  /// 同一类型只注册一个控制器。后创建的列表接管删除权，
  /// 避免先建新页再销毁旧页时，旧页把新页正在使用的控制器关掉。
  static int _nextListOwner = 0;
  static int? _listOwner;
  late final int _listOwnerId;

  bool get _ownsListController => _listOwner == _listOwnerId;

  @override
  void initState() {
    // LifecycleMixin 在 super.initState 里立刻派发 push。控制器和删除权必须先就绪，
    // 否则这次 push 会落空，旧列表随后销毁时也会停掉新列表的订阅。
    refreshController = RefreshController();
    controller = Get.isRegistered<MSXFavFutureController>()
        ? Get.find<MSXFavFutureController>()
        : Get.put<MSXFavFutureController>(
            widget.controllerBuilder?.call() ?? MSXFavFutureController(),
          );
    _listOwnerId = ++_nextListOwner;
    _listOwner = _listOwnerId;
    super.initState();
    favLog("[FavListFuture] MSXFavFutureList initState");
  }

  @override
  void dispose() {
    // pop 由 LifecycleMixin 在 super.dispose 里派发。只有当前持有者才能停订阅并注销。
    super.dispose();

    favLog("[FavListFuture] MSXFavFutureList dispose");
    if (_ownsListController) {
      if (Get.isRegistered<MSXFavFutureController>() &&
          identical(Get.find<MSXFavFutureController>(), controller)) {
        Get.delete<MSXFavFutureController>();
      }
      if (_listOwner == _listOwnerId) {
        _listOwner = null;
      }
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    favLog("[FavListFuture] onLifecycleEvent: $event");
    if (!_ownsListController || !Get.isRegistered<MSXFavFutureController>()) {
      return;
    }
    final MSXFavFutureController c = Get.find<MSXFavFutureController>();
    if (!identical(c, controller)) return;
    controller = c;


    switch (event) {
      case LifecycleEvent.push:
        isPushed = true;
        c.refreshData(forceRefresh: true);
        c.startWsFollow();
        break;
      case LifecycleEvent.visible:
        c.startWsFollow();
        if (isPushed) {
          isPushed = false;
          return;
        }
        refreshController.refreshCompleted();
        c.isRefreshing = false;
        c.refreshData(forceRefresh: true);
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        c.stopWsFollow();
        break;
      case LifecycleEvent.pop:
        c.stopWsFollow();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Column(
      children: [
        GetBuilder(
          id: MSXFavFutureController.optionalListUpdate,
          builder: (MSXFavFutureController c) {
            return _buildChrome(c);
          },
        ),
        Expanded(
          child: SmartRefresher(
            controller: refreshController,
            enablePullUp: false,
            enablePullDown: true,
            onRefresh: () async {
              controller.refreshData(completeCallback: () {
                refreshController.refreshCompleted();
              });
            },
            child: GetBuilder(
              id: MSXFavFutureController.waitingStatusChange,
              builder: (MSXFavFutureController c) {
                return c.isWaiting
                    ? const MSXFavQuotaShimmerWidget()
                    : _createDataReadyView();
              },
            ),
          ),
        )
      ],
    );
  }

  /// 数据ready后的视图，未ready时显示骨架视图MSXQuotaShimmerWidget
  Widget _createDataReadyView() {
    return GetBuilder(
      id: MSXFavFutureController.optionalListUpdate,
      builder: (MSXFavFutureController c) {
        if (c.loadFailed && c.listData.isEmpty) {
          return MSXQuoteListPlaceholder(
            failed: true,
            onRetry: () => c.refreshData(forceRefresh: true),
          );
        }
        if (c.listData.isEmpty) {
          return const MSXQuoteListPlaceholder(
            failed: false,
            onRetry: _msxFavFutureNoopRetry,
          );
        }
        if (c.isOptionalEmpty == true) {
          return _createEmptyListView();
        }
        return _createListView();
      },
    );
  }

  /// 有收藏时带编辑入口。失败或空列表只留排序表头，推荐卡片仍让出气泡高度。
  Widget _buildChrome(MSXFavFutureController c) {
    final recommend = !c.isWaiting &&
        !c.loadFailed &&
        c.isOptionalEmpty == true &&
        c.listData.isNotEmpty;
    if (c.isWaiting || recommend) {
      return const SizedBox(height: 44);
    }
    final hasFavorites = c.listData.isNotEmpty && c.isOptionalEmpty != true;
    return Column(
      children: [
        if (hasFavorites)
          MSXFavEditEntranceWidget(
            index: widget.index,
            top: 8,
            bottom: 8,
          ),
        MSXFavListHeader(
          isPopup: false,
          sortTypeCallback: (value) {
            c.sortList(value);
          },
        ),
      ],
    );
  }

  /// 空数据视图
  Widget _createEmptyListView() {
    return const MSXFavFutureEmptyWidget();
  }

  /// 行情列表
  Widget _createListView() {
    return MediaQuery.removePadding(
      removeTop: true,
      context: context,
      child: GetBuilder(
          id: MSXFavFutureController.convertCoinUnitChange,
          builder: (MSXFavFutureController c) {
          return ListView.builder(
            itemExtent: 60,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: c.listData.length,
            itemBuilder: _itemBuilder,
          );
        }
      ),
    );
  }

  /// 行情列表Item，长按可弹出
  Widget? _itemBuilder(BuildContext context, int index) {
    return MSXFavFutureListItem(
      bean: controller.listData[index],
      index: index,
    );
  }

  @override
  bool get wantKeepAlive => true;
}
