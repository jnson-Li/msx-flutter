import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_hold_product_list.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_new_funding_history_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_router/msx_route_navigator.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_transfer/msx_trade_page_transfer.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_untils/msx_zendesk_check_result.dart';
import 'package:msx/msx_untils/msx_help_center.dart';
import 'package:msx/msx_untils/msx_intercom_service.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_widgets/msx_option_bottom_sheet.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_add_founds_dialog.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_pdf_screen.dart';
import 'package:msx/main.dart';

String? handleWebViewUrl(String? url) {
  String res = url ?? "";
  final appHost = MSXLineSwitchManager().appHost;
  final h5Host = MSXLineSwitchManager().h5Host;
  if (res.contains("__jchost__")) {
    res = res.replaceAll("__jchost__", appHost);
  }
  if (res.contains("__h5host__")) {
    res = res.replaceAll("__h5host__", h5Host);
  }
  if (res.contains("__financehost__")) {
    res = res.replaceAll("__financehost__", appHost);
  }
  if (res.contains("__token__")) {
    res = res.replaceAll(
        "__token__", MSXUserInfoManager().getUserInfo()?.token ?? "");
  }
  if (res.contains("__userid__")) {
    res = res.replaceAll("__userid__", MSXUserInfoManager().userId ?? "");
  }
  if (res.contains("__lang__")) {
    final lang = MSXAppInfoManager().getJCLang();
    res = res.replaceAll("__lang__", lang);
  }
  if (res.contains("__zendesklang__")) {
    final lang = MSXAppInfoManager().getZendeskLang();
    res = res.replaceAll("__zendesklang__", lang);
  }
  if (res.contains("__pathLang__")) {
    final lang = MSXAppInfoManager().getWebLang();
    res = res.replaceAll("__pathLang__", lang);
  }
  if (res.contains("__currency__")) {
    res = res.replaceAll("__currency__", appHost);
  }
  if (res.contains("__platform__")) {
    res = res.replaceAll("__platform__", Platform.operatingSystem);
  }
  if (res.contains("__from__")) {
    res = res.replaceAll("__from__", "app");
  }
  if (res.contains("__version__")) {
    // js 方法版本号，这个会随着 js api 的改动二升级
    res = res.replaceAll("__version__", "4.23.0");
  }
  if (res.contains("__theme__")) {
    var currentTheme = MSXAppInfoManager().appInfo?.themeMode ?? "light";
    res = res.replaceAll("__theme__", currentTheme);
  }
  if (res.contains("__env__")) {
    var env = MSXAppInfoManager().appInfo?.envMode ?? "qa";
    res = res.replaceAll("__env__", env);
  }
  return res;
}

/// 新手引导
void openBeginnerGuide() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/futures/guide');
}

/// 计算器
void openCalculator(MSXKlineMarketType coinType, String symbol) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/futures/calculator?coinType=${coinType.value}&symbol=$symbol');
}

/// 充值详情
void openDepositDetail(BuildContext context, String? id) {
  String url = MSXWalletMainRouters.spotBillDetailPage("1", id ?? '');
  context.push(url);
}

/// 分发详情
void openDistributeDetail(BuildContext context, String? price, String? currency,
    String? side, int? timeMS, String? remark) {
  String url = MSXWalletMainRouters.spotBillDistruteNFTPage(
      type: "3",
      amount: price ?? '',
      currency: currency ?? "",
      side: side ?? '',
      timeMS: timeMS?.toString() ?? '',
      remark: remark ?? '');
  context.push(url);
}

/// 打开理财页面
void openFinancingPage(BuildContext context, {String? title}) {
  // context.push(MSXFinanceRouters.financeOverviewPage);
  context.push(MSXFinanceRouters.financeOverviewPageNew);
}

///打开新理财产品页面
void openFinancingPageNew(BuildContext context, {String? title}) {
  context.push(MSXFinanceRouters.financeProductHomePage);
}

