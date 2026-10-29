import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_edit_entrance_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_quota_shimmer_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_spot/msx_fav_spot_empty_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_spot/msx_fav_spot_list_item.dart';
import 'package:msx/msx_widgets/msx_quote_list_placeholder.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_quota/msx_track/msx_quota_main_tracker.dart';

void _msxFavNoopRetry() {}

/// 行情自选tab下现货列表页面
/// 数据没回来之前显示骨架
/// 数据回来后根据数据判断，区分空数据和非空数据的展示
class MSXFavSpotList extends StatefulWidget {
  const MSXFavSpotList({
    super.key,
    required this.index,
    this.controllerTag,
  });

  /// 页面索引
  final int index;

  final String? controllerTag;

  @override
  State<MSXFavSpotList> createState() => MSX_FavSpotListState();
}

class MSX_FavSpotListState extends State<MSXFavSpotList>
    with AutomaticKeepAliveClientMixin, LifecycleAware, LifecycleMixin {
  /// 页面控制器
  late MSXFavSpotController controller;

  /// 下拉刷新控制器
  late RefreshController refreshController;

  /// 页面是否已执行LifecycleEvent.push
  bool isPushed = false;

  /// 页面加载开始时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  /// 上报加载时长
  void _trackLoadTime() {
    if(controller.listData.isEmpty || controller.isOptionalEmpty == true) return;
    if (_visibleTimestamp != null && !_hasReportedLoadTime && mounted) {
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      _hasReportedLoadTime = true;
      MSXQuotaMainTracker.trackQuotaLoadTime(
        subTab: 'Favorites',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  @override
  void initState() {
    super.initState();

    // 记录加载开始时间
    _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;

    refreshController = RefreshController();
    // 普通现货和 RWA 现货复用布局，但分别持有列表订阅，避免退出一页清理另一页。
    controller = Get.isRegistered<MSXFavSpotController>(tag: widget.controllerTag)
        ? Get.find<MSXFavSpotController>(tag: widget.controllerTag)
        : Get.put<MSXFavSpotController>(MSXFavSpotController(), tag: widget.controllerTag);
    favLog("[FavListSpot] MSXFavSpotList initState");
  }

  @override
  void dispose() {
    super.dispose();

    favLog("[FavListSpot] MSXFavSpotList dispose");
    Get.delete<MSXFavSpotController>(tag: widget.controllerTag);
    refreshController.dispose();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    favLog("[FavListSpot] onLifecycleEvent: $event");

    final MSXFavSpotController? c = Get.isRegistered<MSXFavSpotController>(tag: widget.controllerTag)
        ? Get.find<MSXFavSpotController>(tag: widget.controllerTag)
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
          tag: widget.controllerTag,
          id: MSXFavSpotController.optionalListUpdate,
          builder: (MSXFavSpotController c) {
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
              tag: widget.controllerTag,
              id: MSXFavSpotController.waitingStatusChange,
              builder: (MSXFavSpotController c) {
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
      tag: widget.controllerTag,
      id: MSXFavSpotController.optionalListUpdate,
      builder: (MSXFavSpotController c) {
        if (c.loadFailed && c.listData.isEmpty) {
          return MSXQuoteListPlaceholder(
            failed: true,
            onRetry: () => c.refreshData(forceRefresh: true),
          );
        }
        if (c.listData.isEmpty) {
          return const MSXQuoteListPlaceholder(
            failed: false,
            onRetry: _msxFavNoopRetry,
          );
        }
        if (c.isOptionalEmpty == true) {
          return _createEmptyListView();
        }
        _trackLoadTime();
        return _createListView();
      },
    );
  }

  /// 有收藏时带编辑入口。失败或空列表只留排序表头，推荐卡片仍让出气泡高度。
  Widget _buildChrome(MSXFavSpotController c) {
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
    return const MSXFavSpotEmptyWidget();
  }

  /// 行情列表
  Widget _createListView() {

    return MediaQuery.removePadding(
      removeTop: true,
      context: context,
      child: GetBuilder(
              tag: widget.controllerTag,
        id: MSXFavSpotController.convertCoinUnitChange,
        builder: (MSXFavSpotController c) {
          return ListView.builder(
            itemExtent: 60,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: c.listData.length,
            itemBuilder: _itemBuilder,
          );
        },
      ),
    );
  }

  /// 行情列表Item，长按可弹出
  Widget _itemBuilder(BuildContext context, int index) {
    return MSXFavSpotListItem(
      controllerTag: widget.controllerTag,
      key: ValueKey(index),
      bean: controller.listData[index],
      index: index,
    );
  }

  @override
  bool get wantKeepAlive => true;
}
