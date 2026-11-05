import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_small_assets_exchange_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_small_assets_exchange_history_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_bill.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_rwa_spot_detail.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_bill_detail.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_lock_page.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_ui/msx_safety_deposit_detail_record_page.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_deposit/msx_ui/msx_safety_wallet_deposit_page.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_unbind/msx_ui/msx_safety_wallet_unbind_page.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_stock_bill.dart';

import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_home_data.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_ui/msx_safety_auto_invest_setting_page.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_ui/msx_safety_deal_detail_page.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_ui/msx_safety_deal_record_page.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_ui/msx_safety_home_asset_page.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_ui/msx_safety_setting_page.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_ui/msx_safety_single_coin_deal_record_page.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_constant.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_withdraw/msx_ui/msx_safety_wallet_withdraw_page.dart';

class MSXWalletMainRouters {
  /// 首页搜索页面
  static const homeSearchPagePath = "/home/coin-search";

  static String homeSearchPage({required String fromPageName}) {
    return "$homeSearchPagePath?fromPageName=$fromPageName";
  }

  ///钱包现货账单页面
  static const walletSpotBillPagePath = "/wallet/spot/bill";

  ///钱包股票持仓详情页面
  static const walletStockBillPagePath = "/wallet/stock/bill";

  ///钱包现货账单详情
  static const walletSpotBillDetailPath = '/wallet/spot/bill/detail';

  //资金锁仓页面
  static const walletSpotLockPath = '/wallet/spot/lock';

  /// 保险库未绑定入口
  static const walletSpotSafetyWalletUnbindPagePath = '/wallet/spot/safety_wallet/unbind';

  /// 保险库充值入口
  static const walletSpotSafetyWalletDepositPagePath = '/wallet/spot/safety_wallet/deposit';

  /// 保险库提现入口
  static const walletSpotSafetyWalletWithdrawPagePath = '/wallet/spot/safety_wallet/withdraw';

  /// 小币种兑换ju
  static const walletSmallAssetsExchangePagePath = '/wallet/small/assets/to/ju';
  static const walletSmallAssetsExchangeHistoryPagePath = '/wallet/small/assets/to/ju/history';

  /// 钱包现货账单路由
  static String spotBillPage({required String currency,
      MSXSpotProduct product = MSXSpotProduct.spot}) {
    return Uri(path: walletSpotBillPagePath, queryParameters: {
      'currency': currency,
      if (product == MSXSpotProduct.rwa) 'product': product.tradeQuery,
    }).toString();
  }



  ///保险库首页资产
  static const walletSpotSafetyWalletHomeAssetPagePath = "/wallet/spot/safety_wallet/home/asset";

  ///保险库交易记录
  static const walletSpotSafetyWalletDealRecordPagePath = '/wallet/spot/safety_wallet/deal_record';

  ///单币种保险库交易记录
  static const walletSpotSafetyWalletSingleCoinDealRecordPagePath = "/wallet/spot/safety_wallet/single_coin/deal_record";

  ///保险库交易详情
  static const walletSpotSafetyDealDetailPagePath = "/wallet/spot/safety_wallet/deal_detail";

  ///保险库充值详情
  static const walletSpotSafetyDepositDetailPagePath = "/wallet/spot/safety_wallet/deposit_detail";

  ///保险库设置
  static const walletSpotSafetySettingPagePath = "/wallet/spot/safety_wallet/setting";

  ///保险库自动存入资产设置页面
  static const walletSpotSafetyAutoInvestSettingPage = "/wallet/spot/safety_wallet/auto_invest_setting";

  /// 钱包现货账单详情 type=1,2 为充值和提现. bizId业务id, fromHistory = true，从历史账单进入，否则从币种详情
  static String spotBillDetailPage(String type, String bizId,
      {bool fromHistory = false, bool neepPopRoot = false}) {
    return "$walletSpotBillDetailPath?type=$type&bizId=$bizId&fromHistory=${fromHistory ? "1" : "0"}&neepPopRoot=${neepPopRoot ? "1" : "0"}";
  }

  /// 钱包现货账单详情 type=3,4 为分发和nft. amount是数量:1000或者-1000, currency:BTC, side为sub和add, timeMS为毫秒字符串, remark:备注
  static String spotBillDistruteNFTPage({
    required String type,
    required String amount,
    required String currency,
    required String side,
    required String timeMS,
    required String remark,
    bool neepPopRoot = false,
  }) {
    return "$walletSpotBillDetailPath?type=$type&amount=$amount&currency=$currency&side=$side&timeMS=$timeMS&remark=$remark&neepPopRoot=${neepPopRoot ? "1" : "0"}";
  }

  static String spotLockPage(String currency) {
    return "$walletSpotLockPath?currency=$currency";
  }

