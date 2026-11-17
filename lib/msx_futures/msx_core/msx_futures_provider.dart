import 'package:msx/msx_home_futures/msx_commons/msx_futures_pnl_price_preference.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';

/// 合约主页面数据
typedef FuturesStateNotifierProvider = StateNotifierProvider<MSXFuturesSateNotifier, MSXFuturesState>;
// 当前选中Tab合约的provider
FuturesStateNotifierProvider futuresStateProvider({required MSXKlineMarketType type}) {
  switch (type) {
    case MSXKlineMarketType.cType:
      return _cFuturesStateProvider;
    case MSXKlineMarketType.simUType:
      return _simUFuturesStateProvider;
    case MSXKlineMarketType.simCType:
      return _simCFuturesStateProvider;
    case MSXKlineMarketType.rwaFutures:
      return _rwaFuturesStateProvider;
    default:
      return _uFuturesStateProvider;
  }
}

// 当前可见的市场类型
final visibleMarketTypeProvider = StateProvider((ref) => MSXKlineMarketType.uType);
// 合约广告数据
final futuresAdProvider = StateProvider<MSXHomeAppFloatAd?>((ref) => null);

final _uFuturesStateProvider =
    FuturesStateNotifierProvider((ref) => MSXFuturesSateNotifier(MSXKlineMarketType.uType));
final _cFuturesStateProvider =
    FuturesStateNotifierProvider((ref) => MSXFuturesSateNotifier(MSXKlineMarketType.cType));
final _simUFuturesStateProvider =
    FuturesStateNotifierProvider((ref) => MSXFuturesSateNotifier(MSXKlineMarketType.simUType));
final _simCFuturesStateProvider =
    FuturesStateNotifierProvider((ref) => MSXFuturesSateNotifier(MSXKlineMarketType.simCType));
final _rwaFuturesStateProvider =
    FuturesStateNotifierProvider((ref) => MSXFuturesSateNotifier(MSXKlineMarketType.rwaFutures));

// RWA 交易状态 WS 仅通知头部补拉 session，HTTP 仍统一校验交易时段和服务器时钟。
final rwaMarketStateRefreshProvider = StateProvider<int>((ref) => 0);

// 是否为新用户开通合约
final isNewUserOpenFuturesProvider = StateProvider<bool?>((ref) => null);
// U本位余额不足提示
final uFuturesBalanceNeedAlertProvider = StateProvider((ref) => true);
// 币本位余额不足提示
final cFuturesBalanceNeedAlertProvider = StateProvider((ref) => true);
// 余额不足提示监听（是否开通合约&是否获取到余额数据）
final futuresBalanceTipsValidProvider =
    StateProvider.family<int?, MSXKlineMarketType>((ref, coinType) {
  final isOpen = ref
      .watch(openFutureProvider.select((v) => v.isOpenFor(coinType)));
  final balanceM = ref.watch(futuresStateProvider(type: coinType).select((v) => v.balanceM));
  if (isOpen == true && balanceM.coin.isNotNullOrEmpty) {
    return DateTime.now().millisecondsSinceEpoch;
  }
  return null;
});

//卖一价,买一价
final sellFirstPriceProvider = StateProvider.family<String, MSXKlineMarketType>((ref, coinType) => "");
final buyFirstPriceProvider = StateProvider.family<String, MSXKlineMarketType>((ref, coinType) => "");

/// 交易页主动刷新深度的通知，按市场隔离，由可见订单簿响应。
final futuresDepthRefreshProvider = StateProvider.family<int, MSXKlineMarketType>(
    (ref, coinType) => 0);

// 下单预估强平价格
final longLiqPriceProvider = StateProvider((ref) => "--");
final shortLiqPriceProvider = StateProvider((ref) => "--");

/// 持仓盈亏价格类型：未保存选择时默认使用标记价。
final priceTypeProvider = StateProvider<MSXJCCoinSelectedPrice>(
    (ref) => readFuturesPnlPricePreference());

/// 合约下单是否使用 MSX 手续费抵扣，按合约类型隔离，供下单面板和确认弹窗共享。
final msxFeeDeductionProvider = StateProvider.family<bool, MSXKlineMarketType>(
    (ref, coinType) => false);