/// 合约信息
void openFuturesInfo(MSXKlineMarketType coinType, String symbol) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/futures/info?coinType=${coinType.value}&symbol=$symbol');
}

/// 合约偏好设置
void openFuturesSettings(MSXKlineMarketType coinType) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/futures/settings?coinType=${coinType.value}');
}

/// NFT详情
void openNFTDetail(BuildContext context, String? price, String? currency,
    String? side, int? timeMS, String? remark) {
  String url = MSXWalletMainRouters.spotBillDistruteNFTPage(
      type: "4",
      amount: price ?? '',
      currency: currency ?? "",
      side: side ?? '',
      timeMS: timeMS?.toString() ?? '',
      remark: remark ?? '');
  context.push(url);
}

/// 场外交易详情
void openP2PTradingDetail(String? id) {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/p2p-trading/detail?id=$id');
}

/// 提现详情
void openWithdrawDetail(String? id, {bool fromHistory = true}) {
  if (fromHistory) {
    MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/withdraw/detail?id=$id&fromHistory=1');
  } else {
    MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/withdraw/detail?id=$id&fromHistory=0');
  }
}

///链上资金历史页面
void pushChainRecords(BuildContext context) {
  context.push(MSXRouterManifest.chainFundsHistoryPath);
}

/// 跳转到现货币种详情页面
void pushCoinDetail({String? coin}) {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/wallets/spot/bill-details?currency=$coin');
}

// 理财资产记录
void pushFinanceFundingRecords(BuildContext context) {
  pushFundingRecords(context, index: MSXSpotFundsHistoryTag.Financial);
}

/// 全部资金记录页面
/// - Parameter page:
/// "deposit" //充值
//    "withdraw" //提现
//   "transfer" //划转
//   "exchangeXT"//兑换JC
//   "OTCBuy"//买币
//   "trade"  //成交历史
//   "etf"//etf 记录
//    "distribute" //分发
// "finance" 理财
void pushFundingRecords(BuildContext context, {MSXSpotFundsHistoryTag? index}) {
  final type = index ?? MSXSpotFundsHistoryTag.Deposit;
  context.push(MSXRouterManifest.spotFundsHistoryMain(type));
}

/// 资金账户流水，USDT 与 RWA 代币的充值、提现均在此页展示
void pushNewFundingHistory(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const MSXWalletNewFundingHistoryPage()),
  );
}

/// 资产页记录入口的分流弹窗：「资产」进资金历史记录，「订单」进全部订单。
/// 弹窗在回调前已关闭，回调里可直接跳转。
Future<void> showWalletRecordEntrySheet(
  BuildContext context, {
  required VoidCallback onAssets,
  required VoidCallback onOrders,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.cvColors().bgFirst,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (sheetContext) => MSXOptionBottomSheet(
      title: context.l10n().wallet_record_entry_title,
      labels: [
        context.l10n().property,
        context.l10n().flutter_home_popup_order_title,
      ],
      trailing: MSXOptionSheetTrailing.arrow,
      onSelected: (index) {
        Navigator.of(sheetContext).pop();
        index == 0 ? onAssets() : onOrders();
      },
    ),
  );
}

///幣本位資金記錄
// 0 当前委托
// 1 历史委托
// 2 止盈止损
// 3 资金流水
void pushFuturesCFundingRecords({int? index = 0}) {
  String url = "${MSXRouteScheme.baseUri}/futures/coin-m/history-record?index=$index";
  MSXRouteNavigator.pushWithUri(url);
}

///u本位資金記錄
// 0 当前委托
// 1 历史委托
// 2 止盈止损
// 3 资金流水
void pushFuturesUFundingRecords({int? index = 0}) {
  MSXRouteNavigator.pushWithUri("${MSXRouteScheme.baseUri}/futures/usd-m/history-record?index=$index");
}

/// 跳转到杠杆的市场资产详情页
void pushMarginSymbolDetail(BuildContext context, {String? symbol}) {
  context.push(MSXRouterManifest.marginMarketDetailMainPage(symbol));
}

