import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:msx/msx_performance/msx_page_load_observer.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_page.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_routers.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_simple_bind_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_apply_card_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_application_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_bind_card_page.dart';
import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_application/msx_application_routes.dart';
import 'package:msx/msx_biz/msx_country_code/msx_router/msx_country_code_router.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_launchpad_main_page.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_main/msx_main_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_funds_history_main.dart';
import 'package:msx/msx_biz/msx_margin/msx_market_detail/msx_margin_market_detail_main_page.dart';
import 'package:msx/msx_biz/msx_settings/msx_index.dart';
import 'package:msx/msx_biz/msx_timetable/msx_timetable_main_page.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_page.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_page.dart';
import 'package:msx/msx_home/msx_new/msx_home_view.dart';
import 'package:msx/msx_invitation/msx_invitation_friend_records.dart';
import 'package:msx/msx_invitation/msx_invitation_jc_partner.dart';
import 'package:msx/msx_invitation/msx_invitation_routers.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_early_warning_all_settings_page.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_early_warning_setting_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_k_line_fullscreen_page.dart';
import 'package:msx/msx_k_line/msx_k_line_interval_sort_page.dart';
import 'package:msx/msx_k_line/msx_k_line_oritation_page.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_on_chain_k_line_oritation_page.dart';
import 'package:msx/msx_k_line/msx_stock/msx_stock_k_line_oritation_page.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_page.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_boll_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_ma_ema_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_macd_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_sar_page.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_page/msx_fav_edit_page.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_notifications_main_page.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_currency_set_page.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_lan_change_page.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_preferences_setting_main.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';
import 'package:msx/msx_router/msx_route_generator.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_main.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_all_order_main_page.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_spot/msx_history_order_detail_widget.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_page/msx_event_transaction_history_page.dart';
import 'package:msx/msx_spot_trade/msx_spot_preference_setting_page.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_history_order/msx_on_chain_all_order_page.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_page/msx_on_chain_preference_setting_page.dart';
import 'package:msx/msx_stocks/msx_pages/msx_stock_preference_setting_page.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_transfer/msx_transfer_currency_select.dart';
import 'package:msx/msx_transfer/msx_transfer_main.dart';
import 'package:msx/msx_transfer/msx_transfer_market_select.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_router/msx_retired_web3_routes.dart';
import 'package:msx/msx_welfare_center/msx_welfare_center_main_page.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:mmkv/mmkv.dart';
import 'package:sensors_analytics_flutter_plugin/sensors_analytics_flutter_plugin.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_questionnaire_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_questionnaire/msx_futures_questionnaire_ submitted_page.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_questionnaire/msx_futures_questionnaire_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_router/msx_launchpad_routers.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_small_exchange_jc/msx_small_exchange_jc.dart';
import 'package:msx/msx_biz/msx_system_maintenance_page.dart';
import 'package:msx/msx_common_page/msx_qr_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_transaction_details_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_pay_setting_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_result_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_result_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payer_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payee_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_compliance_page.dart';
import 'package:msx/msx_home/msx_home_vajra_search.dart';
import 'package:msx/msx_home/msx_home_login_page.dart';
import 'package:msx/msx_home/msx_home_vajra_edit_page.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_invitation/msx_invitation_main.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_routers.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_charts/msx_charts_setting.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_charts/msx_kline_land_style.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_indicator_settings.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_kdj_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_obv_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_rsi_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_stochRSI_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_wr_page.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_stocks/msx_convert/msx_stock_convert_page.dart';

class MSXMyNavigatorObs extends NavigatorObserver {
  final HostAppInfoApi _hostAppInfoApi = HostAppInfoApi();

  /// 路由调试日志：输出操作类型、路径以及页面对应的 Widget 类名，
  /// 便于在 go_router 只打印路径（如 popping /edit_account_info）时定位到具体页面类。
  /// 观察者回调发生在 build 阶段，解析页面类名延迟到帧结束后进行
  void _logRouteAction(String action, Route? route, Route? targetRoute) {
    if (!kDebugMode) return;
    final fromLocation = route?.settings.name;
    final toLocation = targetRoute?.settings.name;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('[MSXRoute] $action: $fromLocation'
          '(${_resolvePageName(route)}) -> $toLocation'
          '(${_resolvePageName(targetRoute)})');
    });
  }

  /// 从路由中解析出真实页面 Widget 的类名：
  /// go_router 页面的 settings 是持有页面 Widget 的 Page，但页面被 Builder
  /// 包裹，因此拿不到直接类名时，在路由子树中按实例身份找到该 Builder
  /// 元素，其子元素即为真实页面 Widget
  Widget? _resolvePageWidget(Route? route) {
    if (route == null) return null;
    final settings = route.settings;
    if (settings is Page) {
      try {
        final dynamic child = (settings as dynamic).child;
        if (child is Widget && child is! Builder) {
          // 自定义 pageBuilder 直接返回页面 Widget 的情况
          return child;
        }
        if (child is Builder) {
          final context = route is ModalRoute ? route.subtreeContext : null;
          final Element? builderElement = _findElementOfWidget(context, child);
          if (builderElement != null) {
            Element? pageElement;
            builderElement.visitChildElements((e) {
              pageElement ??= e;
            });
            return pageElement?.widget;
          }
        }
      } catch (_) {
        // 解析失败时退回 null，由调用方兜底展示路由 name
      }
    }
    return null;
  }

  /// 在元素子树中按 Widget 实例身份查找对应元素，深度优先遍历
  Element? _findElementOfWidget(BuildContext? rootContext, Widget target) {
    Element? found;
    void visit(Element element) {
      if (found != null) return;
      if (identical(element.widget, target)) {
        found = element;
        return;
      }
      element.visitChildElements(visit);
    }

    if (rootContext is Element) visit(rootContext);
    return found;
  }

  /// 页面类名解析失败时退回路由 name，保证日志始终有输出
  String _resolvePageName(Route? route) {
    return _resolvePageWidget(route)?.runtimeType.toString() ??
        route?.settings.name ??
        'null';
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    _logRouteAction('pop', route, previousRoute);
    _hostAppInfoApi.flutterRouteUpdated("pop", hostUUID, route.settings.name,
        route.navigator?.canPop() == true);
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    _logRouteAction('push', previousRoute, route);
    _hostAppInfoApi.flutterRouteUpdated("push", hostUUID, route.settings.name,
        route.navigator?.canPop() == true);
  }

  @override
  void didRemove(Route route, Route? previousRoute) {
    super.didRemove(route, previousRoute);
    _logRouteAction('remove', route, previousRoute);
    _hostAppInfoApi.flutterRouteUpdated("remove", hostUUID, route.settings.name,
        route.navigator?.canPop() == true);
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    _logRouteAction('replace', oldRoute, newRoute);
    _hostAppInfoApi.flutterRouteUpdated("replace", hostUUID,
        newRoute?.settings.name, newRoute?.navigator?.canPop() == true);
  }

  @override
  void didStopUserGesture() {}
}

