//
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

String keyFuturesSymbolName(MSXKlineMarketType coinType){
  return "cacheKey_SymbolName_coinType${coinType.value}";
}

/// 反手交易 是否显示第一个弹窗
String kJCIsShowReveresDialogType = "kJCIsShowReveresDialogType";
/// 保存的 最新价格 和 标记价格
String kJCCoinSelectedPrice = "kJCCoinSelectedPrice";
/// 侧边栏上次打开的index
String kJCOpenDrawerIndex = "kJCOpenDrawerIndex";
/// 获取本地的
String kJCCurrentDepthChoose = "kJCCurrentDepthChoose";
/// 下单布局
String kJCOrderLayoutType = "kJCOrderLayoutType";
/// 止盈止损选择框U本位
String kJCFuturesTpSlBoxChooseUType = "kJCFuturesTpSlBoxChooseUType";
/// 止盈止损选择框币本位
String kJCFuturesTpSlBoxChooseCType = "kJCFuturesTpSlBoxChooseCType";
/// 模拟盘止盈止损选择框U本位
String kJCFuturesTpSlBoxChooseSimUType = "kJCFuturesTpSlBoxChooseSimUType";
/// 模拟盘止盈止损选择框币本位
String kJCFuturesTpSlBoxChooseSimCType = "kJCFuturesTpSlBoxChooseSimCType";
/// 止盈止损模式提示框
String kJCFuturesTpSlModeWidget = "kJCFuturesTpSlModeWidget";
/// 体验金弹窗-不再提示
String kJCFuturesCouponsNoPrompt = "kJCFuturesCouponsNoPrompt";
/// 修改订单的二次弹窗确认
String kJCFuturesModifyOrderDialog = "kJCFuturesModifyOrderDialog";

/// 偏好设置
// 限价单
String kFuturesSettingsLimitOrderIsOn = "kFuturesSettingsLimitOrderIsOn";
// 市价单
String kFuturesSettingsMarketOrderIsOn = "kFuturesSettingsMarketOrderIsOn";
// 计划委托
String kFuturesSettingsPlanOrderIsOn = "kFuturesSettingsPlanOrderIsOn";
// 跟踪委托
String kFuturesSettingsTrackOrderIsOn = "kFuturesSettingsTrackOrderIsOn";
// 点击k线
String kFuturesSettingsKlineIsOn = "kFuturesSettingsKlineIsOn";
// 点击深度带入数量
String kClickDepthBringNumberIsOn = "kClickDepthBringNumberIsOn";
// 连续下单
String kContinuouslyPlacingOrdersIsOn = "kContinuouslyPlacingOrdersIsOn";
// 利润提示
String profitAlertsIsOn = "profitAlertsIsOn";
// 交易页展示K线图表
// 交易页展示K线图表位置
String kTradePageShowKchartPosition = "kTradePageShowKchartPosition";
// U本位搜索的历史记录
String kFuturesDrawerSearchHistoryDataUBased = "kFuturesDrawerSearchHistoryDataUBased";
// 币本位搜索的历史记录
String kFuturesDrawerSearchHistoryDataCBased = "kFuturesDrawerSearchHistoryDataCBased";
// 持仓 当前委托 当前跟单 的排序
String kFuturesPositionOrdersLeaderSort = "kFuturesPositionOrdersLeaderSort";
// U本位合约分区的缓存
String kFuturesPlateListCacheUBased = "kFuturesPlateListCacheUBased";
// 币本位合约分区的缓存
String kFuturesPlateListCacheCBased = "kFuturesPlateListCacheCBased";
// 杠杆模式
String kFuturesLeverModeType = "kFuturesLeverModeType";
// 合约限价委托追单弹窗不再提示
String kTrackingOrdersTipsIsOn = "kTrackingOrdersTipsIsOn";
// 是否显示算力补贴
String kFuturesShowPowerSubsidy = "kFuturesShowPowerSubsidy";

//MARK: - 常量 -
// 下拉框的item的高度
double kDropdownListHeight = 30.0;

//MARK: EasyDebounce
String kThrottleCheckIsOpenFutures = "_keyThrottleCheckIsOpenFutures";
String kFuturesBuySellWidgetRefreshData = "kFuturesBuySellWidgetRefreshData";

String kDebounceFetchAllStopPLEntrustList = "kDebounceFetchAllStopPLEntrustList";
String kDebounceFetchAllPositionList = "kDebounceFetchAllPositionList";
String kDebounceFetchAllLimitMarketEntrustList = "kDebounceFetchAllLimitMarketEntrustList";
String kDebounceFetchAllPlanEntrustList = "kDebounceFetchAllPlanEntrustList";
String kDebounceFetchAllTrackOrdersList = "kDebounceFetchAllTrackOrdersList";
String kDebounceRefreshFuturesCopyTradeData = "kDebounceRefreshFuturesCopyTradeData";
String kDebounceCountInputRefreshData = "kDebounceCountInputRefreshData";
String kFuturesSotpPLPositionAdd = "kFuturesSotpPLPositionAdd";
String kFuturesSotpPLPositionDelete = "kFuturesSotpPLPositionDelete";
///领取模拟金的key
String kFuturesGuideKey = 'futures_get_simulator_guide';
// 余额不足弹窗
String kThrottleFuturesBalanceInsufficient = "kThrottleFuturesBalanceInsufficient";
// 注册引导页面弹出时间戳
String kRegisterGuideTimestamp = "kRegisterGuideTimestamp";
// 是否从注册引导页面跳转
String kIsFromRegisterGuideKey = "kIsFromRegisterGuideKey";

// 下单按钮
String kThrottleFuturesOrderButtonClick = "kThrottleFuturesOrderButtonClick";