/// 合约手续费抵扣比例（百分数），由账户手续费抵扣接口下发。
/// 未登录或接口暂未返回时为 0，暂不展示抵扣入口。
final msxFeeDiscountPercentProvider =
    StateProvider.family<double, MSXKlineMarketType>((ref, coinType) => 0);

/// 刷新持仓区数据
final refreshPositionDataProvoider = StateProvider<bool?>((ref) => null);
// 获取持仓接口数据
final getHttpPositionsProvoider = StateProvider<bool?>((ref) => null);

/// 刷新体验金数量
final couponNumProvider = StateProvider<bool?>((ref) => null);

/// 止盈止损数据provider
StateProvider<MSXFuturesStopPLState> stopPLProvider({
  required MSXKlineMarketType coinType,
  required MSXFuturesStopPLSettingsTabType stopPLType,
}) {
  switch (stopPLType) {
    case MSXFuturesStopPLSettingsTabType.order:
      return coinType.isUBased ? _uStopPLProvider : _cStopPLProvider;
    case MSXFuturesStopPLSettingsTabType.fixed:
      return coinType.isUBased ? _uPositionStopPLProvider : _cPositionStopPLProvider;
    case MSXFuturesStopPLSettingsTabType.all:
      return coinType.isUBased ? _uAllPositionStopPLProvider : _cAllPositionStopPLProvider;
    case MSXFuturesStopPLSettingsTabType.copyTrade:
      return _copyTradeStopPLProvider;
    case MSXFuturesStopPLSettingsTabType.modifyOrder:
      return coinType.isUBased ? _uModifyOrderStopPLProvider : _cModifyOrderStopPLProvider;
  }
}

// 部分仓位止盈止损是否关闭提示
final stopPLIsCloseFixedTipsProvider = StateProvider((ref) => false);

// U本位高级设置止盈止损数据
final _uStopPLProvider = StateProvider<MSXFuturesStopPLState>((ref) => MSXFuturesStopPLState.init());
// 币本位高级设置止盈止损数据
final _cStopPLProvider = StateProvider<MSXFuturesStopPLState>((ref) => MSXFuturesStopPLState.init());
// U本位持仓止盈止损数据
final _uPositionStopPLProvider =
    StateProvider<MSXFuturesStopPLState>((ref) => MSXFuturesStopPLState.init());
final _uAllPositionStopPLProvider =
    StateProvider<MSXFuturesStopPLState>((ref) => MSXFuturesStopPLState.init());
// 币本位持仓止盈止损数据
final _cPositionStopPLProvider =
    StateProvider<MSXFuturesStopPLState>((ref) => MSXFuturesStopPLState.init());
final _cAllPositionStopPLProvider =
    StateProvider<MSXFuturesStopPLState>((ref) => MSXFuturesStopPLState.init());
// 跟单止盈止损数据
final _copyTradeStopPLProvider =
    StateProvider<MSXFuturesStopPLState>((ref) => MSXFuturesStopPLState.init());

// 修改订单止盈止损数据
final _uModifyOrderStopPLProvider =
    StateProvider<MSXFuturesStopPLState>((ref) => MSXFuturesStopPLState.init());
final _cModifyOrderStopPLProvider =
    StateProvider<MSXFuturesStopPLState>((ref) => MSXFuturesStopPLState.init());

/// 是否隐藏其他合约
StateProvider<bool> hideOtherSymbolProvider = StateProvider((ref) => false);

/// 所有委托列表数据
final allEntrustProvider =
    StateProvider.family<List<MSXFuturesOrderModel>, MSXKlineMarketType>((ref, coinType) {
  final limitList = ref.watch(
      futuresStateProvider(type: coinType).select((value) => value.allLimitMarketEntrustList));
  final stopPlList =
      ref.watch(futuresStateProvider(type: coinType).select((value) => value.allStopPLEntrustList));
  final planList =
      ref.watch(futuresStateProvider(type: coinType).select((value) => value.allPlanEntrustList));
  final trackList =
      ref.watch(futuresStateProvider(type: coinType).select((value) => value.allTrackOrdersList));
  final allList = [...limitList, ...stopPlList, ...planList, ...trackList];
  return allList;
});

