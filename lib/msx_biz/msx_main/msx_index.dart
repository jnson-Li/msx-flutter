import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_small_assets_exchange_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_small_assets_exchange_history_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_bill.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_rwa_spot_detail.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_bill_detail.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_lock_page.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_new_funding_history_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_stock_bill.dart';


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

  /// 资金记录页面
  static const walletNewFundingHistoryPath = '/wallet/new-funding/history';

  /// 生成资金记录页声明式路由地址：默认总览不拼接参数，其余入口通过 `tab` 查询参数定位对应业务 Tab。
  static String walletNewFundingHistoryRoute({
    MSXFundingHistoryTab initialTab = MSXFundingHistoryTab.overview,
  }) {
    if (initialTab == MSXFundingHistoryTab.overview) {
      return walletNewFundingHistoryPath;
    }
    return Uri(
      path: walletNewFundingHistoryPath,
      queryParameters: {'tab': initialTab.queryName},
    ).toString();
  }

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
    // 安全钱包/金库已退役，旧链接回首页且不加载原资产页面。
    GoRoute(path: walletSpotSafetyWalletUnbindPagePath, redirect: (_, __) => '/'),
    GoRoute(path: walletSpotSafetyWalletHomeAssetPagePath, redirect: (_, __) => '/'),
    GoRoute(path: walletSpotSafetyWalletDealRecordPagePath, redirect: (_, __) => '/'),
    GoRoute(path: walletSpotSafetyWalletSingleCoinDealRecordPagePath, redirect: (_, __) => '/'),
    GoRoute(path: walletSpotSafetyDealDetailPagePath, redirect: (_, __) => '/'),
    GoRoute(path: walletSpotSafetySettingPagePath, redirect: (_, __) => '/'),
    GoRoute(path: walletSpotSafetyWalletDepositPagePath, redirect: (_, __) => '/'),
    GoRoute(path: walletSpotSafetyWalletWithdrawPagePath, redirect: (_, __) => '/'),
    GoRoute(path: walletSpotSafetyDepositDetailPagePath, redirect: (_, __) => '/'),
    GoRoute(path: walletSpotSafetyAutoInvestSettingPage, redirect: (_, __) => '/'),
    GoRoute(
      path: walletSmallAssetsExchangePagePath,
      builder: (context, state) {
        return const MSXWalletSmallAssetsToJuPage();
      },
    ),
    GoRoute(
      path: walletSmallAssetsExchangeHistoryPagePath,
      builder: (context, state) {
        return const MSXWalletSmallAssetsToJuHistoryPage();
      },
    ),
    GoRoute(
      path: walletNewFundingHistoryPath,
      builder: (context, state) {
        final initialTab = MSXFundingHistoryTab.fromQuery(
          state.queryParams['tab'],
        );
        return MSXWalletNewFundingHistoryPage(initialTab: initialTab);
      },
    ),
  ];
}
