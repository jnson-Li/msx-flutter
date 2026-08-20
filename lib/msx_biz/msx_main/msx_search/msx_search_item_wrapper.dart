import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:msx/msx_common/msx_common_export.dart';


typedef FavChangeCallback = void Function(MSXSearchItemUiData, bool);

class MSXSearchItemWrapper extends StatelessWidget {
  const MSXSearchItemWrapper({
    super.key,
    required this.index,
    required this.searchText,
    required this.itemData,
    required this.favoriteChanged,
    required this.onTap,
  });

  final int index;

  final String searchText;

  final MSXSearchItemUiData itemData;

  final FavChangeCallback favoriteChanged;

  final MSXSearchItemCallBack onTap;


  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cvColors().bgFirst,
      child: InkWell(
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        onTap: () => onTap(itemData),
        child: MSXSearchItem(
          index: index,
          searchText: searchText,
          marketType: itemData.marketType,
          marketName: itemData.marketName,
          price: itemData.price,
          ticker: itemData.ticker,
          isFavorites: itemData.isFavorites,
          showHotIcon: itemData.showHotIcon,
          showIndex: itemData.showIndex,
          marginNum: itemData.marginNum,
          desc: itemData.desc,
          imgUrl: itemData.imgUrl,
          showFavoriteIcon: false,
          favoriteChanged: (t) {
            favoriteChanged(itemData, t);
          },
        ),
      ),
    );
  }
}
