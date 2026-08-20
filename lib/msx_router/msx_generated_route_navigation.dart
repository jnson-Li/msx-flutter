import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_router/msx_generated_route_paths.dart';
import 'package:msx/msx_router/msx_generated_typed_params.dart';

/// 自动生成的路由跳转方案
/// 基于 routes_config.yaml 配置文件生成
class MSXGeneratedRouteNavigation {

  /// 跳转到现货K线页面
  static void navigateToKlineSpot(BuildContext context, MSXKlineSpotParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/kline/spot$queryString';
    context.push(path);
  }

  /// 跳转到合约K线页面
  static void navigateToKlineFutures(BuildContext context, MSXKlineFuturesParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/kline/futures$queryString';
    context.push(path);
  }

  /// 跳转到通知中心页面
  static void navigateToNotifications(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.Notifications.path);
  }

  /// 跳转到个人中心页面
  static void navigateToPersonalCenter(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.PersonalCenter.path);
  }

  /// 跳转到安全中心页面
  static void navigateToSecurityCenter(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.SecurityCenter.path);
  }

  /// 跳转到邀请返佣页面
  static void navigateToReferral(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.Referral.path);
  }

  /// 跳转到合伙人页面
  static void navigateToInvitationPartner(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.InvitationPartner.path);
  }

  /// 跳转到福利中心页面
  static void navigateToWelfareCenter(BuildContext context, MSXWelfareCenterParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/welfare-center$queryString';
    context.push(path);
  }

  /// 跳转到行情-现货
  static void navigateToMarketSpot(BuildContext context, MSXMarketSpotParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/market/spot$queryString';
    context.replace(path);
  }

  /// 跳转到行情-合约
  static void navigateToMarketFutures(BuildContext context) {
    context.replace(MSXGeneratedRoutePaths.MarketFutures.path);
  }

  /// 跳转到现货交易页面
  static void navigateToTradeSpot(BuildContext context, MSXTradeSpotParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/trade/spot$queryString';
    context.replace(path);
  }

  /// 跳转到合约交易页面
  static void navigateToFutures(BuildContext context) {
    context.replace(MSXGeneratedRoutePaths.Futures.path);
  }

  /// 跳转到永续合约交易页面
  static void navigateToFuturesUsdM(BuildContext context, MSXFuturesUsdMParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/futures/usd-m$queryString';
    context.replace(path);
  }

  /// 跳转到理财总览页面
  static void navigateToFinanceOverview(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.FinanceOverview.path);
  }

  /// 跳转到Launchpool
  static void navigateToFinanceLaunchpool(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.FinanceLaunchpool.path);
  }

  /// 跳转到账户信息页面
  static void navigateToUserCenterAccountInfo(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.UserCenterAccountInfo.path);
  }

  /// 跳转到跟单主页
  static void navigateToFuturesCopyTradeMain(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.FuturesCopyTradeMain.path);
  }

  /// 跳转到我的带单主页
  static void navigateToFuturesCopyTradeLeader(BuildContext context, MSXFuturesCopyTradeLeaderParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/futures/copy-trade/leader$queryString';
    context.push(path);
  }

  /// 跳转到资金历史记录页面
  static void navigateToWalletsFundingRecords(BuildContext context, MSXWalletsFundingRecordsParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/wallets/funding-records$queryString';
    context.push(path);
  }

  /// 跳转到合约订单记录页面
  static void navigateToFuturesHistoryRecord(BuildContext context, MSXFuturesHistoryRecordParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/futures/history-record$queryString';
    context.push(path);
  }

  /// 跳转到充值页面
  static void navigateToDeposit(BuildContext context, MSXDepositParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/deposit$queryString';
    context.push(path);
  }

  /// 跳转到提币页面
  static void navigateToWithdraw(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.Withdraw.path);
  }

  /// 跳转到划转页面
  static void navigateToTransfer(BuildContext context, MSXTransferParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/transfer$queryString';
    context.push(path);
  }

  /// 跳转到合约信息页面
  static void navigateToFuturesInfo(BuildContext context, MSXFuturesInfoParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/futures/info$queryString';
    context.push(path);
  }

  /// 跳转到P2P买卖页面
  static void navigateToQuickBuyP2pTrading(BuildContext context, MSXQuickBuyP2pTradingParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/quick-buy/p2p-trading$queryString';
    context.push(path);
  }

  /// 跳转到P2P订单页面
  static void navigateToQuickBuyOrder(BuildContext context) {
    context.push(MSXGeneratedRoutePaths.QuickBuyOrder.path);
  }

  /// 跳转到P2P订单详情页面
  static void navigateToP2pTradingDetail(BuildContext context, MSXP2pTradingDetailParams params) {
    final queryString = _buildQueryString(params.toMap());
    final path = '/p2p-trading/detail$queryString';
    context.push(path);
  }

  /// 构建查询字符串
  static String _buildQueryString(Map<String, dynamic> params) {
    if (params.isEmpty) return '';
    final queryParams = <String>[];
    for (final entry in params.entries) {
      if (entry.value != null) {
        queryParams.add('${entry.key}=${entry.value}');
      }
    }
    return queryParams.isEmpty ? '' : '?${queryParams.join('&')}';
  }
}
