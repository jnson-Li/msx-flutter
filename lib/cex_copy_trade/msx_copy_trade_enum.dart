import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';

///跟单的类型：spot:现货跟单，futures:合约跟单
enum MSXCopyTradeType {
  spot('SPOT'),
  futures('FUTURES');

  final String value;

  const MSXCopyTradeType(this.value);

  static MSXCopyTradeType? fromString(dynamic value) =>
      MSXCopyTradeType.values.firstOrNullWhere((element) => element.value == value);
}

///获取交易员申请状态
///APPLY(0, "审核中"),
//     AUDIT(1, "带单中"),
//     LOGGING(2, "注销中"),
enum MSXLeaderApplyState {
  notOpen(-1),
  apply(0),
  audit(1),
  logging(2);

  final int value;

  const MSXLeaderApplyState(this.value);

  static MSXLeaderApplyState? fromInt(dynamic value) =>
      MSXLeaderApplyState.values.firstOrNullWhere((element) => element.value == value);

  ///返回该用户是否是带单员
  bool get isLeader {
    switch (this) {
      case MSXLeaderApplyState.audit:
        return true;
      case MSXLeaderApplyState.logging:
        return true;
      default:
        return false;
    }
  }
}

///排序方向
enum MSXSortDirection {
  asc('ASC'),
  desc('DESC');

  final String value;

  const MSXSortDirection(this.value);

  static MSXSortDirection? fromString(dynamic value) =>
      MSXSortDirection.values.firstOrNullWhere((element) => element.value == value);
}

///排序方式
enum MSXSortType {
  incomeRate('INCOME_RATE'), //收益率
  income('INCOME'), //收益
  winRate('WIN_RATE'), //胜率
  followerProfit('FOLLOWER_PROFIT'), //跟单者收益
  // followerTrade('FOLLOWER_TRADE'); //带单规模 废弃
  followerTrade('FOLLOWER_MARGIN'); //带单规模

  final String value;

  const MSXSortType(this.value);

  static MSXSortType? fromString(dynamic value) =>
      MSXSortType.values.firstOrNullWhere((element) => element.value == value);

  int eIndex({required MSXSortDirection sortDirection}) {
    switch (this) {
      case MSXSortType.incomeRate:
        return sortDirection == MSXSortDirection.desc ? 0 : 1;
      case MSXSortType.income:
        return sortDirection == MSXSortDirection.desc ? 2 : 3;
      case MSXSortType.winRate:
        return sortDirection == MSXSortDirection.desc ? 4 : 5;
      case MSXSortType.followerProfit:
        return sortDirection == MSXSortDirection.desc ? 6 : 7;
      case MSXSortType.followerTrade:
        return sortDirection == MSXSortDirection.desc ? 8 : 9;
    }
  }

  String name(BuildContext context, {required MSXSortDirection sortDirection}) {
    switch (this) {
      case MSXSortType.incomeRate:
        return sortDirection == MSXSortDirection.desc
            ? context.l10n().copytrade_yield_high_to_low
            : context.l10n().copytrade_yield_low_to_high;
      case MSXSortType.income:
        return sortDirection == MSXSortDirection.desc
            ? context.l10n().copytrade_income_high_to_low
            : context.l10n().copytrade_income_low_to_high;
      case MSXSortType.winRate:
        return sortDirection == MSXSortDirection.desc
            ? context.l10n().copytrade_win_rate_high_to_low
            : context.l10n().copytrade_win_rate_low_to_high;
      case MSXSortType.followerProfit:
        return sortDirection == MSXSortDirection.desc
            ? context.l10n().copytrade_total_income_high_to_low
            : context.l10n().copytrade_total_income_low_to_high;
      case MSXSortType.followerTrade:
        return sortDirection == MSXSortDirection.desc
            ? context.l10n().copytrade_scale_high_to_low
            : context.l10n().copytrade_scale_low_to_high;
    }
  }
}

///跟单方向
enum MSXFollowDirection {
  reverse('REVERSE'), //反向跟单
  forward('FORWARD'); //正向跟单

  final String value;

  const MSXFollowDirection(this.value);

  static MSXFollowDirection? fromString(dynamic value) =>
      MSXFollowDirection.values.firstOrNullWhere((element) => element.value == value);
}

///跟单方式
enum MSXFollowType {
  fund('FUND'), //固定金额
  rate('RATE'), //固定比例
  marginRate('MARGIN_RATE'); //相同比例

