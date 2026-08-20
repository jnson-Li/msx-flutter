import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_product_home.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_finance_order_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_finance_position_detail_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_finance_kas_landing_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_finance_smh_hash_rate_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_launchpool_home_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_purchase_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_wallet/msx_pages/msx_finance_recommend_list.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_search_page.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_overview_page_new.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_finance_cloud_power_detail.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_finance_cloud_power_home.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_new_coin_mine_detail.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_shark_fin_detail_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_shark_fin_page.dart';

/// 首页收缩页面

class MSXFinanceRouters {
  static const financeOrderPage = "/finance/order-list";

  // 理财总览
  static const financeOverviewPage = "/finance/overview";
  static const financeOverviewPageNew = "/finance/overview_new";
  static const financeProductHomePage = "/finance/finance_product_home";

  // 理财常见问题
  static const financeFAQPage = "/finance/faq";

  // 理财宝
  static const financeSavingPage = "/finance/savings";

  // 理财宝申购页面
  static const _financeSavingsPurchasePage = "/finance/savings_purchase";

  // 质押挖矿
  static const financePledgePage = "/finance/launchpool";

  // 云算力
  static const financeCloudPage = "/finance/hashrate";

  // 鲨鱼鳍
  static const financeSharkFinPage = "/finance/shark_fin";

  // 鲨鱼鳍申购页面
  static const _financeSharkFinDetailPage = "/finance/shark_fin_detail";

  // 质押挖矿申购页面
  static const financePledgeDetailPage = "/finance/staking-detail";

  // 云算力申购页面
  static const financeCloudDetailPage = "/finance/hashrate-detail";

  // SMH云算力落地页
  static const financeCloudDetailSmhPage = "/finance/hashrate-smh";

  // KAS云算力落地页
  static const financeCloudDetailKasPage = "/finance/hashrate-kas";

  // 理财钱包搜索页面
  static const financeWalletSearchPage = "/wallets/finance/search";

  // 理财持仓明细
  static const _financePositionDetails = "/finance/position-details";

  // 理财的推荐列表
  static const financeRecommendListPage = "/finance/recommend-list";

  //理财订单
  static String financeOrderListPage(int index) {
    return "$financeOrderPage?index=$index";
  }

  static String positionDetail(String positionId) {
    return "$_financePositionDetails?id=$positionId";
  }

  // 理财宝申购
  static String savingsPurchase({String? productId, required String currency}) {
    if (productId == null) {
      return "$_financeSavingsPurchasePage?currency=$currency";
    }
    return "$_financeSavingsPurchasePage?productId=$productId&currency=$currency";
  }

  // ALL云算力
  static String allHashRateDetail({
    required String productId,
    required String productType,
    required String interestCurrency,
  }) {
    if (productType == "RATE_CYCLICAL" && interestCurrency.toLowerCase() == "smh") {
      // SMH 落地页
      return "$financeCloudDetailSmhPage?productId=$productId";
    } else if (productType == "RATE_PERSISTENT" && interestCurrency.toLowerCase() == "kas") {
      // KAS 落地页
      return "$financeCloudDetailKasPage?productId=$productId";
    } else {
      // 申购界面
      return "$financeCloudDetailPage?productId=$productId&productType=$productType";
    }
  }

  // 鲨鱼鳍申购
  static String sharkFinDetail({required String target, required String optionSide}) {
    return "$_financeSharkFinDetailPage?target=$target&optionSide=$optionSide";
  }

  // 云算力
  static String hashRateDetail({required String productId, required String productType}) {
    return "$financeCloudDetailPage?productId=$productId&productType=$productType";
  }

  // SMH云算力
  static String hashRateSmhDetail({required String productId}) {
    return "$financeCloudDetailSmhPage?productId=$productId";
  }

  // KAS云算力
  static String hashRateKasDetail({required String productId}) {
    return "$financeCloudDetailKasPage?productId=$productId";
  }

  // 质押挖矿
  static String posStakingDetail({required String currency, String? productId}) {
    return "$financePledgeDetailPage?currency=$currency&financeProductType=POS_STAKING&productId=$productId";
  }

  // 新币挖矿
  static String launchPoolDetail({required String groupId}) {
    return "$financePledgeDetailPage?groupId=$groupId&financeProductType=LAUNCH_POOL";
  }

  // 新币挖矿
  static String financeRecommendList({required int currencyId}) {
    return "$financeRecommendListPage?currencyId=$currencyId";
  }

