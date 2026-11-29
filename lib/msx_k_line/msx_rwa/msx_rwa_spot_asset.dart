/// RWA 现货资产类型。行情 HTTP 与现货相同，用这个参数把美股现货和普通现货分开。
const int msxRwaSpotAssetType = 1;

/// 币币现货资产类型。不传 assetType 时服务端返回全部品种，币币请求必须显式传 0。
const int msxCryptoSpotAssetType = 0;

/// 现货币种的全部资产类型。合约图标要同时能查到币币和 RWA 现货币种。
const int msxSpotCurrencyAllAssetType = 3;

/// 全量行情订阅范围。不带范围的 `tickers` 只推币币。
const String msxRwaSpotTickersScope = 'rwa';
