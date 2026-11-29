import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// RWA 合约资产类型。行情和收藏仍走 U 本位路径，用这个参数和普通合约分开。
/// 后端约定 RWA 传 `1`，类型保持字符串。
const String msxRwaFuturesAssetType = '1';

/// 普通（Crypto）U 本位合约资产类型。后端约定币合约传 `0`，类型保持字符串。
/// 不传 assetType 时服务端返回全部品种，币合约列表必须显式带上该值。
const String msxCryptoFuturesAssetType = '0';

/// 行情公共接口的路径段。RWA 合约详情和普通 U 本位共用 `future-u`，不走 `future-u/rwa`。
String msxFuturesPublicMarketApi(MSXKlineMarketType type) {
  if (type == MSXKlineMarketType.rwaFutures) {
    return 'future-u';
  }
  return type.futuresTypeApi();
}

/// 全量行情订阅范围。不带范围的 `tickers` 只推普通合约。
const String msxRwaFuturesTickersScope = 'rwa';

/// RWA 合约交易时段。symbolId 用交易对详情里的 id，响应结构和现货时段相同。
const String msxRwaFuturesSessionPath =
    '/ex/future-u/market/public/rwa/contract/session';

/// 自选目录使用的板块 id，表示当前资产类型下的全部交易对。
const String msxRwaFuturesAllPlateId = 'all';

/// RWA 合约 ticker 才带产品、时段或交易对 ID。用来选择 RWA 今开表。
bool msxFuturesTickerUsesRwaOpenPrice(Map<String, dynamic> json) {
  return _rwaTickerField(json['rp']) ||
      _rwaTickerField(json['pt']) ||
      _rwaTickerField(json['ss']) ||
      _rwaTickerField(json['si']);
}

bool _rwaTickerField(dynamic value) {
  if (value == null) {
    return false;
  }
  final text = value.toString().trim();
  return text.isNotEmpty && text != 'null';
}

/// 从 `tickers` 订阅参数里取出资产范围。`rwa` / `1` 是 RWA，`all` / `3` 是全部。
/// 纯时区参数（如 `28800`）留给原来的普通合约推送，避免把时区当成新范围。
String? msxFuturesTickersEventScope(List<dynamic>? args) {
  if (args == null || args.isEmpty) {
    return null;
  }
  final first = args.first.toString().trim().toLowerCase();
  const scopes = {'rwa', 'all', '1', '3'};
  if (!scopes.contains(first)) {
    return null;
  }
  return first;
}

/// 按合约市场标识返回行情、收藏接口的 `assetType`。
///
/// `rwa-futures` 传 RWA，U 本位 `future-u` 传币合约；币本位、模拟盘等其他市场
/// 没有该需求，返回 null 保持原请求。
String? msxFuturesAssetTypeForMarketKey(String marketKey) {
  switch (marketKey) {
    case 'rwa-futures':
      return msxRwaFuturesAssetType;
    case 'future-u':
      return msxCryptoFuturesAssetType;
    default:
      return null;
  }
}