final dialogObserver = MSXDialogObserver();

class MSXDialogObserver extends NavigatorObserver {
  final Set<Route<dynamic>> _activeDialogRoutes = <Route<dynamic>>{};

  bool get isDialogShown => _activeDialogRoutes.isNotEmpty;

  void clear() {
    _activeDialogRoutes.clear();
  }

  bool _isDialogRoute(Route<dynamic>? route) =>
      route is DialogRoute || route is RawDialogRoute;

  void _removeDialogRoute(Route<dynamic>? route) {
    if (_isDialogRoute(route)) {
      _activeDialogRoutes.remove(route);
    }
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    if (_isDialogRoute(route)) {
      _activeDialogRoutes.add(route);
    }
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    _removeDialogRoute(route);
    super.didPop(route, previousRoute);
  }

  @override
  void didRemove(Route route, Route? previousRoute) {
    _removeDialogRoute(route);
    super.didRemove(route, previousRoute);
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    _removeDialogRoute(oldRoute);
    if (_isDialogRoute(newRoute) && newRoute != null) {
      _activeDialogRoutes.add(newRoute);
    }
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }
}

final _navigatorObserver = MSXMyNavigatorObs();
final _pageLoadObserver = MSXPageLoadObserver();
// 获取导航器的context
BuildContext? getNavigatorContext = _navigatorObserver.navigator?.context;

class MSXRouterManifest {
  static const mainPage = "/";
  static const xcardMainPath = "/xcard/main";
  static const xcardApplicationPath = "/xcard/application";
  static const xcardApplyCardPath = "/xcard/apply-card";
  static const xcardSimpleBindPath = "/xcard/simple-bind";
  static const xcardBindCardPath = "/xcard/bind-card";
  static const xcardTransactionDetailsPath = "/xcard/transaction-details";
  static const xcardPaySettingPath = "/xcard/pay-setting";
  static const xcardOpenCardPath = "/xcard/open-card";
  static const xcardOpenCardResultPath = "/xcard/open-card/result";
  static const globalTransferPath = "/global-transfer";
  static const globalTransferResultPath = "/global-transfer/result";
  static const globalTransferPayerKycPath = "/global-transfer/payer-kyc";
  static const globalTransferPayeeKycPath = "/global-transfer/payee-kyc";
  static const globalTransferCompliancePath = "/global-transfer/compliance-documents";

  /// 首页
  static const homePath = '/home';

  /// 首页排行榜
  static const homeListPath = '/home/list';

  /// 首页链上排行榜
  static const homeListChainPath = '/home/chain/list';

  /// 金刚区编辑
  static const vajraEditPath = '/home/vajra-edit';

  /// 金刚区搜索
  static const vajraSearchPath = '/home/vajra-search';

  /// 扫码登录结果页
  static const qrLoginPath = '/home/qr-login';

  //发红包主页面
  static const redPacketMainPath = "/red-packet-main";

  //现货资产列表
  static const spotAssetCoinList = "/spot-asset-coin-list";

  static const redPacketSucceedPath = "/red-packet-succeed";

  /// 红包收发历史
  static const redPacketHistoryPath = '/red-packet-history';

  //合约信息页面
  static const futuresInformationPage = "/futures_information_page";

  /// 红包领取历史详情
  static const redPacketHistoryDetailPath = '/red-packet-history-detail';

  /// 福利中心首页
  static const welfareCenterMainPath = '/benefit-center';

  //邀请返佣
  static const invitationCommissionPath = '/invitation_commission';

  //邀请记录
  static const invitationFriendRecordPath = '/invitation_friend_record';

  //JCStarter主页面
  static const jcStarterPath = '/jc-launchpad';

  //jc合伙人计划页面
  static const jcPlanPath = "/invitation-partner";

  /// on chain K线详情页
  static const onChainKLinePath = '/on-chain-k-line';

  static const stockKLinePath = '/stock-k-line';

  /// K线详情主页
  static const kLineMainPath = '/k-line-main';

  /// 全屏K线
  static const kLineFullscreenPath = '/k-line-fullscreen';

  /// 价格预警设置页
  static const earlyWarningPath = '/early-warning';