///跳转到快捷买币-订单
void pushP2pOrder() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/quick-buy/order');
}

///跳转到场外交易:index = buy,sell
void pushP2pTrading(BuildContext context, {String index = 'buy'}) {
  MSXP2pRouters.startP2pMainPage(context, index: index);
}

/// 跳转到现货，杠杆的所有订单页面
void pushSpotMarginOrder({String? bizType}) {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/spot/spot-margin-order?bizType=$bizType');
}

///跳转到第三方支付
Future pushThirdParty(BuildContext context, {String index = 'buy'}) async {
  await MSXP2pRouters.startP2pMainPage(context,
      type: MSXP2pType.thridParty.value, index: index);
}

/// 原生路由uri
void pushTo(BuildContext context, {String? uri}) async {
  // 兼容旧版链接：jcappinternal://jcapp.com 开头的统一转为 msxpro://app.com 后再走下方分发逻辑
  uri = MSXRouteScheme.normalizeLegacyUri(uri);
  const baseUrl = MSXRouteScheme.baseUri;
  if (uri == "$baseUrl/finance/overview" || uri == "$baseUrl/saving") {
    context.push(MSXFinanceRouters.financeOverviewPageNew);
  } else if (uri == "$baseUrl/finance/savings") {
    context.push(MSXFinanceRouters.financeOverviewPageNew);
  } else if (uri?.contains("$baseUrl/finance/launchpool") == true) {
    Uri parse = Uri.parse(uri ?? '');
    final index = parse.queryParameters['index'] ?? '0';
    context.push('${MSXFinanceRouters.financePledgePage}?index=$index');
  } else if (uri == "$baseUrl/finance/hashrate") {
    context.push(MSXFinanceRouters.financeCloudPage);
  } else if (uri == "$baseUrl/finance/shark_fin") {
    context.push(MSXFinanceRouters.financeSharkFinPage);
  } else if (uri == '$baseUrl/withdraw') {
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      context.push(MSXWalletsRouters.withdrawWithCoinSelectPath(true));
    });
  } else if (uri == '$baseUrl/strategy-trading/grid/futures') {
    // 策略网格
    pushToStrategyTrading(context);
  } else if (uri == '$baseUrl/jucard/landing') {
    //jucard落地页
    context.push(MSXCardRouters.MSX_CARD_LANDING);
  } else if (uri == '$baseUrl/ju_pay_home') {
    //jupay
    context.push(MSXRouterManifest.msxPayHome);
  } else {
    // 跟单网格校验
    final isTradeGrid = uri?.contains('/strategy-trading/grid/futures') == true;
    if (isTradeGrid) {
      // 校验开通合约
      final isOpen = await checkIsOpenFutures();
      if (!isOpen) return;
    }

    ///判断是否是合约分享
    if (uri != null) {
      Uri uriWeb = Uri.parse(uri);
      // 解析地址中的APPUrl
      String appUrl =
          Uri.decodeComponent(uriWeb.queryParameters['appUrl'] ?? '');
      if (appUrl.isNotNullOrBlank && appUrl.contains("contract_share")) {
        Uri uriData = Uri.parse(appUrl);
        // 合约分享
        // 提取查询参数
        String? symbol = uriData.queryParameters['symbol'];
        String? coinType = uriData.queryParameters['coinType'];

        /// 合约分享地址
        eventBus.fire(MSXFuturesTabSelectEvent(type: coinType, symbol: symbol),
            sticky: true);
        return;
      }
    }
    if (uri == '$baseUrl/help') {
      pushToHelp();
      return;
    }

    if (uri != null && uri.startsWith('${MSXRouteScheme.baseUri}/') == true) {
      MSXRouteNavigator.pushWithUri(uri);
    } else {
      //加入 preipo 拼接逻辑
      if (uri?.contains('preipo') == true && !uri!.contains('hidNav=')) {
        uri = uri!.contains('?') ? '$uri&hidNav=true' : '$uri?hidNav=true';
      }
      pushToWebView(url: uri);
    }
  }
}

