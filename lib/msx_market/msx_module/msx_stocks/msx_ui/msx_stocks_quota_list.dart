import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_main/msx_search/msx_stocks/msx_search_stocks_list_item_widget.dart';
import 'package:msx/msx_quota/msx_widgets/msx_quota_shimmer_widget.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_controller/msx_stocks_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_widgets/msx_stocks_quota_item.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_widgets/msx_stocks_quota_list_header.dart';

///行情列表
class MSXStocksQuotaList extends StatefulWidget {
  const MSXStocksQuotaList({
    super.key,
    required this.index,
    required this.tabBean,
    this.isPopup = false,
    this.clickSymbolCallback,
    this.inputKey,
  });

  final MSXQuotaItemModel tabBean;
  final int index;

  ///是否是弹窗
  final bool isPopup;

  final ValueChanged<MSXStocksMarketModel>? clickSymbolCallback;

  final String? inputKey;


  @override
  State<MSXStocksQuotaList> createState() => MSX_JuStocksQuotaListState();
}

class MSX_JuStocksQuotaListState extends State<MSXStocksQuotaList> {
  /// Controller Tag，确保每个列表有独立的controller（包含输入Key区分不同页面实例）
  String get controllerTag =>
      'stocks_quota_${widget.inputKey ?? 'default'}_${widget.index}_${widget.tabBean.id}';

  /// 获取Controller
  MSXStocksQuotaListController get controller =>
      Get.find<MSXStocksQuotaListController>(tag: controllerTag);

  @override
  void initState() {
    super.initState();
    _initController();
  }

  @override
  void dispose() {
    // 清理Controller
    if (Get.isRegistered<MSXStocksQuotaListController>(tag: controllerTag)) {
      Get.delete<MSXStocksQuotaListController>(tag: controllerTag);
    }
    super.dispose();
  }

  /// 初始化Controller
  void _initController() {
    if (!Get.isRegistered<MSXStocksQuotaListController>(tag: controllerTag)) {
      Get.put(
        MSXStocksQuotaListController(
          tabBean: widget.tabBean,
          index: widget.index,
        ),
        tag: controllerTag,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXStocksQuotaListController>(
      tag: controllerTag,
      id: MSXStocksQuotaListController.stocksquotaListUpdate,
      builder: (controller) {
        return Column(
          children: [
            MSXStocksQuotaListHeader(
              isPopup: widget.isPopup,
              isStocksFavorites: widget.tabBean.id == 'stocks_favorites_tab',
              sortTypeCallback: (value) {
                controller.sortData(value);
              },
            ),
            Expanded(
                child: controller.isLoading.value
                    ? _buildLoadingWidget(context)
                    : _buildRefreshWidget()),
          ],
        );
      },
    );
  }

  Widget _buildRefreshWidget() {
    return SmartRefresher(
      controller: controller.refreshController,
      enablePullUp: false,
      enablePullDown: true,
      onRefresh: () async {
        await controller.refreshData(isRefresh: true);
      },
      child: controller.listData.isEmpty
          ? const MSXEmptyDataWidget(top: 90, isCenter: false)
          : ListView.builder(
              itemExtent: 60,
              padding: widget.isPopup
                  ? EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight)
                  : const EdgeInsets.only(bottom: 10),
              itemCount:
                  widget.isPopup ? controller.listData.length : controller.listData.length + 1,
              itemBuilder: _itemBuilder,
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: true,
              addSemanticIndexes: false, // 减少语义索引计算
            ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (!widget.isPopup && index == controller.listData.length) {
      // 最后一个索引，返回占位部件 为底部导航流出空间
      return const SizedBox(height: 90);
    }
    final symbol = controller.listData[index].symbol.symbol ?? '';
    if (symbol.isNullOrEmpty == true) {
      return const SizedBox();
    }
    if (index > controller.listData.length) return const SizedBox();

    MSXStocksMarketModel? bean = controller.listData[index];

    if(widget.isPopup){
      return MSXSearchStocksListItemWidget(
        stocksMarketModel: bean,
        showFavoriteIcon: true,
        clickSymbolCallback: widget.isPopup
            ? widget.clickSymbolCallback
            : null,
      );
    } else {
      return MSXStocksQuotaItem(
        stocksMarketModel: bean,
        clickSymbolCallback: widget.isPopup
            ? widget.clickSymbolCallback
            : null,
        onOptionalChanged: () {
          controller.refreshData();
        },
      );
    }
  }

  Widget _buildLoadingWidget(BuildContext context) {
    return const MSXQuotaShimmerWidget();
  }
}
