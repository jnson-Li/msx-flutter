import 'package:dartx/dartx.dart';
import 'package:msx/msx_router/msx_unavailable_routes.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_routers.dart';
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';

/// 外链全部订单。product=rwa 进 RWA 现货，缺省和未知值仍是币币现货。
String msxSpotMarginOrderDeepLink({String? bizType, String? product}) {
  return MSXRouterManifest.spotAllOrdersPage(
    bizType: MSXBizType.fromString(bizType) ?? MSXBizType.spot,
    product: msxSpotProductFromTradeQuery(product),
  );
}

class MSXUriRouter {
  // 解析路由
  void parse(BuildContext context, String path,
      {Map<String, String>? queries}) {
    if (MSXUnavailableRoutes.goHomeIfBlocked(
      context,
      Uri(path: path, queryParameters: queries).toString(),
    )) {
      return;
    }
    switch (path) {
      case "/trade/pre-market":
        context.go("/");
        var event = MSXSpotTabSelectEvent(
            secondTab: 'plate',
            thirdTab: MSXAppInfoManager().isTestPackage() ? '297' : '253');
        eventBus.fire(event, sticky: true);
        MSXSymbolCallbackModel().setSpotTabSelectEvent(event);
        break;
      case "/otc/chat":
        final orderId = queries?['orderId'] ?? '0';
        MSXP2pRouters.goP2pChat(context, orderId);
        break;
      case "/p2p-trading/detail":
        final id = queries?['id'] ?? '0';
        MSXP2pRouters.goP2pOrderDetail(context, id);
        break;
      case "/personal-center":
        context.push(MSXUserCenterRouters.personalCenterPath);
        break;
      case "/ju_pay_home/savo_buy":
        context.push(MSXPayRouterManifest.MSXPaySavoBuy);
        break;
      case "/notifications":
        pushToNotification(context);
        break;
      case "/account/register":
        MSXLoginRouters.startRegisterPage(context);
        break;
      case "/account/login":
        MSXLoginRouters.startLoginPage(context);
        break;
      case "/quick-buy/p2p-trading":
        String index = queries?['index'] ?? 'buy';
        MSXP2pRouters.startP2pMainPage(context,
            index: index, type: 'p2p-trading');
        break;
      case "/quick-buy/third-party-payment":
        String index = queries?['index'] ?? 'buy';
        MSXP2pRouters.startP2pMainPage(context,
            index: index, type: 'thrid-party');
        break;
      case "/quick-buy/order":
        if (MSXUserInfoManager().isSubAccount()) {
          XCMToast.warning(context.l10n().sub_account_no_do_this);
          return;
        }
        if (MSXUserInfoManager().isLogin()) {
          String index = queries?['index'] ?? 'p2p-trading';
          MSXP2pRouters.goP2pOrderList(context, index: index);
        } else {
          pushToLogin();
        }
        break;
      case "/finance/overview":
        // context.push(MSXFinanceRouters.financeOverviewPage);
        context.push(MSXFinanceRouters.financeProductHomePage);
        break;
      case "/exchange-jc":
        context.push(MSXRouterManifest.smallExchangeXT);
        break;
      case "/futures/info":
        final coinType = MSXKlineMarketType.fromString(queries?['coinType']) ??
            MSXKlineMarketType.uType;
        final symbol = queries?['symbol'] ?? '';
        final index = queries?['index'] ?? '0';
        context.push(MSXJCFuturesRouters.inforsPage(
            coinType: coinType, symbol: symbol, index: index));
        break;
      case "/user_center/account_info":
        context.push(MSXUserCenterRouters.accountInfo);
        break;
      case "/spot/margin-loan":
        final symbol = queries?["symbol"];
        final type = queries?["type"];
        context.push(
            MSXRouterManifest.marginBorrowRepayMain(symbol ?? '', type ?? "0"));
        break;
      case "/spot/spot-margin-order":
        context.push(msxSpotMarginOrderDeepLink(
          bizType: queries?["bizType"],
          product: queries?["product"],
        ));
        break;
      case "/jc-launchpad":
        context.push(MSXRouterManifest.jcStarterPath);
        break;
      case "/market/spot":
        context.go("/");
        final tab = queries?["index"];
        if (tab == "favorites") {
          eventBus.fire(
              MSXMarketTabSelectEvent(firstTab: "quota", secondTab: "spot"),
              sticky: true);
        } else {
          eventBus.fire(
              MSXMarketTabSelectEvent(firstTab: "spot", secondTab: tab),
              sticky: true);
        }
        break;
      case "/market/zone":
        final id = queries?['id'];
        context.go("/");
        eventBus.fire(
            MSXMarketTabSelectEvent(
                firstTab: "spot", secondTab: "zone", thirdTab: id),
            sticky: true);
        break;
      case "/market/futures":
        //index = usd-m,coin-m,quanto
        context.go("/");
        final tab = queries?["index"]?.toLowerCase();
        if (tab == "quanto") {
          eventBus.fire(
              MSXMarketTabSelectEvent(firstTab: "quota", secondTab: "futures"),
              sticky: true);
        } else if (tab == "coin-m") {
          eventBus.fire(
              MSXMarketTabSelectEvent(firstTab: "futures", secondTab: "coin-m"),
              sticky: true);
        } else {
          eventBus.fire(
              MSXMarketTabSelectEvent(firstTab: "futures", secondTab: "usd-m"),
              sticky: true);
        }
        break;
      case "/trade/spot":
        final symbol = queries?["market"];
        final side = queries?["side"];
        // product=rwa 时切到 RWA 现货 Tab，缺省仍是币币现货。
        final product = msxSpotProductFromTradeQuery(queries?["product"]);
        context.go("/");
        eventBus.fire(
            MSXTradeTabSelectEvent(symbol, side, MSXKlineMarketType.spot,
                spotProduct: product),
            sticky: true);
        break;

      case "/trade/stock":
        final symbol = queries?["market"];
        final side = queries?["side"];
        context.go("/");
        eventBus.fire(
            MSXTradeTabSelectEvent(symbol, side, MSXKlineMarketType.stock),
            sticky: true);
        break;
      case "/trade/onchain":
        final symbol = queries?["market"];
        final chain = queries?["chain"];
        final address = queries?["address"];
        final side = queries?["side"];
        MSXOnChainTracker.trackNormalEvent(
          'OnChain应用内跳转到交易页面',
          extraData: {
            'path': path,
            'symbol': symbol,
            'chain': chain,
            'address': address,
            'side': side,
          },
        );
        context.go("/");
        eventBus.fire(
            MSXTradeTabSelectEvent(symbol, side, MSXKlineMarketType.onChainType,
                chain: chain, address: address),
            sticky: true);
        break;
      case "/trade/margin":
        final symbol = queries?["market"];
        final side = queries?["side"];
        context.go("/");
        eventBus.fire(
            MSXTradeTabSelectEvent(symbol, side, MSXKlineMarketType.margin),
            sticky: true);
        break;
      case "/futures":
        context.go("/");
        eventBus.fire(MSXFuturesTabSelectEvent(), sticky: true);
        break;
      // 福利中心"去使用"与 U 本位合约交易同一处理，和冷启动 MSXRedirectRouteHandler 保持一致
      case "/futures/usd-m":
      case '/welfare-center/use':
        context.go("/");
        final futuresEvent = msxFuturesTabEventFromTradeQuery(
          market: queries?["market"],
          side: queries?["side"],
          product: queries?["product"],
          experienceId: queries?["experienceId"],
        );
        if (queries?["product"] == msxRwaFuturesTradeProduct) {
          eventBus.fire(
            MSXTradeTabSelectEvent(
              futuresEvent.symbol,
              queries?["side"],
              MSXKlineMarketType.rwaFutures,
            ),
            sticky: true,
          );
        }
        eventBus.fire(futuresEvent, sticky: true);
        break;
      case "/futures/coin-m":
        context.go("/");
        final symbol = queries?["market"];
        String side = "open";
        side = queries?["side"]?.toLowerCase() == "sell" ? "close" : "open";
        eventBus.fire(
            MSXFuturesTabSelectEvent(
                type: "futures-c", side: side, symbol: symbol),
            sticky: true);
        break;
      case "/finance":
        if (MSXUserInfoManager().isLogin()) {
          context.go("/");
          final type = queries?["index"]?.toLowerCase() ?? "overview";
          eventBus.fire(MSXFinanceTabSelectEvent(type), sticky: true);
        } else {
          pushToLogin();
        }
        break;
      case "/xcard":
      case "/xcard/main":
        if (MSXUserInfoManager().isLogin()) {
          context.go("/");
          eventBus.fire(const MSXXcardTabSelectEvent(), sticky: true);
        } else {
          pushToLogin();
        }
        break;
      //充值
      case "/deposit":
        //adjust 点击了充值
        MSXAdjustManager().setAdjustEvent(
            MSXAdjustCode().initialDeposit, MSXAdEventType.Other);
        var currency = queries?["coin"] ?? queries?["currency"];
        if (currency == null || currency.isEmpty) {
          context.push(MSXWalletsRouters.rechargCoinPath);
        } else {
          MSXRechargeFromAccountType accountType =
              MSXRechargeFromAccountType.fromString("SPOT") ??
                  MSXRechargeFromAccountType.spot;
          String path = MSXWalletsRouters.rechargeMain(currency, accountType);
          context.push(path);
        }
        break;
      //划转
      case "/transfer":
        var fromAccount = queries?["from"] ?? "SPOT";
        var toAccount = queries?["to"] ?? "FUTURES_C";
        var currencyName = queries?["currency"] ?? "BTC";
        var symbolName = queries?["symbol"] ?? "";
        String path = MSXRouterManifest.transferMain(
            fromAccount, toAccount, currencyName, symbolName);
        context.push(path);
        break;
      //现货提现
      case "/withdraw":
        MSXSecurityCheckFaManager().checkSecurity(context, () {
          var currency = queries?["currency"] ?? "";
          var type = queries?["type"]?.toInt() ?? 0;
          String path = MSXRouterManifest.withdrawMain(currency, type);
          context.push(path);
        });

        break;
      //现货币种详情
      case "/wallets/spot/bill-details":
        var currency = queries?["currency"] ?? "";
        String path = MSXRouterManifest.spotCurrencyDetailMain(currency);
        context.push(path);
        break;
      //现货资金记录
      case "/wallets/funding-records":
      case "/finance/record":
        final index = MSXSpotFundsHistoryTag.fromString(queries?['index']) ??
            MSXSpotFundsHistoryTag.Deposit;
        String path = MSXRouterManifest.spotFundsHistoryMain(index);
        context.push(path);
        break;
      /*邀请返佣*/ //超级合伙人
      case "/referral":
      case "/super-partner":
        context.push(MSXRouterManifest.invitationCommissionPath);
        break;
      // jc合伙人
      case "/invitation-partner":
        context.push(MSXRouterManifest.jcPlanPath);
        break;
      // 原生福利中心为旧版本已不可用，暂时关闭该深链，恢复时取消注释
      // case "/welfare-center":
      //   context.push(
      //       '${MSXRouterManifest.welfareCenterMainPath}?index=${queries?['index']}');
      //   break;
      case "/coupon-center":
        context.push(MSXCouponCenterRouters.couponCenterPath);
        break;
      case '/personal-verification':
        // 实名认证
        MSXIdentityVerificationRouters.goIdentityVerificationMainPage(context);
        break;
      case '/futures/history-record':
        final MSXKlineMarketType coinType =
            MSXKlineMarketType.fromString(queries?["coinType"] ?? "2") ??
                MSXKlineMarketType.uType;
        final index = queries?['index'] ?? "0";
        context.push(MSXJCFuturesRouters.historyRecordPage(
            coinType: coinType, index: index));
        break;
      case '/futures/usd-m/history-record':
        final index = queries?['index'] ?? "0";
        context.push(MSXJCFuturesRouters.historyRecordPage(
            coinType: MSXKlineMarketType.uType, index: index));
        break;
      case '/futures/coin-m/history-record':
        final index = queries?['index'] ?? "0";
        context.push(MSXJCFuturesRouters.historyRecordPage(
            coinType: MSXKlineMarketType.cType, index: index));
        break;
      case '/security/verify':
        final faBizType = queries?['faBizType'] ?? "";
        final securityResp = queries?['resp'] ?? "";
        final puzzleValidateString = queries?['puzzleValidateString'] ?? "";
        context.push(
            MSXSecurityAuthenticationRouters.securityAuthenticationMain(
                faBizType: faBizType,
                securityResp: securityResp,
                puzzleValidateString: puzzleValidateString));
        break;
      case '/security-center':
        MSXUserCenterRouters.toAccountInfoPage(context, pageIndex: 1);
        break;
      case '/schedule':
        // 日程表
        context.push(MSXRouterManifest.schedule);
        break;
      case '/kline/spot':
        final type = queries?['type'];
        final market = queries?['market'];
        context.push(MSXRouterManifest.kLineMainPage(
            type: type == 'margin'
                ? MSXKlineMarketType.margin
                : MSXKlineMarketType.spot,
            symbol: market ?? ""));
        break;
      case '/kline/onchain':
        final symbol = queries?['symbol'];
        final chain = queries?['chain'];
        final address = queries?['address'];
        MSXOnChainTracker.trackNormalEvent(
          'OnChain应用内跳转到K线页面',
          extraData: {
            'path': path,
            'symbol': symbol,
            'chain': chain,
            'address': address,
          },
        );
        context.push(
          MSXRouterManifest.onChainKLineMainPage(
            symbol: symbol ?? '',
            chain: chain ?? '',
            address: address ?? '',
          ),
        );
        break;
      case '/kline/futures':
        final type = queries?['type'];
        final market = queries?['market'];
        MSXKlineMarketType? klineType;
        switch (type) {
          case "futures-u":
            klineType = MSXKlineMarketType.uType;
            break;
          case "futures-c":
            klineType = MSXKlineMarketType.cType;
            break;

          case "futures-u-delivery":
            klineType = MSXKlineMarketType.deUType;
            break;
          case "futures-c-delivery":
            klineType = MSXKlineMarketType.deCType;
            break;
          case "futures-u-demo":
            klineType = MSXKlineMarketType.simUType;
            break;
          case "futures-d-demo":
            klineType = MSXKlineMarketType.simCType;
            break;
        }
        context.push(MSXRouterManifest.kLineMainPage(
            type: klineType ?? MSXKlineMarketType.spot, symbol: market ?? ""));
        break;
      case '/wallets/finance/funding-records':
        // 现货账户资产列表
        final type = MSXSpotFundsHistoryTag.fromString(queries?['type']) ??
            MSXSpotFundsHistoryTag.Financial;
        context.push(MSXRouterManifest.spotFundsHistoryMain(type));
        break;
      case '/contract_share':
        // 合约分享地址
        // 提取查询参数
        String? symbol = queries?['symbol'];
        String? coinType = queries?['coinType'];

        /// 合约分享地址
        eventBus.fire(MSXFuturesTabSelectEvent(type: coinType, symbol: symbol),
            sticky: true);
        break;
      case '/jucard/authorization':
        String? cardId = queries?['cardId'];
        String? actionNo = queries?['actionNo'];
        String? transactionAmount = queries?['transactionAmount'];
        String? transactionCurrency = queries?['transactionCurrency'];
        String? merchantName = queries?['merchantName'];
        String? transactionTime = queries?['transactionTime'];
        String? cardNumber = queries?['cardNumber'];
        context.push(
            '${MSXCardRouters.MSX_CARD_TRADE_AUTHORIZATION}?cardId=$cardId&actionNo=$actionNo&transactionAmount=$transactionAmount&transactionCurrency=$transactionCurrency&merchantName=$merchantName&transactionTime=$transactionTime&cardNumber=$cardNumber');
        break;
      case '/add-founds':
        pushDepositDialog(context);
        break;
      case '/scanPayOrder':
        String? prepayid = queries?['prepayid'];
        var baseH5MSXPayGateway = MSXAppInfoManager()
            .getBaseH5MSXPayGateway('scanPayOrder?prepayid=$prepayid');
        pushToWebView(url: baseH5MSXPayGateway);
        break;
      case '/welfare-center-h5':
        String wealCenterUrl =
            MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUrl);
        pushToWebView(url: wealCenterUrl);
        break;
      default:
        break;
    }
  }
}
