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
  });

  /// 页面索引
  final int index;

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

  @override
  void initState() {
    super.initState();

    refreshController = RefreshController();
    if (!Get.isRegistered<MSXFavFutureController>()) {
      MSXFavFutureController vc = MSXFavFutureController();
      controller = Get.put<MSXFavFutureController>(vc);
    }
    favLog("[FavListFuture] MSXFavFutureList initState");
  }

  @override
  void dispose() {
    super.dispose();

    favLog("[FavListFuture] MSXFavFutureList dispose");
    Get.delete<MSXFavFutureController>();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    favLog("[FavListFuture] onLifecycleEvent: $event");

    final MSXFavFutureController? c =
    Get.isRegistered<MSXFavFutureController>()
        ? Get.find<MSXFavFutureController>()
        : null;
    if (c == null) return;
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