/// 充值
/// type 1 jupay
void pushToDeposit({String? coin, String? type}) {
  //adjust 点击了充值
  MSXAdjustManager()
      .setAdjustEvent(MSXAdjustCode().initialDeposit, MSXAdEventType.Other);
  BuildContext? context = Global.navigatorKey.currentState?.context;
  if (!MSXUserInfoManager().isLogin()) {
    pushToLogin();
    return;
  } else {
    if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
      context?.let((self) {
        showBasicDialog(
            context: context,
            title: context.l10n().tips,
            content: context.l10n().creat_password_tips,
            negativeText: context.l10n().cancel,
            positiveText: context.l10n().go_create,
            positiveOnPressed: () {
              context.popHybrid();
              MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
            });
      });
      return;
    }

    context?.let((self) {
      if (coin == null || coin.isNullOrBlank) {
        context.push('${MSXWalletsRouters.addFounds}?type=$type');
      } else {
        MSXRechargeFromAccountType accountType =
            MSXRechargeFromAccountType.fromString("SPOT") ??
                MSXRechargeFromAccountType.spot;
        String path = MSXWalletsRouters.rechargeMain(coin, accountType);
        context.push(path);
      }
    });
  }
}

void pushDepositDialog(BuildContext context, {String? coin, String? type}) {
  MSXAdjustManager()
      .setAdjustEvent(MSXAdjustCode().initialDeposit, MSXAdEventType.Other);
  if (!MSXUserInfoManager().isLogin()) {
    pushToLogin();
    return;
  } else {
    if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
      context.let((self) {
        showBasicDialog(
            context: context,
            title: context.l10n().tips,
            content: context.l10n().creat_password_tips,
            negativeText: context.l10n().cancel,
            positiveText: context.l10n().go_create,
            positiveOnPressed: () {
              context.popHybrid();
              MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
            });
      });
      return;
    }
  }
  if (coin == null || coin.isNullOrEmpty) {
    showHomeAddFoundsBottomSheet(context, type: type);
  } else {
    MSXRechargeFromAccountType accountType =
        MSXRechargeFromAccountType.fromString("SPOT") ??
            MSXRechargeFromAccountType.spot;
    String path = MSXWalletsRouters.rechargeMain(coin, accountType);
    context.push(path);
  }
}

/// 小額資產兌換JC
void pushToExChangeXT() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/exchange-jc');
}

/// 钱包 spot margin futures savings
void pushToFinance({String? index}) {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/finance?index=$index');
}

/// 跳转到持有产品详情
void pushToFinancialHoldProductDetails(MSXHoldProduct item) {
  final json = item.toJson();
  final query = Uri(queryParameters: json).query;
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/financial/hold-product/detail?$query');
}

/// 跳转币本位交易
void pushToFuturesCoinMTrade({String? symbol, String? side}) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/futures/coin-m?market=${symbol ?? ''}&side=${side ?? ''}');
}

/// 跳转合约预测交易
void pushToFuturesForceTrade({String? symbol, String? side}) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/futures/predict-m?market=${symbol ?? ''}&side=${side ?? ''}');
}

/// 跳转U本位交易
void pushToFuturesUsdMTrade({String? symbol, String? side}) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/futures/usd-m?market=${symbol ?? ''}&side=${side ?? ''}');
}

/// 跳转 RWA 合约交易。复用 U 本位路由，用 product=rwa 落到 RWA 合约 Tab。
void pushToRwaFuturesTrade({String? symbol, String? side}) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/futures/usd-m?market=${symbol ?? ''}&side=${side ?? ''}&product=$msxRwaFuturesTradeProduct');
}

/// 客服
void pushToHelp() {
  //现在的
  try {
    MSXZendeskInitializer.initializeWithRetry(
      onSuccess: () {},
      onError: (e) {
        MSXZendeskInitializer.hadZendeskInit = false;
        XCMToast.error(e.toString());
      },
    );
  } catch (e) {}
}