/// 跟单员申请状态:-1未开通 0:申请中，1:带单中，2:注销中
StateProvider<int?> leaderApplyStateProvider = StateProvider((ref) => null);
bool isLeaderFromleaderApplyState() {
  final ref = kGlobalRef;
  final leaderState = ref.read(leaderApplyStateProvider);
  final isLeader = leaderState == 1 || leaderState == 2;
  return isLeader;
}

// 跟单列表类型
// final copyTradeListTypeProvider = StateProvider<MSXJCCurrentTrackType?>((ref) => MSXJCCurrentTrackType.summary);
final copyTradeListTypeProvider =
    StateProvider<MSXJCCurrentTrackType?>((ref) => MSXJCCurrentTrackType.details);
// 当前带单数据 1:明细, 2:汇总
final leaderListProvider = StateProvider<List<MSXFuturesLeaderOrderModel>>((ref) => []);
final leaderSummaryListProvider = StateProvider<List<MSXFuturesLeaderOrderModel>>((ref) => []);
// final leaderListProvider = FutureProvider.family<List<MSXFuturesLeaderOrderModel>, int>((ref, type) async {
//   if (MSXUserInfoManager().isLogin() == false || MSXKlineMarketType.uType.isOpenFuture != true) {
//     return Future.value([]);
//   }
//   return MSXFuturesRepository(type: MSXKlineMarketType.uType).currentLeaderList(type: type);
// });

// 当前跟单数据 1:明细, 2:汇总
final followerListProvider = StateProvider<List<MSXFuturesLeaderOrderModel>>((ref) => []);
final followerSummaryListProvider = StateProvider<List<MSXFuturesLeaderOrderModel>>((ref) => []);
// final followerListProvider = FutureProvider.family<List<MSXFuturesLeaderOrderModel>, int>((ref, type) async {
//   if (MSXUserInfoManager().isLogin() == false || MSXKlineMarketType.uType.isOpenFuture != true) {
//     return Future.value([]);
//   }
//   return MSXFuturesRepository(type: MSXKlineMarketType.uType).currentFollowerList(type: type);
// });
// 刷新跟单/带单数据 1:明细, 2:汇总
Future<void> refreshFuturesCopyTradeProvider() async {
  if (MSXUserInfoManager().isLogin() == false || MSXKlineMarketType.uType.isOpenFuture != true) {
    return;
  }
  final ref = kGlobalRef;
  final isLeader = isLeaderFromleaderApplyState();
  if (isLeader) {
    MSXFuturesRepository(type: MSXKlineMarketType.uType)
        .currentLeaderList(leaderAccountId: MSXUserInfoManager().getUserInfo()?.userId, type: 1)
        .then((value) {
      ref.read(leaderListProvider.notifier).update((state) => value);
    });
    MSXFuturesRepository(type: MSXKlineMarketType.uType)
        .currentLeaderList(leaderAccountId: MSXUserInfoManager().getUserInfo()?.userId, type: 2)
        .then((value) {
      ref.read(leaderSummaryListProvider.notifier).update((state) => value);
    });
  } else {
    // MSXFuturesRepository(type: MSXKlineMarketType.uType).currentFollowerList(type: 1).then((value) {
    //   ref.read(followerListProvider.notifier).update((state) => value);
    // });
    // MSXFuturesRepository(type: MSXKlineMarketType.uType).currentFollowerList(type: 2).then((value) {
    //   ref.read(followerSummaryListProvider.notifier).update((state) => value);
    // });
  }
}

/// 子页面数据
// 计算器-多空方向
StateProvider<MSXLongShortDirection> calcSideProvider =
    StateProvider((ref) => MSXLongShortDirection.LONG);
// 调整杠杆-逐仓、全仓
StateProvider<MSXLeverageType> leverTypeProvider = StateProvider((ref) => MSXLeverageType.ISOLATED);
// 调整杠杆-多空仓
StateProvider<MSXLongShortDirection> longshortProvider =
    StateProvider((ref) => MSXLongShortDirection.LONG);
