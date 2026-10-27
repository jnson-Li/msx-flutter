import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_stocks/msx_fav_stocks_empty_item.dart';

class MSXFavStocksEmptyWidget extends StatefulWidget {
  const MSXFavStocksEmptyWidget({super.key});

  @override
  State<MSXFavStocksEmptyWidget> createState() => MSX_FavStocksEmptyWidgetState();
}

class MSX_FavStocksEmptyWidgetState extends State<MSXFavStocksEmptyWidget> {
  /// 列表页面控制器
  late MSXFavStockController controller;

  @override
  void initState() {
    super.initState();
    controller = favStockController;
  }

  @override
  Widget build(BuildContext context) {
    const col = 2;
    final screenWidth = MediaQuery.of(context).size.width;
    const hPadding = MSXUIConstants.px_16;
    const spacing = MSXUIConstants.px_12;
    const fixedHeight = MSXUIConstants.px_64;
    final itemWidth = (screenWidth - hPadding * 2 - spacing) / col;
    final aspectRatio = itemWidth / fixedHeight;
    return SingleChildScrollView(
      child: Column(
        children: [
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(MSXUIConstants.px_16),
            shrinkWrap: true,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: col,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: aspectRatio,
            ),
            itemCount: controller.top6StocksData.length,
            itemBuilder: _optionalEmptyItemBuilder,
          ),
          const SizedBox(height: MSXUIConstants.px_16),
          Padding(
            padding: const EdgeInsetsGeometry.symmetric(horizontal: MSXUIConstants.px_20),
            child: MSXCommonButton(
              context.l10n().add_to_custom,
              onTap: () async {
                controller.addToFavorite();
              },
            ),
          ),
          const SizedBox(height: MSXUIConstants.px_12),
          Padding(
            padding: const EdgeInsetsGeometry.symmetric(horizontal: MSXUIConstants.px_20),
            child: MSXCommonButton(
              btnStyle: MSXCommonButtonStyle.normal,
              context.l10n().fav_add_other_stock_pair,
              onTap: () {
                eventBus.fire(
                  MSXMarketTabSelectEvent(firstTab: "stocks"),
                  sticky: true,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 自选默认推荐的item
  Widget? _optionalEmptyItemBuilder(context, index) {
    return MSXFavStocksEmptyItem(
      bean: controller.top6StocksData[index],
      selected: controller.selectedList[index],
      onSelected: (selected) {
        controller.selectedList[index] = selected;
      },
    );
  }
}