/// 打开 Intercom 消息页；此入口只供首页客服按钮使用。
Future<void> pushToIntercom() async {
  try {
    final language = await MSXLocalizationUtils().getCurrentLan();
    final userInfo = MSXUserInfoManager().getUserInfo();
    final profile = MSXIntercomProfile.current(userInfo);
    await MSXIntercomService.instance.showCustomerService(
      isLoggedIn: MSXUserInfoManager().isLogin(),
      userId: userInfo?.userId?.toString(),
      language: language,
      profile: profile,
    );
  } catch (error, stackTrace) {
    logger.e('Open Intercom customer service failed: ${error.runtimeType}\n$stackTrace');
    final context = Global.navigatorKey.currentState?.context;
    if (context?.mounted == true) {
      XCMToast.error(
        MSXLocalizationUtils.getString(context!, 'http_server_error_toast'),
      );
    }
  }
}

/// 帮助中心(
void pushToHelpCenter() {
  pushToWebView(url: MSXHelpCenter.helpCenterUrl);
}

/// 线路切换
void pushToLineSwitch() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/line-switch');
}

///跳转到原生登录页面
void pushToLogin() {
  BuildContext? context = Global.navigatorKey.currentState?.context;
  context?.let((self) {
    MSXLoginRouters.startLoginPage(self);
  });
}

///index=transfer 划转
// loan 借款历史
// repay 还款历史
// interest 利息历史
//trade 成交历史
void pushToMarginFundingRecords({String? index = "transfer"}) {
  MSXRouteNavigator.pushWithUri(
      "${MSXRouteScheme.baseUri}/wallets/margin/funding-records?index=$index");
}

/// 跳转杠杆交易
void pushToMarginTrade({String? symbol, String? side}) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/trade/margin?market=${symbol ?? ''}&side=${side ?? ''}');
}

/// 站内信
void pushToNotification(BuildContext context, {String? type}) {
  if (MSXUserInfoManager().isLogin()) {
    context.push(MSXRouterManifest.notificationsPage(type));
  } else {
    pushToLogin();
  }
}

/// 跳转OnChain现货交易
void pushToOnChainTrade(
    {String? symbol, String? chain, String? address, String? side}) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/trade/onchain?market=${symbol ?? ''}&chain=${chain ?? ''}&address=${address ?? ''}&side=${side ?? ''}');
}

/// 个人中心
void pushToPersonalCenter() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/personal-center');
}

/// 费率折扣
void pushToRateDiscount() {
  String rateDiscount =
      MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.rateDiscount);
  pushToWebView(url: rateDiscount);
}

/// 注册
void pushToRegister() {
  BuildContext? context = Global.navigatorKey.currentState?.context;
  context?.let((self) {
    MSXLoginRouters.startRegisterPage(self);
  });
}

/// 安全中心
void pushToSafeCenter() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/security-center');
}

/// currencyId 币种id
void pushToSoftNoteWithDraw(String? currencyId) {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/softnote/withdraw?currencyId=$currencyId');
}

/// 跳转现货交易。RWA 现货详情的交易按钮传 [rwa]，落到 RWA 现货 Tab。
void pushToSpotTrade({String? symbol, String? side, bool rwa = false}) {
  final product = rwa ? '&product=${MSXSpotProduct.rwa.tradeQuery}' : '';
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/trade/spot?market=${symbol ?? ''}&side=${side ?? ''}$product');
}

/// 跳转股票交易
void pushToStockTrade({String? symbol, String? side}) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/trade/stock?market=${symbol ?? ''}&side=${side ?? ''}');
}

/// 策略交易 网格
void pushToStrategyTrading(BuildContext context,
    {String market = "btc_usdt"}) async {
  // 限制重复点击
  EasyThrottle.throttle(kThrottleCheckIsOpenFutures, const Duration(seconds: 2),
      () {
    _pushToStrategyTrading(context, market: market);
  });
}