  final String value;

  const MSXFollowType(this.value);

  static MSXFollowType? fromString(dynamic value) =>
      MSXFollowType.values.firstOrNullWhere((element) => element.value == value);

  static MSXFollowType? fromInt(int? value) {
    switch (value) {
      case 1:
        return MSXFollowType.fund;
      case 2:
        return MSXFollowType.rate;
      case 3:
        return MSXFollowType.marginRate;
      default:
        return null;
    }
  }

  // 获取跟单模式展示的名称
  String l10nTitleStr(BuildContext context) {
    switch (this) {
      case MSXFollowType.fund:
        return context.l10n().ct_fixed_amount;
      case MSXFollowType.rate:
        return context.l10n().ct_fixed_ratio;
      case MSXFollowType.marginRate:
        return context.l10n().ct_same_ratio;
    }
  }

  // 获取跟单模式展示描述1
  String l10nContent1Str(BuildContext context) {
    switch (this) {
      case MSXFollowType.fund:
        return context.l10n().ct_fixed_amount_content1;
      case MSXFollowType.rate:
        return context.l10n().ct_fixed_ratio_content1;
      case MSXFollowType.marginRate:
        return context.l10n().ct_same_ratio_content1;
    }
  }

  // 获取跟单模式展示描述2
  String l10nContent2Str(BuildContext context) {
    switch (this) {
      case MSXFollowType.fund:
        return context.l10n().ct_fixed_amount_content2;
      case MSXFollowType.rate: //  固定比例
        return context.l10n().ct_same_ratio_content2;
      case MSXFollowType.marginRate: // 相同比例
        return context.l10n().ct_fixed_ratio_content2;
    }
  }
}

///跟单止损仓位处理
enum MSXStopLossOperate {
  marketSell('MARKET_SELL'), //立即市价全平
  leaderClose('LEADER_CLOSE'), //跟随交易员平仓
  manualProcess('MANUAL_PROCESS'); //手动处理

  final String value;

  const MSXStopLossOperate(this.value);

  static MSXStopLossOperate? fromString(dynamic value) =>
      MSXStopLossOperate.values.firstOrNullWhere((element) => element.value == value);

  static MSXStopLossOperate? fromInt(int? value) {
    //1立即市价全平,2跟随带单员平仓,3手动处理
    switch (value) {
      case 1:
        return MSXStopLossOperate.marketSell;
      case 2:
        return MSXStopLossOperate.leaderClose;
      case 3:
        return MSXStopLossOperate.manualProcess;
      default:
        return null;
    }
  }

  static getIndexType({required int index}) {
    switch (index) {
      case 0:
        return marketSell;
      case 1:
        return leaderClose;
      case 2:
        return manualProcess;
    }
  }

  String getCopyWriting(BuildContext context) {
    switch (this) {
      case marketSell:
        return context.l10n().limit_market_price_close;
      case leaderClose:
        return context.l10n().follow_trader_close;
      case MSXStopLossOperate.manualProcess:
        return context.l10n().manual_processing;
    }
  }
}

enum MSXRecentDays {
  /// 近7天
  lastSevenDay('7'),

  /// 近30天
  lastMonth('30'),

  /// 近90天
  lastThreeMonth('90'),

  /// 近180天
  last180Day('180'),

  /// 全部
  all('all');

  final String value;

  const MSXRecentDays(this.value);

  String name(BuildContext context) {
    switch (this) {
      case MSXRecentDays.lastSevenDay:
        return context.l10n().last_seven_day;
      case MSXRecentDays.lastMonth:
        return context.l10n().last_month;
      case MSXRecentDays.lastThreeMonth:
        return context.l10n().last_three_month;
      case MSXRecentDays.last180Day:
        return context.l10n().copytrade_last_180_day;
      case MSXRecentDays.all:
        return context.l10n().all;
    }
  }

  static MSXRecentDays? fromString(dynamic value) =>
      MSXRecentDays.values.firstOrNullWhere((element) => element.value == value);
}

/// 跟单订单状态
enum MSXCopyTradeOrderStatus {
  /// 当前
  current,

  /// 历史
  history,
}

/// 跟单订单类型
enum MSXCopyTradePositionType {
  /// 明细
  detail(1),

  /// 汇总
  collect(2);

  final int value;

  const MSXCopyTradePositionType(this.value);
}

/// 跟单身份
enum MSXCopyTradeStatus {
  /// 带单员
  leader,

