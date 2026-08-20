import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

///排序方式
enum MSXCopyTradingSortType {
  composite('RECOMMEND'), // 综合排序,智能推荐
  income('INCOME'), //收益额
  incomeRate('INCOME_RATE'), //收益率
  maxDrawdown('MAX_RETRACTION'), // 最大回撤
  winRate('WIN_RATE'), //胜率
  followerMargin('MANAGE_ASSETS'), //资管规模
  followerCount('FOLLOWER_COUNT'), //跟单人数
  followerProfit('FOLLOWER_PROFIT'); //跟单收益-降序

  final String value;

  const MSXCopyTradingSortType(this.value);

  static MSXCopyTradingSortType? fromString(dynamic value) =>
      MSXCopyTradingSortType.values
          .firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXCopyTradingSortType.composite:
        return context.l10n().ct_recommend;

      case MSXCopyTradingSortType.income: // 收益额
        return context.l10n().futures_income;

      case MSXCopyTradingSortType.incomeRate: //收益率
        return context.l10n().futures_copy_roi;

      case MSXCopyTradingSortType.maxDrawdown: // 最大回撤
        return context.l10n().copytrade_max_fallback;

      case MSXCopyTradingSortType.winRate: //胜率
        return context.l10n().copytrade_chance_of_winning;

      case MSXCopyTradingSortType.followerMargin: //资管规模
        return context.l10n().ct_manage_assets;

      case MSXCopyTradingSortType.followerCount: //跟单人数
        return context.l10n().ct_follow_count;

      case MSXCopyTradingSortType.followerProfit: //跟单收益
        return context.l10n().ct_follow_profit;
    }
  }
}