/// 测试中心
void pushToTestCenter() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/test-center');
}

void pushToTransfer(
    {String? from, String? to, String? currency, String? symbol}) {
  if (Global.channelConfigModel?.appConfig?.showTransfer != true) {
    final context = Global.navigatorKey.currentState?.context;
    if (context != null) {
      XCMToast.message(context.l10n().transfer_not_available);
    }
    return;
  }
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/transfer?from=${from ?? ''}&to=${to ?? ''}&currency=${currency ?? ''}&symbol=${symbol ?? ''}');
}

/// 合约交易页划转。U 本位和 RWA 合约从资金账户转入，币本位和模拟盘保持原方向。
void pushToTransferWithCoinType({
  required MSXKlineMarketType coinType,
  MSXFuturesSymbolModel? symbolM,
}) {
  if (!MSXUserInfoManager().isLogin()) {
    pushToLogin();
    return;
  }
  final direction = MSXTradePageTransferDirection.forFutures(
    coinType,
    quoteCoin: symbolM?.quoteCoin,
    baseCoin: symbolM?.baseCoin,
  );
  pushToTransfer(
    from: direction.from,
    to: direction.to,
    currency: direction.currency,
    symbol: symbolM?.symbol,
  );
}

/// 实名认证信息
void pushToVerification(BuildContext context) {
  MSXIdentityVerificationRouters.goIdentityVerificationMainPage(context);
}

/// 地址证明
void pushToAddressVerification(BuildContext context) {
  MSXIdentityVerificationRouters.goIdentityVerificationAddressPage(context);
}

/// webView
void pushToWebView({String? url, String? title}) {
  url = handleWebViewUrl(url);
  if (url?.toLowerCase().endsWith('.pdf') ?? false) {
    if (Platform.isAndroid) {
      BuildContext? context = Global.navigatorKey.currentState?.context;
      context?.let((self) {
        Navigator.push(
          self,
          MaterialPageRoute(
            builder: (context) => MSXPdfScreen(
              pdfPath: url!,
              title: title ?? ' ',
            ), // 或者使用本地文件路径
          ),
        );
      });
      return;
    }
  }
  BuildContext? context = Global.navigatorKey.currentState?.context;
  context?.let((self) {
    context.push(MSXRouterManifest.webViewPage,
        extra: MSXInitRequest(url!, title: title));
  });
}

void pushToWebViewDelHandleMethod({String? url, String? title}) {
  pushToWebView(url: url, title: title);
}

/// 福利中心
void pushToWelfareCenter() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/welfare-center');
}

/// 福利中心 使用券
void pushToWelfareCenterUse({String? market, String? id, String? type}) {
  MSXRouteNavigator.pushWithUri(
      '${MSXRouteScheme.baseUri}/welfare-center/use?market=${market ?? ''}&id=${id ?? ''}&type=${type ?? ''}');
}

void pushToWelfareCenterCoupon() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/activity/coupon');
}

/// 卡券中心
void pushToCouponCenter() {
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/coupon-center');
}

/// 提现 index = 0外部提现, 1是内部提现
void pushToWithDraw({String? coin, String? index}) {
  if (coin == null && index == null) {
    MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/withdraw');
  } else if (coin != null && index == null) {
    MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/withdraw?currency=$coin');
  } else if (coin == null && index != null) {
    MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/withdraw?type=$index');
  } else {
    MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/withdraw?currency=$coin&type=$index');
  }
}

void pushWalletsPage({String? index}) {
  if (index.isNullOrBlank) {
    MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}//finance');
    return;
  }
  MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/finance?index=$index');
}

void _pushToStrategyTrading(BuildContext context,
    {String market = "btc_usdt"}) async {
  // 校验开通合约
  final isOpen = await checkIsOpenFutures();
  if (!isOpen) return;
  if (!context.mounted) return;
}