  static final routerList = [
    GoRoute(
      path: financeOrderPage,
      builder: (context, state) {
        final index = state.queryParams['index']?.toIntOrNull() ?? 0;
        return MSXFinanceOrderPage(index: index);
      },
    ),
    GoRoute(
      path: financeWalletSearchPage,
      builder: (context, state) {
        return const MSXWalletFinancialSearchPage();
      },
    ),
    GoRoute(
      path: _financePositionDetails,
      builder: (context, state) {
        return MSXFinancePositionDetailsPage(
          id: state.queryParams['id'] ?? "",
        );
      },
    ),
    GoRoute(
      path: financeOverviewPage,
      builder: (context, state) {
        return const MSXFinanceProductHomePage();
      },
    ),

    //新理财宝
    GoRoute(
      path: financeOverviewPageNew,
      builder: (context, state) {
        return const MSXFinanceOverviewPageNew();
      },
    ),
    //理财产品
    GoRoute(
      path: financeProductHomePage,
      builder: (context, state) {
        return const MSXFinanceProductHomePage();
      },
    ),

    GoRoute(
      path: financeFAQPage,
      builder: (context, state) {
        return const MSXFinanceFAQPage();
      },
    ),
    GoRoute(
      path: financeSavingPage,
      builder: (context, state) {
        return const MSXFinanceSavingsPage();
      },
    ),
    GoRoute(
      path: _financeSavingsPurchasePage,
      builder: (context, state) {
        String? productId = state.queryParams['productId'];
        String? currency = state.queryParams['currency'];
        return MSXFinanceSavingsPurchasePage(productId: productId, currency: currency ?? "");
      },
    ),
    // 质押挖矿 新币挖矿
    GoRoute(
      path: financePledgePage,
      builder: (context, state) {
        final index = state.queryParams['index']?.toIntOrNull() ?? 0;
        return MSXJCLaunchPoolHomePage(index: index);
      },
    ),
    // 云算力
    GoRoute(
      path: financeCloudPage,
      builder: (context, state) {
        return const MSXJCFinanceCloudPowerHomePage();
      },
    ),
    // 鲨鱼鳍
    GoRoute(
      path: financeSharkFinPage,
      builder: (context, state) {
        return const MSXFinanceSharkFinPage();
      },
    ),
    GoRoute(
      path: _financeSharkFinDetailPage,
      builder: (context, state) {
        String? target = state.queryParams['target'];
        String? optionSide = state.queryParams['optionSide'];
        return MSXFinanceSharkFinDetailPage(target: target, optionSide: optionSide);
      },
    ),
    // 质押挖矿 新币挖矿 申购页面
    GoRoute(
      path: financePledgeDetailPage,
      builder: (context, state) {
        String? financeProductType = state.queryParams['financeProductType'];
        String? currency = state.queryParams['currency'];
        String? groupId = state.queryParams['groupId'];
        String? productId = state.queryParams['productId'];
        return MSXJCNewCoinMineDetail(
          financeProductType: financeProductType,
          currency: currency,
          groupId: groupId,
          productId: productId,
        );
      },
    ),
    // 云算力 申购页面
    GoRoute(
      path: financeCloudDetailPage,
      builder: (context, state) {
        int? productId = state.queryParams['productId']?.toIntOrNull();
        final productType = state.queryParams['productType'] ?? "HASH_RATE";
        return MSXJCFinanceCloudPowerDetailPage(productId: productId ?? 0, productType: productType);
      },
    ),
    // 云算力 SMH的落地页
    GoRoute(
      path: financeCloudDetailSmhPage,
      builder: (context, state) {
        final productId = state.queryParams['productId'];
        return MSXJCFinanceSmhRateCyclicalPage(
          productId: productId ?? "0",
        );
      },
    ),
    // 云算力 KAS的落地页
    GoRoute(
      path: financeCloudDetailKasPage,
      builder: (context, state) {
        final productId = state.queryParams['productId'];
        return MSXJCFinanceKasLandingPage(
          productId: productId ?? "0",
        );
      },
    ),
    // 理财的推荐列表
    GoRoute(
      path: financeRecommendListPage,
      builder: (context, state) {
        final currencyId = state.queryParams['currencyId']?.toIntOrNull();
        return MSXJCFinanceRecommendList(currencyId: currencyId ?? 0);
      },
    ),
  ];
}