  /// 全部预警页
  static const earlyWarningAllSettingsPath = '/early-warning-all-settings';

  /// 周期排序
  static const kLineIntervalSortPath = '/k-line-interval-sort';

  ///k线-指标设置页面
  static const kLineIndicatorSettingsPath = '/kline-indicator-setting';

  ///k线-图表设置页面
  static const chartsSettingPath = '/charts-setting';

  ///k线-阳线样式
  static const klineLandPath = '/kline-land';

  ///k线-MA,EMA的页面
  static const klineMaEmaPath = '/kline-ma-ema';

  ///k线-BOLL页面
  static const klineBollPath = '/kline-boll';

  ///k线-SAR页面
  static const klineSarPath = '/kline-sar';

  ///k线-MACD页面
  static const klineMacdPath = '/kline-macd';

  ///k线-KDJ页面
  static const klineKdjPath = '/kline-kdj';

  ///k线-RSI页面
  static const klineRsiPath = '/kline-rsi';

  ///k线-WR页面
  static const klineWrPath = '/kline-wr';

  ///k线-OBV页面
  static const klineObvPath = '/kline-obv';

  ///k线-StochRSI页面
  static const klineStochRSIPath = '/kline-stochRSI';

  ///现货-杠杆交易页面
  static const spotTradePath = '/spot-trade';

  ///交易页面
  static const tradePath = '/trade';

  ///编辑自选页面
  static const editOptionalPath = '/edit-optional';

  ///财务
  static const walletMainPath = "/wallet-main";

  ///现货偏好设置页面
  static const spotPreferenceSetting = '/spot-preference-setting';

  ///股票偏好设置页面
  static const stockPreferenceSetting = '/stock-preference-setting';

  ///链上交易偏好设置页面
  static const onChainPreferenceSetting = '/on-chain-preference-setting';

  // 合约偏好设置页面
  static const futuresSettingsPath = '/futures-preference-setting';

  // 合约计算器页面
  static const futuresCalculatorPath = '/futures-caculator-page';

  /// jupay main entry
  static const msxPayHome = '/ju_pay_home';

  /// 通知
  static const notifications = '/notifications';

  /// 划转
  static const transferMainPath = '/transfer_main';

  /// 股票 兑换
  static const stockConvert = '/stock/convert';

  /// 划转
  static const spotCurrencyDetailPath = '/wallet/spot/bill';

  /// 划转币种
  static const transferCurrencyPath = '/transfer_currency';

  /// 划转市场
  static const transferMarketPath = '/transfer_market';

  /// 现货账户资产列表
  static const spotFundsHistoryPath = '/spot_funds_history_main';

  /// 链上账户资产列表
  static const chainFundsHistoryPath = '/chain_funds_history_main';

  //现货全部订单
  static const spotAllOrders = '/spot/spot-margin-order';

  //股票全部订单
  static const stockAllOrders = '/stock/stock-margin-order';

  //历史委托详情页面
  static const historyOrderDetail = '/spot/history-order-detail';

  /// 事件合约历史持仓
  static const eventTransactionHistory = '/event/transaction-history';

  ///偏好设置页面
  static const preferenceSetting = '/preference_setting';

  ///语言切换
  static const lanChange = '/lan_change';

  ///计价方法
  static const currencySet = '/currency_set';

  ///小额资产兑换JC
  static const smallExchangeXT = '/small-exchange-jc';

  ///授权页面
  static const authPage = '/auth/auth_main';

  /// 日程表
  static const schedule = '/schedule';

  /// 小组件教程
  static const widgetCourse = '/widget-course';

  // 合约下单满意度调查
  static const futuresQuestionnaire = '/futures-questionnaire';

  // 合约下单满意度调查-已提交
  static const futuresQuestionnaireFinish = '/futures-questionnaire-finish';

  /// on chain 历史订单
  static const onChainHistoryOrderPath = '/on-chain-history-order';

  /// 杠杆借还款
  static const marginBorrowRepayPath = '/margin_borrow_to_repay';

  /// 杠杆市场
  static const marginMarketPath = '/margin_market_select';

  /// 杠杆市场
  static const marginCurrencyPath = '/margin_currency_select';

  /// 杠杆市场资金详情页面
  static const marginMarketDetailMainPath = '/margin_market_detail_main_page';

  static const klineTimeZoneSetting = '/kline/timezone-setting';

  static const scanQrPage = "/common/qr-page";

  static const webViewPage = "/webview";

  ///跳转到系统维护页面
  static void goSystemMaintenancePage(BuildContext context,
      {MSXServerStatusModel? serverStatusModel}) {
    Navigator.push(
        context,
        MSXPerformancePageRoute(
            builder: (context) => MSXSystemMaintenancePage(
                  serverStatusModel: serverStatusModel,
                )));
  }

  /// 市场排行榜单
  static void goHomeListPage(BuildContext context) {
    context.push(homeListPath);
  }

  /// 链上市场排行榜单
  static void goHomeChainListPage(BuildContext context, {int? index}) {
    context.push('$homeListChainPath?index=$index');
  }

  static goAuthPage(BuildContext context,
      {required String clientId,
      required String redirectUri,
      required String responseType,
      required String scope}) {
    context.push(
        '$authPage?response_type=$responseType&client_id=$clientId&redirect_uri=$redirectUri&scope=$scope');
  }

  static void historyOrderDetailPage(BuildContext context,
      {required MSXBizType bizType, MSXSpotOrderInfo? spotOrderInfo,
      MSXSpotProduct product = MSXSpotProduct.spot}) {
    Navigator.push(
      context,
      MSXPerformancePageRoute(
          builder: (context) => MSXHistoryOrderDetailWidget(
                bizType: bizType,
                product: product,
                spotOrderInfo: spotOrderInfo,
              )),
    );
  }

