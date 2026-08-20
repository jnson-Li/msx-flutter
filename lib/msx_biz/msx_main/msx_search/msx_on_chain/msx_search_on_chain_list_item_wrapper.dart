import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_list_item.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';


typedef FavChangeCallback = void Function(MSXOnChainQuotaModel, bool);

class MSXSearchOnChainItemWrapper extends StatelessWidget {
  const MSXSearchOnChainItemWrapper({
    super.key,
    required this.index,
    required this.searchText,
    required this.itemData,
    required this.onChainLogic,
    required this.onTap,
  });

  final int index;

  final String searchText;

  final MSXOnChainQuotaModel itemData;

  final MSXSearchOnChainController onChainLogic;

  final MSXSearchOnChainItemCallBack onTap;


  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cvColors().bgFirst,
      child: InkWell(
        splashColor: context.cvColors().splashColor,
        highlightColor: context.cvColors().highlightColor,
        onTap: () => onTap(itemData),
        child: MSXSearchOnChainListItem(
          index: index,
          data: itemData,
          onChainLogic: onChainLogic,
          showFavoriteIcon: false,
        ),
      ),
    );
  }
}
