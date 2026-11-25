import 'package:msx/msx_biz/msx_main/msx_search/msx_stocks/msx_search_stocks_list_item_widget.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';

class MSXSearchStocksListWidget extends StatefulWidget {
  const MSXSearchStocksListWidget(
      {super.key,
      required this.searchResultStocksList,
      this.saveItemToHistoryFunc,
      this.clickSymbolCallback});

  final List<MSXStocksMarketModel> searchResultStocksList;
  final Function(MSXSearchItemUiData)? saveItemToHistoryFunc;
  final ValueChanged<MSXStocksMarketModel>? clickSymbolCallback;

  @override
  State<MSXSearchStocksListWidget> createState() => MSX_SearchStocksListWidgetState();
}

class MSX_SearchStocksListWidgetState extends State<MSXSearchStocksListWidget> {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: widget.searchResultStocksList.length,
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (BuildContext context, int index) {
        final itemData = widget.searchResultStocksList[index];
        return MSXSearchStocksListItemWidget(
            stocksMarketModel: itemData,
            saveItemToHistoryFunc: widget.saveItemToHistoryFunc,
            clickSymbolCallback: widget.clickSymbolCallback,
        );
      },
    );
  }
}