  static String spotAllOrdersPage({required MSXBizType bizType,
      MSXSpotProduct product = MSXSpotProduct.spot}) {
    return '$spotAllOrders?bizType=${bizType.value}&product=${product.name}';
  }

  static String stockAllOrdersPage() {
    return stockAllOrders;
  }

  // 红包发送成功页面
  static String redPacketSucceed(
      {required String typeEnum,
      required String totalAmount, // 红包总额
      required String coinName, // 币种名称
      required String redPacketId, // 分享ID
      required String desc,
      bool showSucceedTitle = true}) {
    // 描述
    return "$redPacketSucceedPath?type=$typeEnum&totalAmount=$totalAmount&coinName=$coinName&redPacketId=$redPacketId&desc=$desc&showSucceedTitle=$showSucceedTitle";
  }

  /// 红包领取历史详情页面
  static String redPacketHistoryDetail(
      {required String redPacketId,
      required bool isSender,
      String? senderName,
      String? takeAmount}) {
    return '$redPacketHistoryDetailPath?redPacketId=$redPacketId&isSender=$isSender&senderName=$senderName&takeAmount=$takeAmount';
  }

  /// onChain K线详情主页
  static String onChainKLineMainPage(
      {required String symbol,
      required String chain,
      required String address,
      String? enterFrom}) {
    return '$onChainKLinePath?symbol=$symbol&chain=$chain&address=$address&enterFrom=$enterFrom}';
  }

  /// on chain 历史订单
  static String onChainHistoryOrderPage(
      {required String symbol,
      required String chain,
      required String chainCoinSymbol,
      required String address}) {
    return '$onChainHistoryOrderPath?symbol=$symbol&chain=$chain&chainCoinSymbol=$chainCoinSymbol&address=$address';
  }

  /// K线详情主页
  static String kLineMainPage(
      {required MSXKlineMarketType type,
      required String symbol,
      String? initPrice,
      String? enterFrom}) {
    return '$kLineMainPath?marketType=${type.value}&symbol=$symbol&initPrice=$initPrice&enterFrom=$enterFrom';
  }

  /// K线详情主页
  static String kLineMainPageV2(
      {required MSXKlineMarketType type,
      required String symbol,
      String? initPrice}) {
    return '$kLineMainPath?marketType=${type.value}&symbol=$symbol&initPrice=$initPrice';
  }

  /// K线详情主页
  static String stockKLineMainPage({
    required String symbol,
  }) {
    return '$stockKLinePath?symbol=$symbol';
  }

  /// 全屏K线
  static String kLineFullscreenPage(
      {required MSXKlineMarketType type, required String symbol}) {
    return '$kLineFullscreenPath?marketType=${type.value}&symbol=$symbol';
  }

  /// 价格预警设置页
  static String earlyWarningPage(
      {required MSXKlineMarketType type, required String symbol}) {
    return '$earlyWarningPath?marketType=${type.value}&symbol=$symbol';
  }

  /// 周期排序
  static String kLineIntervalSortPage(
      {required MSXKlineMarketType marketType}) {
    return '$kLineIntervalSortPath?marketType=${marketType.value}';
  }

  /// MA,EMA 设置页面
  static String maEmaPage({required String title}) {
    return '$klineMaEmaPath?title=$title';
  }

  /// 现货交易页面
  static String spotTradePage({required String spotOrMargin}) {
    return '$spotTradePath?spotOrMargin=$spotOrMargin';
  }

  ///编辑自选页面
  static String editOptionalPage({required int index}) {
    return '$editOptionalPath?index=$index';
  }

  /// 扫码登录结果页
  static String qrLoginPage({
    required bool isSuccess,
    String? qrKey,
    String? privateKey,
    String? clientDeviceName,
    String? clientIp,
    String? clientIpAddr,
  }) {
    var privKey = privateKey;
    if (privateKey != null) {
      privKey = Uri.encodeComponent(privateKey);
    }
    return '$qrLoginPath?isSuccess=${isSuccess ? '1' : '0'}&qrKey=$qrKey&privateKey=$privKey&clientDeviceName=$clientDeviceName&clientIp=$clientIp&clientIpAddr=$clientIpAddr';
  }

  /// 划转页面
  static String spotCurrencyDetailMain(String currencyName) {
    String path =
        '${MSXRouterManifest.spotCurrencyDetailPath}?currency=$currencyName';
    return path;
  }

  /// 提现页面
  static String withdrawMain(String currencyName, int type) {
    String path = "";
    if (currencyName.isNotNullOrBlank) {
      path =
          '${MSXWalletsRouters.withdrawMainPath}?coin=$currencyName&type=$type';
    } else {
      path = '${MSXWalletsRouters.withdrawCoinPath}?pop=1';
    }
    return path;
  }

  /// 划转页面
  static String transferMain(String fromAccount, String toAccount,
      String currencyName, String symbolName) {
    String path =
        '${MSXRouterManifest.transferMainPath}?fromAccount=$fromAccount&toAccount=$toAccount'
        '&currencyName=$currencyName&symbolName=$symbolName';
    return path;
  }

  /// 划转币种页面
  static String transferCurrencyMain(
      String fromAccount, String toAccount, String symbolName) {
    String path =
        '${MSXRouterManifest.transferCurrencyPath}?fromAccount=$fromAccount&toAccount=$toAccount&symbolName=$symbolName';
    return path;
  }