  /// 跟单员
  follower,

  ///无身份
  none
}

/// 仓位类型
enum MSXPositionType {
  // 全部
  none('none'),
  // 全仓
  crossed('CROSSED'),
  // 逐仓
  isolated('ISOLATED');

  final String value;

  const MSXPositionType(this.value);

  static MSXPositionType? fromString(dynamic value) =>
      MSXPositionType.values.firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXPositionType.none:
        return context.l10n().wallet_filte_all;
      case MSXPositionType.crossed:
        return context.l10n().full_warehouse;
      case MSXPositionType.isolated:
        return context.l10n().futures_isolated;
    }
  }

  // 仓位模式：1全仓、2逐仓 不传查询全部
  int? get positionType {
    switch (this) {
      case MSXPositionType.none:
        // 不传查询全部
        return null;
      case MSXPositionType.crossed:
        // 全仓
        return 1;
      case MSXPositionType.isolated:
        // 逐仓
        return 2;
    }
  }
}

/// 跟单跟随类型
enum MSXCopyTradeFollowType {
  /// 当前跟随
  current(1),

  /// 历史跟随
  history(2);

  final int value;

  const MSXCopyTradeFollowType(this.value);
}

///跟单首页精英带单员列表类型
enum MSXCopyTradeSotType {
  recommend('RECOMMEND'), //智能推荐
  incomeRate('INCOME_RATE'), //追求收益
  steady('STEADY'), //稳健交易
  newFollowerNumber('NEW_FOLLOWER_NUMBER'), //跟单最多
  newFollowerNumberSpot('RECENTLY_FOLLOWER_NUMBER'); //跟单最多

  final String value;

  const MSXCopyTradeSotType(this.value);

  static MSXCopyTradeSotType? fromString(dynamic value) =>
      MSXCopyTradeSotType.values.firstOrNullWhere((element) => element.value == value);

  int fromIndex() {
    switch (this) {
      case recommend:
        return 0;
      case incomeRate:
        return 1;
      case steady:
        return 2;
      case newFollowerNumber:
      case newFollowerNumberSpot:
        return 3;
      default:
        return 0;
    }
  }

  //精英带单员tab页接口传递的days参数
  int fromDays() {
    switch (this) {
      case incomeRate:
        return 7;
      case steady:
        return 90;
      default:
        return 30;
    }
  }

  //精英带单员tab页的头部内容
  String getTabIndexHeadText(BuildContext context) {
    switch (this) {
      case recommend:
        return context.l10n().intelligent_recommendation_content_new;
      case incomeRate:
        return context.l10n().copytrade_recent_7_rate_high;
      case steady:
        return context.l10n().copytrade_rate_high_90;
      case newFollowerNumber:
      case newFollowerNumberSpot:
        return context.l10n().add_most_follower_30;
    }
  }
}

Pair<MSXSortType, MSXSortDirection> eType({required int index}) {
  MSXSortType sortType = MSXSortType.incomeRate;
  MSXSortDirection sortDirection = index % 2 == 0 ? MSXSortDirection.desc : MSXSortDirection.asc;
  switch (index) {
    case 0:
    case 1:
      sortType = MSXSortType.incomeRate;
      break;
    case 2:
    case 3:
      sortType = MSXSortType.income;
      break;
    case 4:
    case 5:
      sortType = MSXSortType.winRate;
      break;
    case 6:
    case 7:
      sortType = MSXSortType.followerProfit;
      break;
    case 8:
    case 9:
      sortType = MSXSortType.followerTrade;
      break;
  }
  return Pair(sortType, sortDirection);
}

// 跟单保证金模式
enum MSXCopyTradeMarginMode {
  crossed(1), //全仓
  isolated(2), // 逐仓
  followLeader(3); //跟随带单员

  final int value;

  const MSXCopyTradeMarginMode(this.value);

  static MSXCopyTradeMarginMode? fromInt(int? value) =>
      MSXCopyTradeMarginMode.values.firstOrNullWhere((element) => element.value == value);

  String l10Title(BuildContext context) {
    switch (this) {
      case MSXCopyTradeMarginMode.crossed:
        return context.l10n().full_warehouse;
      case MSXCopyTradeMarginMode.isolated:
        return context.l10n().futures_isolated;
      case MSXCopyTradeMarginMode.followLeader:
        return context.l10n().ct_margin_mode_follow_leader;
    }
  }
}
