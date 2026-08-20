import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

/// 泛型 Section 数据类
class MSXSearchResultSection {
  final String title;
  final MSXBizType bizType;
  final List<MSXSearchItemUiData>? items;
  final Widget Function(BuildContext, MSXSearchItemUiData)? itemBuilder;
  final List<MSXOnChainQuotaModel>? chainItems;
  final Widget Function(BuildContext, MSXOnChainQuotaModel)? chainItemBuilder;

  MSXSearchResultSection({
    required this.title,
    required this.bizType,
    this.items,
    this.itemBuilder,
    this.chainItems,
    this.chainItemBuilder,
  });
}


class MSXSearchOnChainResultSection {
  final String title;
  final List<MSXOnChainQuotaModel> items;
  final Widget Function(BuildContext, MSXOnChainQuotaModel) itemBuilder;

  MSXSearchOnChainResultSection({
    required this.title,
    required this.items,
    required this.itemBuilder,
  });
}