  /// 划转市场页面
  static String transferMarketMain(String fromAccount, String toAccount) {
    String path =
        '${MSXRouterManifest.transferMarketPath}?fromAccount=$fromAccount&toAccount=$toAccount';
    return path;
  }

  /// 现货资金历史页面
  static String spotFundsHistoryMain(MSXSpotFundsHistoryTag type,
      {bool includeDepositWithdraw = true,
      MSXSpotProduct product = MSXSpotProduct.spot}) {
    String path =
        '${MSXRouterManifest.spotFundsHistoryPath}?type=${type.value}';
    if (!includeDepositWithdraw) {
      path += '&$spotFundsHistoryDepositWithdrawQuery=0';
    }
    if (product == MSXSpotProduct.rwa) {
      path += '&product=${product.tradeQuery}';
    }
    return path;
  }

  /// 链上资金历史页面
  static String walletChainFundsHistory() {
    String path = MSXRouterManifest.chainFundsHistoryPath;
    return path;
  }

  /// 杠杆借还款页面
  static String marginBorrowRepayMain(String symbolName, String type) {
    String path =
        '${MSXRouterManifest.marginBorrowRepayPath}?symbolName=$symbolName&type=$type';
    return path;
  }

  /// 杠杆市场页面
  static String marginMarketMain() {
    String path = MSXRouterManifest.marginMarketPath;
    return path;
  }

  /// 杠杆币种页面
  static String marginCurrencyMain(String symbolName) {
    String path =
        '${MSXRouterManifest.marginCurrencyPath}?symbolName=$symbolName';
    return path;
  }

  /// 通知中心
  static String notificationsPage(String? type) {
    return '${MSXRouterManifest.notifications}?type=$type';
  }

  /// 杠杆市场资产详情页面
  static String marginMarketDetailMainPage(String? symbolName) {
    return '${MSXRouterManifest.marginMarketDetailMainPath}?symbolName=$symbolName';
  }
}

MMKV mmkvStorage = MMKV.defaultMMKV();

