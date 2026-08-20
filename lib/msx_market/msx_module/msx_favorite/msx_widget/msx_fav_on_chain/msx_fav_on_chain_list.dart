import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_edit_entrance_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_on_chain/msx_fav_on_chain_empty_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_on_chain/msx_fav_on_chain_list_item.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_quota_shimmer_widget.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_widget/msx_on_chain_drawer_symbol_widget.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class MSXFavOnChainList extends StatefulWidget {
  const MSXFavOnChainList({
    super.key,
    required this.index,
    this.sceneType = MSXSceneType.normal,
    this.clickSymbolCallback,
  });

  final int index;
  final MSXSceneType sceneType;
  final ValueChanged<MSXOnChainQuotaModel>? clickSymbolCallback;

  @override
  State<MSXFavOnChainList> createState() => MSX_FavOnChainListState();
}

class MSX_FavOnChainListState extends State<MSXFavOnChainList>
    with AutomaticKeepAliveClientMixin, LifecycleAware, LifecycleMixin {
  /// 页面控制器
  late MSXFavOnChainController logic;

  /// 刷新控制器
  late RefreshController _refreshController;

  @override
  void initState() {
    logic = favOnChainController;
    // logic.loadData();
    _refreshController = RefreshController();
    super.initState();
  }

  bool isFirst = true;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    favLog("[FavListOnChain] onLifecycleEvent: $event]");
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        if (isFirst) {
          isFirst = false;
          return;
        }
        logic.loadDatas();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Column(
      children: [
        GetBuilder<MSXFavOnChainController>(
          id: MSXFavOnChainController.onChainOptionalQuotaListUpdate,
          builder: (context) {
            if (logic.listData.isEmpty || logic.isOptionalEmpty) {
              return Visibility(
                visible: widget.sceneType != MSXSceneType.drawer,
                child: SizedBox(height: 40),
              );
            } else {
              return Column(
                children: [
                  Visibility(
                    visible: widget.sceneType != MSXSceneType.drawer,
                    child: SizedBox(height: 40),
                  ),
                  // MSXFavEditEntranceWidget(index: widget.index),
                  MSXFavListHeader(
                    isPopup: widget.sceneType == MSXSceneType.drawer,
                    sortTypeCallback: (value) {
                      logic.sortType = value;
                      logic.sortLists(value);
                    },
                  ),
                ],
              );
            }
          },
        ),
        Expanded(
          child: SmartRefresher(
            controller: _refreshController,
            enablePullUp: false,
            enablePullDown: true,
            onRefresh: () async {
              await logic.loadDatas();
              _refreshController.refreshCompleted();
            },
            child: GetBuilder<MSXFavOnChainController>(
              id: MSXFavOnChainController.onChainOptionalQuotaListUpdate,
              builder: (logic) {
                if (logic.isWaiting) {
                  return MSXFavQuotaShimmerWidget();
                } else {
                  return _createDataReadyView();
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  /// 数据ready后的视图，未ready时显示骨架视图MSXQuotaShimmerWidget
  Widget _createDataReadyView() {
    if (logic.listData.isEmpty || logic.isOptionalEmpty) {
      return _createEmptyListView();
    } else {
      return _createListView();
    }
  }

  /// 空数据视图
  Widget _createEmptyListView() {
    if (widget.sceneType == MSXSceneType.drawer || logic.listData.isEmpty) {
      return const MSXEmptyDataWidget(top: 90);
    } else {
      return MSXFavOnChainEmptyWidget();
    }
  }

  /// 列表视图
  Widget _createListView() {
    return ListView.builder(
      itemExtent: 62,
      shrinkWrap: true,
      itemCount: logic.listData.length,
      padding: EdgeInsets.zero,
      physics: NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        if (widget.sceneType == MSXSceneType.drawer) {
          return _drawerItem(index);
        } else {
          return _item(index);
        }
      },
    );
  }

  /// 侧边栏收藏列表item
  Widget _drawerItem(int index) {
    return MSXOnChainDrawerSymbolWidget(
      data: logic.listData[index],
      clickSymbolCallback: (value) {
        widget.clickSymbolCallback?.call(value);
      },
    );
  }

  /// 收藏列表item
  Widget _item(int index) {
    return MSXFavOnChainListItem(
      data: logic.listData[index],
      index: index,
    );
  }

  @override
  bool get wantKeepAlive => true;
}
