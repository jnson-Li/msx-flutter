/// 自动生成的路由枚举
/// 基于 routes_config.yaml 配置文件生成
enum MSXGeneratedRoutePaths {
  KlineSpot,
  KlineFutures,
  Notifications,
  PersonalCenter,
  SecurityCenter,
  SuperPartner,
  InvitationPartner,
  WelfareCenter,
  MarketSpot,
  MarketFutures,
  TradeSpot,
  Futures,
  FuturesUsdM,
  FinanceOverview,
  FinanceLaunchpool,
  UserCenterAccountInfo,
  FuturesCopyTradeMain,
  MSXFuturesCopyTradeLeader,
  WalletsFundingRecords,
  FuturesHistoryRecord,
  Deposit,
  Withdraw,
  MSXTransfer,
  FuturesInfo,
}

/// 路由路径扩展
extension MSXGeneratedRoutePathsExtension on MSXGeneratedRoutePaths {
  /// 获取路径
  String get path {
    switch (this) {
      case MSXGeneratedRoutePaths.KlineSpot:
        return '/kline/spot';
      case MSXGeneratedRoutePaths.KlineFutures:
        return '/kline/futures';
      case MSXGeneratedRoutePaths.Notifications:
        return '/notifications';
      case MSXGeneratedRoutePaths.PersonalCenter:
        return '/personal-center';
      case MSXGeneratedRoutePaths.SecurityCenter:
        return '/security-center';
      case MSXGeneratedRoutePaths.SuperPartner:
        return '/super-partner';
      case MSXGeneratedRoutePaths.InvitationPartner:
        return '/invitation-partner';
      case MSXGeneratedRoutePaths.WelfareCenter:
        return '/welfare-center';
      case MSXGeneratedRoutePaths.MarketSpot:
        return '/market/spot';
      case MSXGeneratedRoutePaths.MarketFutures:
        return '/market/futures';
      case MSXGeneratedRoutePaths.TradeSpot:
        return '/trade/spot';
      case MSXGeneratedRoutePaths.Futures:
        return '/futures';
      case MSXGeneratedRoutePaths.FuturesUsdM:
        return '/futures/usd-m';
      case MSXGeneratedRoutePaths.FinanceOverview:
        return '/finance/overview';
      case MSXGeneratedRoutePaths.FinanceLaunchpool:
        return '/finance/launchpool';
      case MSXGeneratedRoutePaths.UserCenterAccountInfo:
        return '/user_center/account_info';
      case MSXGeneratedRoutePaths.FuturesCopyTradeMain:
        return '/futures/copy-trade-main';
      case MSXGeneratedRoutePaths.MSXFuturesCopyTradeLeader:
        return '/futures/copy-trade/leader';
      case MSXGeneratedRoutePaths.WalletsFundingRecords:
        return '/wallets/funding-records';
      case MSXGeneratedRoutePaths.FuturesHistoryRecord:
        return '/futures/history-record';
      case MSXGeneratedRoutePaths.Deposit:
        return '/deposit';
      case MSXGeneratedRoutePaths.Withdraw:
        return '/withdraw';
      case MSXGeneratedRoutePaths.MSXTransfer:
        return '/transfer';
      case MSXGeneratedRoutePaths.FuturesInfo:
        return '/futures/info';
    }
  }
}

/// 路由路径工具类
class MSXGeneratedRoutePathsUtils {
  /// 根据路径获取枚举值
  static MSXGeneratedRoutePaths? fromPath(String path) {
    try {
      return MSXGeneratedRoutePaths.values.firstWhere((e) => e.path == path);
    } catch (e) {
      return null;
    }
  }
}