/// The route configuration.
final GoRouter routers = GoRouter(
  debugLogDiagnostics: false,
  navigatorKey: Global.navigatorKey,
  observers: SANavigatorObserver.wrap([
    _navigatorObserver,
    _pageLoadObserver,
    defaultLifecycleObserver,
    dialogObserver,
  ]),
  redirect: (context, state) {
    // 使用 MSXRedirectRouteHandler 处理所有路由
    final redirectPath =
        MSXRedirectRouteHandler.handleInitialRoute(state.location);

    // 如果返回的路径与当前路径相同，避免无限重定向
    if (redirectPath == state.location) {
      return null;
    }
    // 如果返回 null，表示不需要重定向
    if (redirectPath == null) {
      return null;
    }
    final redirectUri = Uri.parse(redirectPath);
    return redirectUri.toString();
  },
  routes: _pageLoadObserver.registerRoutes(<RouteBase>[
    ...MSXCountryCodeRouters.routersList,
    ...MSXSettingsRouters.routersList,
    ...MSXFinanceRouters.routerList,
    ...MSXJCFuturesRouters.routerList,
    ...MSXUserCenterRouters.routersList,
    ...MSXIdentityVerificationRouters.routersList,
    ...MSXSecurityCenterRouters.routersList,
    ...MSXSecurityAuthenticationRouters.routersList,
    ...MSXLoginRouters.routersList,
    ...MSXWalletsRouters.routersList,
    ...MSXLaunchpadRouters.routersList,
    ...MSXWeb3WalletsRouters.routersList,
    ...MSXApplicationRouters.routersList,
    ...MSXWalletMainRouters.mainRouters,
    ...MSXCouponCenterRouters.routersList,
    ...MSXNewsPointRouters.routersList,
    ...MSXInvitationRouters.routersList,
    ...MSXRouteGenerator.generateRoutes(),
    GoRoute(
      path: MSXRouterManifest.mainPage,
      builder: (context, state) {
        return const MSXMainPage();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.homePath,
      builder: (context, state) {
        return const MSXHomeView();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.qrLoginPath,
      builder: (context, state) {
        var privKey = state.queryParams['privateKey'];
        if (privKey != null) {
          privKey = Uri.decodeComponent(privKey);
        }
        return MSXHomeLoginPage(
          isSuccress: state.queryParams['isSuccess'] == '1',
          qrKey: state.queryParams['qrKey'],
          privateKey: privKey,
          clientDeviceName: state.queryParams['clientDeviceName'],
          clientIp: state.queryParams['clientIp'],
          clientIpAddr: state.queryParams['clientIpAddr'],
        );
      },
    ),
    GoRoute(
      path: MSXRouterManifest.klineTimeZoneSetting,
      builder: (BuildContext context, GoRouterState state) {
        return const MSXTimeZoneSettingPage();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.welfareCenterMainPath,
      builder: (context, state) {
        return MSXWelfareCenterMainPage(
            defaultIndex: state.queryParams['index']?.toIntOrNull());
      },
    ),
    GoRoute(
      path: MSXRouterManifest.invitationCommissionPath,
      builder: (context, state) {
        return const MSXInvitationMainPage();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.invitationFriendRecordPath,
      builder: (context, state) {
        return const MSXInvitationFriendRecord();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.vajraEditPath,
      builder: (context, state) {
        return const MSXHomeVajraEditPage();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.vajraSearchPath,
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        return MSXHomeVajraSearchPage(sourceList: args["sourceList"]);
      },
    ),
    GoRoute(
        path: MSXRouterManifest.jcPlanPath,
        builder: (context, state) {
          return const MSXInvitationJCParterner();
        }),
    GoRoute(
        path: MSXRouterManifest.jcStarterPath,
        builder: (context, state) {
          return const MSXLaunchpadMainPage();
        }),
    GoRoute(
      path: MSXRouterManifest.onChainHistoryOrderPath,
      builder: (context, state) {
        return MSXOnChainAllOrderPage(
          symbol: state.queryParams['symbol'] ?? '',
          chain: state.queryParams['chain'] ?? '',
          chainCoinSymbol: state.queryParams['chainCoinSymbol'] ?? '',
          address: state.queryParams['address'] ?? '',
        );
      },
    ),
    GoRoute(
      path: MSXRouterManifest.onChainKLinePath,
      builder: (context, state) {
        return MSXOnChainKlineOrientationPage(
          symbol: state.queryParams['symbol'] ?? '',
          chain: state.queryParams['chain'] ?? '',
          address: state.queryParams['address'] ?? '',
          enterFrom: state.queryParams['enterFrom'] ?? '',
        );
      },
    ),
    GoRoute(
      path: MSXRouterManifest.kLineMainPath,
      builder: (context, state) {
        return MSXKlineOrientationPage(
          marketType: state.queryParams['marketType'] ?? '1',
          symbol: state.queryParams['symbol'] ?? 'btc_usdt',
          initPrice: state.queryParams['initPrice'] ?? '--',
          enterFrom: state.queryParams['enterFrom'] ?? '',
        );
      },
    ),
    GoRoute(
      path: MSXRouterManifest.stockKLinePath,
      builder: (context, state) {
        return MSXStockKlineOrientationPage(
          symbol: state.queryParams['symbol'] ?? 'apple_usdt',
        );
      },
    ),
    GoRoute(
      path: MSXRouterManifest.kLineFullscreenPath,
      builder: (context, state) {
        return MSXKLineFullscreenPage(
          marketType: state.queryParams['marketType'] ?? '1',
          symbol: state.queryParams['symbol'] ?? 'btc_usdt',
        );
      },
    ),
    GoRoute(
      path: MSXRouterManifest.earlyWarningPath,
      builder: (context, state) {
        return MSXEarlyWarningSettingPage(
          marketType: MSXKlineMarketType.fromString(
                  state.queryParams['marketType'] ?? '1') ??
              MSXKlineMarketType.spot,
          symbol: state.queryParams['symbol'] ?? 'btc_usdt',
        );
      },
    ),
    GoRoute(
      path: MSXRouterManifest.earlyWarningAllSettingsPath,
      builder: (context, state) {
        return const MSXEarlyWarningAllSettingsPage();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.kLineIntervalSortPath,
      builder: (context, state) {
        return MSXKlineIntervalSortPage(
          marketType: state.queryParams['marketType'] ?? '1',
        );
      },
    ),
    GoRoute(
        path: MSXRouterManifest.futuresInformationPage,
        builder: (context, state) {
          return const MSXFuturesInformationPage();
        }),
    GoRoute(
        path: MSXRouterManifest.kLineIndicatorSettingsPath,
        builder: (context, state) {
          return const MSXIndicatorSettings();
        }),
    GoRoute(
        path: MSXRouterManifest.chartsSettingPath,
        builder: (context, state) {
          return const MSXChartsSetting();
        }),
    GoRoute(
        path: MSXRouterManifest.klineLandPath,
        builder: (context, state) {
          return const MSXKlineLandStyle();
        }),
    GoRoute(
        path: MSXRouterManifest.klineMaEmaPath,
        builder: (context, state) {
          return MSXMaEmaPage(title: state.queryParams['title'] ?? '');
        }),
    GoRoute(
        path: MSXRouterManifest.klineBollPath,
        builder: (context, state) {
          return const MSXBollPage();
        }),
    GoRoute(
        path: MSXRouterManifest.klineSarPath,
        builder: (context, state) {
          return const MSXSarPage();
        }),
    GoRoute(
        path: MSXRouterManifest.klineMacdPath,
        builder: (context, state) {
          return const MSXMacdPage();
        }),
    GoRoute(
        path: MSXRouterManifest.klineKdjPath,
        builder: (context, state) {
          return const MSXKdjPage();
        }),
    GoRoute(
        path: MSXRouterManifest.klineRsiPath,
        builder: (context, state) {
          return const MSXRsiPage();
        }),
    GoRoute(
        path: MSXRouterManifest.klineWrPath,
        builder: (context, state) {
          return const MSXWrPage();
        }),
    GoRoute(
        path: MSXRouterManifest.klineObvPath,
        builder: (context, state) {
          return const MSXObvPage();
        }),
    GoRoute(
        path: MSXRouterManifest.klineStochRSIPath,
        builder: (context, state) {
          return const MSXStochRSIPage();
        }),
    GoRoute(
        path: MSXRouterManifest.editOptionalPath,
        builder: (context, state) {
          return MSXFavEditPage(
            initIndex: state.queryParams['index']?.toInt() ?? 0,
          );
        }),
    GoRoute(
        path: MSXRouterManifest.spotPreferenceSetting,
        builder: (context, state) {
          MSXBizType? bizType = MSXBizType.fromString(
              state.queryParams['bizType'] ?? MSXBizType.spot.value);
          return MSXSpotPreferenceSettingPage(
            bizType: bizType ?? MSXBizType.spot,
          );
        }),
    GoRoute(
        path: MSXRouterManifest.stockPreferenceSetting,
        builder: (context, state) {
          return const MSXStockPreferenceSettingPage();
        }),
    GoRoute(
        path: MSXRouterManifest.onChainPreferenceSetting,
        builder: (context, state) {
          return const MSXOnChainPreferenceSettingPage();
        }),
    GoRoute(
        path: MSXRouterManifest.futuresSettingsPath,
        builder: (context, state) {
          final value = state.queryParams['coinType'];
          final coinType =
              MSXKlineMarketType.fromString(value) ?? MSXKlineMarketType.uType;
          return MSXFuturesSettingsPage(coinType: coinType);
        }),
    GoRoute(
        path: MSXRouterManifest.futuresCalculatorPath,
        builder: (context, state) {
          final value = state.queryParams['coinType'];
          final coinType =
              MSXKlineMarketType.fromString(value) ?? MSXKlineMarketType.uType;
          return MSXFuturesCalculatorPage(coinType: coinType);
        }),
    GoRoute(
      path: MSXRouterManifest.notifications,
      builder: (context, state) {
        final tag = MSXNotificationTag.fromString(state.queryParams['type']);
        return MSXNotificationsMainPage(tag: tag);
      },
    ),
    GoRoute(
      path: MSXRouterManifest.transferMainPath,
      builder: (context, state) {
        if (Global.channelConfigModel?.appConfig?.showTransfer != true) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              XCMToast.message(context.l10n().transfer_not_available);
              context.popHybrid();
            }
          });
          return const SizedBox.shrink();
        }
        String currencyName = state.queryParams['currencyName'] ?? 'USDT';
        String symbolName = state.queryParams['symbolName'] ?? '';
        String fromAccount = state.queryParams['fromAccount'] ??
            MSXTransferAccountTag.Spot.value;
        String toAccount = state.queryParams['toAccount'] ??
            MSXTransferAccountTag.USDTFutures.value;
        return MSXTransferMainPage(
          currencyName: currencyName == "" ? "USDT" : currencyName,
          symbolName: symbolName,
          fromAccount: fromAccount == ""
              ? MSXTransferAccountTag.Spot.value
              : fromAccount,
          toAccount: toAccount == ""
              ? MSXTransferAccountTag.USDTFutures.value
              : toAccount,
        );
      },
    ),
    GoRoute(
      path: MSXRouterManifest.stockConvert,
      builder: (context, state) {
        return MSXStockConvertPage();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.transferCurrencyPath,
      builder: (context, state) {
        String fromAccount = state.queryParams['fromAccount'] ?? '';
        String toAccount = state.queryParams['toAccount'] ?? '';
        String symbolName = state.queryParams['symbolName'] ?? '';
        return MSXTransferCurrencySelectPage(
            fromAccount: fromAccount,
            toAccount: toAccount,
            symbolName: symbolName);
      },
    ),
    GoRoute(
      path: MSXRouterManifest.transferMarketPath,
      builder: (context, state) {
        String fromAccount = state.queryParams['fromAccount'] ?? '';
        String toAccount = state.queryParams['toAccount'] ?? '';
        return MSXTransferMarketSelectPage(
            fromAccount: fromAccount, toAccount: toAccount);
      },
    ),
    GoRoute(
      path: MSXRouterManifest.chainFundsHistoryPath,
      builder: (context, state) {
        return const MSXWalletFundsHistoryMain();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.spotFundsHistoryPath,
      builder: (context, state) {
        MSXSpotFundsHistoryTag tag =
            MSXSpotFundsHistoryTag.fromString(state.queryParams['type']) ??
                MSXSpotFundsHistoryTag.Deposit;
        return MSXSpotFundsHistoryMainPage(
            tag: tag,
            includeDepositWithdraw: spotFundsHistoryIncludeDepositWithdraw(
                state.queryParams[spotFundsHistoryDepositWithdrawQuery]),
            product: msxSpotProductFromTradeQuery(state.queryParams['product']));
      },
    ),
    GoRoute(
        path: MSXRouterManifest.spotAllOrders,
        builder: (context, state) {
          var bizType = state.queryParams['bizType'];
          return MSXAllOrderMainPage(
            product: state.queryParams['product'] == 'rwa'
                ? MSXSpotProduct.rwa : MSXSpotProduct.spot,
            bizType: bizType == MSXBizType.spot.value
                ? MSXBizType.spot
                : MSXBizType.lever,
          );
        }),
    GoRoute(
        path: MSXRouterManifest.stockAllOrders,
        builder: (context, state) {
          return const MSXAllOrderMainPage(
            bizType: MSXBizType.stock,
          );
        }),
    GoRoute(
        path: MSXRouterManifest.historyOrderDetail,
        builder: (context, state) {
          var bizType = state.queryParams['bizType'];
          var infoResult = state.queryParams['spotOrderInfo'] ?? '';
          Map<String, dynamic> jsonMap = {};
          try {
            jsonMap = json.decode(infoResult);
          } catch (e) {}
          return MSXHistoryOrderDetailWidget(
            bizType: bizType == MSXBizType.spot.value
                ? MSXBizType.spot
                : MSXBizType.lever,
            spotOrderInfo: MSXSpotOrderInfo.fromJson(jsonMap),
          );
        }),
    GoRoute(
        path: MSXRouterManifest.eventTransactionHistory,
        builder: (context, state) {
          return const MSXEventTransactionHistoryPage();
        }),
    GoRoute(
        path: MSXRouterManifest.preferenceSetting,
        builder: (context, state) {
          return const MSXPreferencesSettingMain();
        }),
    GoRoute(
        path: MSXRouterManifest.lanChange,
        builder: (context, state) {
          return const MSXLanChangePage();
        }),
    GoRoute(
        path: MSXRouterManifest.currencySet,
        builder: (context, state) {
          return const MSXCurrencySetPage();
        }),
    GoRoute(
        path: MSXRouterManifest.smallExchangeXT,
        builder: (context, state) {
          return const MSXSmallExchangeXT();
        }),
    GoRoute(
      path: MSXRouterManifest.marginMarketDetailMainPath,
      builder: (context, state) {
        String symbol = state.queryParams['symbolName'] ?? '';
        return MSXMarginMarketDetailMainPage(symbolName: symbol);
      },
    ),
    GoRoute(
      path: MSXRouterManifest.schedule,
      builder: (context, state) {
        return const MSXTimeTableMainPage();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.futuresQuestionnaire,
      builder: (context, state) {
        return const MSXFuturesQuestionnairePage();
      },
      redirect: (context, state) async {
        if (MSXUserInfoManager().isLogin() == false) {
          return MSXLoginRouters.loginPage;
        }
        final flag = await MSXFuturesQuestionnaireRepository().feedbackStatus();
        if (flag) {
          return MSXRouterManifest.futuresQuestionnaireFinish;
        }
        return null;
      },
    ),
    GoRoute(
      path: MSXRouterManifest.futuresQuestionnaireFinish,
      builder: (context, state) {
        return const MSXFuturesQuestionnaireSubmittedPage();
      },
    ),
    GoRoute(
      path: MSXRouterManifest.scanQrPage,
      builder: (context, state) {
        var isSemiTransparent =
            state.queryParams['isSemiTransparent'] != 'false';
        return MSXQrPage(
          isSemiTransparent: isSemiTransparent,
        );
      },
    ),
    GoRoute(
        path: MSXRouterManifest.webViewPage,
        builder: (context, state) {
          MSXInitRequest req = state.extra as MSXInitRequest;
          return MSXWebViewPage(initRequest: req);
        }),
    
    GoRoute(
      path: MSXRouterManifest.xcardApplicationPath,
      builder: (context, state) => const MSXXCardApplicationPage(),
    ),
    GoRoute(
        path: MSXRouterManifest.xcardApplyCardPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MSXXCardApplyCardPage(arguments: extra);
        }),
    
    GoRoute(
        path: MSXRouterManifest.xcardSimpleBindPath,
        builder: (context, state) {
          return const MSXSimpleBindCardPage();
        }),
    GoRoute(
        path: MSXRouterManifest.xcardBindCardPath,
        builder: (context, state) {
          return const MSXXCardBindCardPage();
        }),
    GoRoute(
        path: MSXRouterManifest.xcardTransactionDetailsPath,
        builder: (context, state) {
          final extra = state.extra is Map
              ? Map<String, dynamic>.from(state.extra as Map)
              : <String, dynamic>{};
          return MSXXCardTransactionDetailsPage(
            cardNo: (extra['card_no'] ?? extra['cardNo'])?.toString() ?? '',
            cardNumber: extra['cardNumber']?.toString() ?? '',
          );
        }),
    GoRoute(
        path: MSXRouterManifest.xcardPaySettingPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final queryCardNo = state.queryParams['card_no'] ?? '';
          final cardNo =
              (extra['card_no'] ?? extra['cardNo'])?.toString() ?? queryCardNo;
          return MSXXCardPaySettingPage(cardNo: cardNo);
        }),
    GoRoute(
        path: MSXRouterManifest.xcardOpenCardPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return MSXXCardOpenCardPage(
            initialCardNumber: extra['cardNumber']?.toString(),
            initialEmail: extra['email']?.toString(),
          );
        }),
    GoRoute(
        path: MSXRouterManifest.xcardOpenCardResultPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return MSXXCardOpenCardResultPage(
            initialCardNumber: extra['cardNumber']?.toString(),
            initialCardId: (extra['cardId'] ?? extra['id'])?.toString(),
            initialStatus: extra['status']?.toString() ?? 'reviewing',
            initialReason: extra['reason']?.toString() ?? '',
          );
        }),
    GoRoute(
        path: MSXRouterManifest.globalTransferPath,
        builder: (context, state) {
          return const MSXGlobalTransferPage();
        }),
    GoRoute(
        path: MSXRouterManifest.globalTransferResultPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final queryNo = state.queryParams['merchantOrderNo'] ?? '';
          final orderNo = extra['merchantOrderNo']?.toString() ?? queryNo;
          return MSXGlobalTransferResultPage(merchantOrderNo: orderNo);
        }),
    GoRoute(
        path: MSXRouterManifest.globalTransferPayerKycPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MSXGlobalTransferPayerKycPage(arguments: extra);
        }),
    GoRoute(
        path: MSXRouterManifest.globalTransferPayeeKycPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MSXGlobalTransferPayeeKycPage(arguments: extra);
        }),
    GoRoute(
        path: MSXRouterManifest.globalTransferCompliancePath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MSXGlobalTransferCompliancePage(arguments: extra);
        }),
    // WebGame 容器页：开放平台应用 H5（如 AI 量化），参数 appId/uri/title/theme 来自 query。
    GoRoute(
        path: MSXWebGameRouters.path,
        builder: (context, state) {
          return MSXWebGamePage(
            appId: state.queryParams['appId'] ?? '',
            uri: state.queryParams['uri'],
            title: state.queryParams['title'],
            theme: state.queryParams['theme'],
          );
        })
  ]),
);

extension MSXGoRouterExtension on GoRouter {
  String get currentPath => routerDelegate.currentConfiguration.last.subloc;

  List<String> get routeStack =>
      routerDelegate.currentConfiguration.matches.map((e) => e.subloc).toList();
}
