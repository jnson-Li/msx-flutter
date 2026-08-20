import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_quota_shimmer_widget.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_market/msx_module/msx_stocks/msx_widgets/msx_stocks_quota_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_stocks_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_stocks/msx_fav_stocks_empty_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_stocks/msx_fav_stocks_list_item.dart';

class MSXFavStocksList extends StatefulWidget {
  const MSXFavStocksList({
    super.key,
    required this.index,
    this.sceneType = MSXSceneType.normal,
    this.clickSymbolCallback,
  });

  final int index;
  final MSXSceneType sceneType;
  final ValueChanged<MSXOnChainQuotaModel>? clickSymbolCallback;

  @override
  State<MSXFavStocksList> createState() => MSX_FavStocksListState();
}

class MSX_FavStocksListState extends State<MSXFavStocksList>
    with AutomaticKeepAliveClientMixin{

  late MSXFavStocksListController controller;

  /// 刷新控制器
  late RefreshController _refreshController;

  @override
  void initState() {
    if (Get.isRegistered<MSXFavStocksListController>()) {
      controller = Get.find();
    } else {
      controller = Get.put(MSXFavStocksListController(), permanent: true);
    }

    _refreshController = RefreshController();
    super.initState();
  }

  bool isFirst = true;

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
        GetBuilder<MSXFavStocksListController>(
          id: MSXFavStocksListController.favStocksListUpdate,
          builder: (c) {
            if (controller.listData.isEmpty) {
              return Visibility(
                visible: widget.sceneType != MSXSceneType.drawer,
                child: const SizedBox(height: 40),
              );
            } else {
              return Column(
                children: [
                  Visibility(
                    visible: widget.sceneType != MSXSceneType.drawer,
                    child: const SizedBox(height: 40),
                  ),
                  MSXStocksQuotaListHeader(
                    isPopup: widget.sceneType == MSXSceneType.drawer,
                    isStocksFavorites: true,
                    sortTypeCallback: (value) {
                      controller.sortStocksList(value);
                    },
                  )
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
              controller.loadData(isRefresh: true).whenComplete((){
                _refreshController.refreshCompleted();
              });
            },
            child: GetBuilder<MSXFavStocksListController>(
              id: MSXFavStocksListController.favStocksListUpdate,
              builder: (logic) {
                if (logic.inLoading) {
                  return const MSXFavQuotaShimmerWidget();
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
    if (controller.listData.isEmpty) {
      return _createEmptyListView();
    } else {
      return _createListView();
    }
  }

  /// 空数据视图
  Widget _createEmptyListView() {
    if (widget.sceneType == MSXSceneType.drawer) {
      return const MSXEmptyDataWidget(top: 0, isCenter: true);
    } else {
      return const MSXFavStocksEmptyWidget();
    }
  }

  /// 列表视图
  Widget _createListView() {
    return ListView.builder(
      itemExtent: 62,
      shrinkWrap: true,
      itemCount: controller.listData.length,
      padding: EdgeInsets.zero,
      physics: NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        if (widget.sceneType == MSXSceneType.drawer) {
          return _item(index);
        } else {
          return _item(index);
        }
      },
    );
  }

  /// 侧边栏收藏列表item
  Widget _drawerItem(int index) {
    return Text('侧边栏'); /// todo 需要重写侧边栏自选内容
    /*return MSXOnChainDrawerSymbolWidget(
      data: logic.listData[index],
      clickSymbolCallback: (value) {
        widget.clickSymbolCallback?.call(value);
      },
    );*/
  }

  /// 收藏列表item
  Widget _item(int index) {
    return MSXFavStocksListItem(
      data: controller.listData[index],
      index: index,
    );
  }

  @override
  bool get wantKeepAlive => true;
}
