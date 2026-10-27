import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'msx_search_item_widget.dart';

/// 搜索 HTTP 价格按市场配置精度展示；RWA 现货与合约缺配置时统一使用两位。
int msxSearchPricePrecision({
  required MSXKlineMarketType type,
  int? configuredPrecision,
}) => configuredPrecision ??
    (type == MSXKlineMarketType.stock || type == MSXKlineMarketType.rwaFutures ? 2 : 8);

/// 有精度时补零并截断；热门列表与 WS 不传精度时保留服务端有效价格。
String msxSearchDisplayPrice(
  String? raw, {
  required MSXKlineMarketType type,
  int? precision,
}) {
  final price = num.tryParse(raw ?? '');
  if (price == null || !price.isFinite) return '--';
  if (precision == null) return raw!;
  return raw!.toDecimalString(minDigits: precision, scale: precision) ?? '--';
}

/// RWA 标题使用接口 displayName，缺失时回退 symbol；其他市场标题、副标题和图标沿用原规则。
MSXSearchItemUiData msxUnifiedSearchItem({
  required Map<String, dynamic> row,
  required MSXKlineMarketType type,
  required String marketName,
  required String? subtitle,
  required String? logo,
  required int? precision,
  required bool favorite,
}) {
  final displayName = row['displayName']?.toString().trim() ?? '';
  final name = type == MSXKlineMarketType.stock
      ? (displayName.isNotEmpty
          ? displayName
          : marketName.replaceAll('_', '/').toUpperCase())
      : marketName;
  final rawPrice = row['price']?.toString() ?? '';
  final rate = double.tryParse(row['changeRate']?.toString() ?? '');
  return MSXSearchItemUiData(
    type,
    row['symbol']?.toString() ?? '',
    name,
    msxSearchDisplayPrice(rawPrice, type: type, precision: precision),
    rate != null && rate.isFinite ? rate : null,
    '0',
    favorite,
    false,
    false,
    0,
    subtitle,
    logo,
    null,
    null,
    contractType: row['contractType']?.toString(),
  );
}

/// RWA 合约按接口资产类型进入独立详情；普通合约缺失类型时补缓存，最终回退 U 本位永续。
MSXKlineMarketType msxSearchFutureType(Map<String, dynamic> row,
    {String? cachedUnderlyingType, String? cachedContractType}) {
  // 搜索接口 assetType=1 标识 RWA 合约，优先于普通合约字段和缓存，避免进入普通合约账户。
  final assetType = row['assetType'];
  if (assetType == 1 || assetType?.toString().trim() == '1') {
    return MSXKlineMarketType.rwaFutures;
  }
  String field(String key, String? cached, List<String> supported) {
    final raw = row[key]?.toString().trim().toUpperCase() ?? '';
    return supported.contains(raw) ? raw : (cached?.trim().toUpperCase() ?? '');
  }

  final coin = field(
          'underlyingType', cachedUnderlyingType, ['COIN_BASED', 'U_BASED']) ==
      'COIN_BASED';
  final delivery =
      field('contractType', cachedContractType, ['PERPETUAL', 'DELIVERY']) ==
          'DELIVERY';
  if (delivery) {
    return coin ? MSXKlineMarketType.deCType : MSXKlineMarketType.deUType;
  }
  return coin ? MSXKlineMarketType.cType : MSXKlineMarketType.uType;
}

/// 首页热门均为 RWA 现货；收藏和导航使用 RWA 类型，展示字段仍优先接口返回值。
Future<List<MSXSearchItemUiData>> msxUnifiedHotItems(
  List<Map<String, dynamic>> rows, {
  required Future<List<MSXSearchItemUiData>> Function(
          String category, List<Map<String, dynamic>> rows)
      resolve,
}) async {
  if (rows.isEmpty) return [];
  final resolved = await resolve('spot_rwa', rows);
  final names = {
    for (final row in rows)
      row['symbol']?.toString(): row['displayName']?.toString().trim()
  };
  final logos = {
    for (final row in rows)
      row['symbol']?.toString(): row['logo']?.toString().trim()
  };
  return [
    for (var index = 0; index < resolved.length; index++)
      MSXSearchItemUiData(
        resolved[index].marketType,
        resolved[index].symbol,
        (names[resolved[index].symbol]?.isNotEmpty ?? false)
            ? names[resolved[index].symbol]!
            : resolved[index].symbol.replaceAll('_', '/').toUpperCase(),
        resolved[index].price,
        resolved[index].ticker,
        resolved[index].marginNum,
        resolved[index].isFavorites,
        true,
        true,
        index,
        resolved[index].desc,
        (logos[resolved[index].symbol]?.isNotEmpty ?? false)
            ? logos[resolved[index].symbol]!
            : resolved[index].imgUrl,
        resolved[index].contractAddress,
        resolved[index].chain,
        contractType: resolved[index].contractType,
      ),
  ];
}
