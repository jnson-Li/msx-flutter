import 'package:msx/msx_biz/msx_main/msx_search/msx_stocks/msx_search_stocks_list_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_controller/msx_stocks_drawer_seach_controller.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

/// 股票侧边栏搜索布局
class MSXStocksDrawerSeachWidget extends StatefulWidget {
  const MSXStocksDrawerSeachWidget({
    super.key,
    required this.textInputController,
    this.clickSymbolCallback,
    this.bizType = MSXBizType.stock,
    this.inputKey,
  });

  final TextEditingController textInputController;
  final ValueChanged<MSXStocksMarketModel>? clickSymbolCallback;
  final MSXBizType bizType;
  final String? inputKey;

  @override
  State<MSXStocksDrawerSeachWidget> createState() =>
      MSX_JuStocksDrawerSeachWidgetState();
}

class MSX_JuStocksDrawerSeachWidgetState extends State<MSXStocksDrawerSeachWidget> {
  late MSXStocksDrawerSeachController controller;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXStocksDrawerSeachController>(tag: widget.inputKey)) {
      controller =
          Get.find<MSXStocksDrawerSeachController>(tag: widget.inputKey);
    } else {
      controller =
          Get.put(MSXStocksDrawerSeachController(), tag: widget.inputKey);
    }

    // 监听搜索输入变化
    widget.textInputController.addListener(_onSearchTextChanged);
  }

  @override
  void dispose() {
    widget.textInputController.removeListener(_onSearchTextChanged);
    super.dispose();
  }

  void _onSearchTextChanged() {
    final searchText = widget.textInputController.text;
    if (searchText.isEmpty) {
      controller.clearSearch();
    } else {
      controller.searchStocks(searchText);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // 直接检查搜索结果是否为空来判断是否有搜索内容
      if (controller.searchResults.isEmpty && !controller.isLoading.value) {
        return const SizedBox.shrink();
      }

      if (controller.isLoading.value) {
        return _buildLoadingState();
      }

      if (controller.searchResults.isEmpty) {
        return _buildNoResultState();
      }

      return _buildSearchResults();
    },
    );
  }

  Widget _buildLoadingState() {
    return const MSXSpotListSkeleton();
  }

  Widget _buildNoResultState() {
    return const MSXNoResultWidget();
  }

  Widget _buildSearchResults() {
    return MSXSearchStocksListWidget(
      searchResultStocksList: controller.searchResults,
      clickSymbolCallback: widget.clickSymbolCallback,
    );
  }
}
