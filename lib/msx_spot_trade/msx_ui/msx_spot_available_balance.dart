import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

/// RWA 已加载的资产快照未列出的币种按零余额展示；未知或无效余额仍保留占位。
/// 仅用于展示，不修改资产缓存、下单数量或杠杆市场的余额规则。
String msxSpotAvailableAmountText({
  required Map<String, MSXAvailable>? assets,
  required MSXSpotProduct product,
  required MSXBizType bizType,
  required String? currency,
  required bool isBuy,
  String? symbol,
}) {
  final key = bizType == MSXBizType.spot ? currency : symbol;
  if (assets == null || key == null || key.isEmpty) return '-';
  final asset = assets[key];
  if (asset == null &&
      bizType == MSXBizType.spot &&
      product == MSXSpotProduct.rwa) {
    return '0';
  }
  final amount = isBuy ? asset?.quoteAvailable : asset?.baseAvailable;
  return amount?.toDecimalString() ?? '-';
}