  static final mainRouters = [
    GoRoute(
      path: homeSearchPagePath,
      builder: (context, state) {
        final fromPageName = state.queryParams['fromPageName'] ?? '';
        return MSXSearchPage(fromPageName: fromPageName);
      },
    ),
    GoRoute(
      path: walletSpotBillPagePath,
      builder: (context, state) {
        final currency = state.queryParams['currency'] ?? 'btc';
        if (msxSpotProductFromTradeQuery(state.queryParams['product']) ==
            MSXSpotProduct.rwa) {
          return MSXWalletRwaSpotDetail(currency: state.queryParams['currency'] ?? '');
        }
        return MSXWalletSpotBill(
          currency: currency,
        );
      },
    ),
    GoRoute(
      path: walletSpotBillDetailPath,
      builder: (context, state) {
        final type = state.queryParams['type'] ?? '1';
        final neepPopRoot = state.queryParams['neepPopRoot'] ?? '1';
        if (type == "1" || type == "2") {
          final bizId = state.queryParams['bizId'] ?? '';
          final fromHistory = state.queryParams['fromHistory'];

          return MSXWalletSpotBillDetail(
              type: type,
              bizId: bizId,
              fromHistory: fromHistory == "1" ? true : false,
              neepPopRoot: neepPopRoot == "1" ? true : false);
        } else {
          final amount = state.queryParams['amount'] ?? '';
          final currency = state.queryParams['currency'] ?? '';
          final side = state.queryParams['side'] ?? '';
          final timeMS = state.queryParams['timeMS'] ?? '';
          final remark = state.queryParams['remark'] ?? '';

          return MSXWalletSpotBillDetail(
            type: type,
            amount: amount,
            currency: currency,
            side: side,
            timeMS: timeMS,
            remark: remark,
            neepPopRoot: neepPopRoot == '1' ? true : false,
          );
        }
      },
    ),
    GoRoute(
      path: walletSpotLockPath,
      builder: (context, state) {
        final currency = state.queryParams['currency'] ?? 'btc';
        return MSXWalletSpotLockPage(
          currency: currency,
        );
      },
    ),
    GoRoute(
      path: walletStockBillPagePath,
      builder: (context, state) {
        MSXStockHoldingItemViewData? stock;
        final extra = state.extra;
        if (extra is MSXStockHoldingItemViewData) {
          stock = extra;
        }
        return MSXWalletStockBill(stock: stock);
      },
    ),
    GoRoute(
      path: walletSpotSafetyWalletUnbindPagePath,
      builder: (context, state) {
        return const MSXSafetyWalletUnbindPage();
      },
    ),
    GoRoute(
      path: walletSpotSafetyWalletHomeAssetPagePath,
      builder: (context, state) {
        return const MSXSafetyHomeAssetPage();
      },
    ),
    GoRoute(
      path: walletSpotSafetyWalletDealRecordPagePath,
      builder: (context, state) {
        return const MSXSafetyDealRecordPage();
      },
    ),
    GoRoute(
      path: walletSpotSafetyWalletSingleCoinDealRecordPagePath,
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        return MSXSafetySingleCoinDealRecordPage(
          coinModel: args[MSXConstant.singleCoinDealListKey],
            walletSafetyInfo:args[MSXConstant.safetyWalletInfo] ?? null,
            vaultHomeAssetList:args[MSXConstant.safetyHomeAssetList] ?? null,
            selectItem:args[MSXConstant.safetySelectCoinItem] ?? null,
        );
      },
    ),
    GoRoute(
      path: walletSpotSafetyDealDetailPagePath,
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        return MSXSafetyDealDetailPage(
            recordModel: args[MSXConstant.singleCoinDealListKey],
        );
      },
    ),
    GoRoute(
      path: walletSpotSafetySettingPagePath,
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        return MSXSafetySettingPage(
          bindSafety: args[MSXConstant.bindSafetyKey],
          startSafety: args[MSXConstant.startSafetyKey],
        );
      },
    ),
    GoRoute(
      path: walletSpotSafetyWalletDepositPagePath,
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        return MSXSafetyWalletDepositPage(
          balance: args[MSXConstant.depositCoinKey],
          chain: args[MSXConstant.depositChainKey],
        );
      },
    ),
    GoRoute(
      path: walletSpotSafetyWalletWithdrawPagePath,
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>? ?? {};
        final MSXSafetyCoinListData? balanceArg =
        args["balance"] as MSXSafetyCoinListData?;
        final vaultList = (args["vaultHomeAssetList"] as List<dynamic>?)
            ?.cast<MSXSafetyCoinListData>() ??
            [];
        final String? vaultAddress = args["vaultAddress"] as String?;
        final String? spotAddress = args["spotAddress"] as String?;

        return MSXSafetyWalletWithdrawPage(
          // 把 plain object 包成 Rxn
          balance: balanceArg == null
              ? null
              : Rxn<MSXSafetyCoinListData>(balanceArg),
          vaultHomeAssetList: vaultList,
          vaultAddress: vaultAddress, // 保险库钱包地址
          spotAddress: spotAddress, // 现货地址
        );
      },
    ),
    GoRoute(
      path: walletSpotSafetyDepositDetailPagePath,
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        return MSXSafetyDepositDetailRecordPage(
          id: args[MSXConstant.depositDetailIdKey],
        );
      },
    ),

    GoRoute(
      path: walletSpotSafetyAutoInvestSettingPage,
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        return  MSXSafetyAutoInvestSettingPage(
            safetyId:args[MSXConstant.autoInvestPageIdKey]??0,
        );
      },
    ),
    GoRoute(
      path: walletSmallAssetsExchangePagePath,
      builder: (context, state) {
        return const MSXWalletSmallAssetsExchangePage();
      },
    ),
    GoRoute(
      path: walletSmallAssetsExchangeHistoryPagePath,
      builder: (context, state) {
        return const MSXWalletSmallAssetsExchangeHistoryPage();
      },
    ),
  ];
}
