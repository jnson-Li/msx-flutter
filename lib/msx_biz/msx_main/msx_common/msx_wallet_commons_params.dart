import 'package:msx/generated/jc_assets.dart';

///总览
const int WALLET_OVERVIEW=0;
///现货
const int WALLET_SPOT=1;
///合约
const int WALLET_CONTRACT=2;
///合约
const int WALLET_STOCK=3;
///理财
const int WALLET_FINANCIA=4;
///onchain
const int WALLET_ONCHAIN=5;
///旧资金账户，对应 JuPay。
const int WALLET_FOUNDS=7;
///新资金账户。与 JuPay 的 WALLET_FOUNDS 分开。
const int WALLET_NEW_FUNDING=8;
///RWA 现货。与现货账户分开，不复用 WALLET_SPOT。
const int WALLET_RWA_SPOT=9;
///RWA 合约。与合约账户分开，不复用 WALLET_CONTRACT。
const int WALLET_RWA_CONTRACT=10;
///Pre-IPO。总览单独一行，不并入头部总资产，也不复用资金账户。
const int WALLET_PRE_IPO=11;
///现货币种详情
const int WALLET_SPOT_BILL=6;
///货币和法币的图标
const Map<String, String> IMAGEMAP = {
  'btc': MsximageAsset.assetSvgMsxWalletsBtc,
  'usdt': MsximageAsset.assetSvgMsxWalletsUsdt,
  'usd': MsximageAsset.assetSvgMsxIconsUsdIcon,
  'inr': MsximageAsset.assetSvgMsxIconsInrIcon,
  'idr': MsximageAsset.assetSvgMsxIconsIdrIcon,
  'cny': MsximageAsset.assetSvgMsxIconsCnyIcon,
  'hkd': MsximageAsset.assetSvgMsxIconsHkdIcon,
  'krw': MsximageAsset.assetSvgMsxIconsKrwIcon,
  'jpy': MsximageAsset.assetSvgMsxIconsJpyIcon,
  'eur': MsximageAsset.assetSvgMsxIconsEurIcon,
  'try': MsximageAsset.assetSvgMsxIconsTryIcon,
  'thb': MsximageAsset.assetSvgMsxIconsThbIcon,
  'vnd': MsximageAsset.assetSvgMsxIconsVndIcon,
  'myr': MsximageAsset.assetSvgMsxIconsMyrIcon,
};
///货币
const List<String> CRYPTOS=['BTC','USDT'];
///法币
const List<String> FIATS=['USD','INR','IDR','CNY','HKD','KRW','JPY','EUR','THB','VND','TRY','MYR'];
///默认货币
const DEFUALTCRYPTOY='USDT';
///默认法币
const DEFUALTFIAT='USD';
