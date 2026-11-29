import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';

enum MSXJCStoreType {
  // 多仓
  longStore,
  // 空仓
  shortStore,
}

/// 侧边栏的类型
enum MSXJCDrawerType {
  // 无
  drawerNoneType,
  // 交易
  drawerTradeType,
  // 合约
  drawerFuturesType,
  // 链上
  drawerOnChainType,
}

/// MARK, INDEX, NEW
enum MSXJCCoinSelectedPrice {
  // 最新价格
  NEW(0, "LATEST_PRICE"),
  // 标记价格
  MARK(1, "MARK_PRICE"),
  // 指数价格
  INDEX(2, "INDEX_PRICE");

  const MSXJCCoinSelectedPrice(this.value, this.triggerPriceType);

  final int value;

  final String triggerPriceType;

  static MSXJCCoinSelectedPrice? fromInt(dynamic value) =>
      MSXJCCoinSelectedPrice.values
          .firstOrNullWhere((element) => element.value == value);

  static MSXJCCoinSelectedPrice? fromType(dynamic triggerPriceType) =>
      MSXJCCoinSelectedPrice.values.firstOrNullWhere(
          (element) => element.triggerPriceType == triggerPriceType);

  /// 最新价格、标记价格、指数价格
  String title(BuildContext context) {
    switch (this) {
      case MSXJCCoinSelectedPrice.NEW:
        return context.l10n().jc_last_price;
      case MSXJCCoinSelectedPrice.MARK:
        return context.l10n().futures_mark_price;
      case MSXJCCoinSelectedPrice.INDEX:
        return context.l10n().flutter_index_price;
    }
  }

  /// 最新、标记、指数
  String shortTitle(BuildContext context) {
    switch (this) {
      case MSXJCCoinSelectedPrice.NEW:
        return context.l10n().jc_latest;
      case MSXJCCoinSelectedPrice.MARK:
        return context.l10n().jc_mark;
      case MSXJCCoinSelectedPrice.INDEX:
        return context.l10n().jc_index;
    }
  }

  // // 触发价格类型: MARK_PRICE(标记价格)；LATEST_PRICE(最新价格)；INDEX_PRICE(指数价格)
  // String get triggerPriceType {
  //   switch (this) {
  //     case MSXJCCoinSelectedPrice.NEW:
  //       return "LATEST_PRICE";
  //     case MSXJCCoinSelectedPrice.MARK:
  //       return "MARK_PRICE";
  //     case MSXJCCoinSelectedPrice.INDEX:
  //       return "INDEX_PRICE";
  //   }
  // }
}

/// 调整保证金
enum MSXJCAdjustMargin {
  /// 增加保证金
  addMargin,

  /// 减少保证金
  reduceMargin
}

/// 调整保证金
enum MSXJCTriggerType {
  /// 触发价
  triggerPrice,

  /// 市价
  marketPrice
}

/// 合约列表头部提示框
enum MSXJCFuturesTopViewType {
  /// 无网络
  noNetwork,

  /// 系统提示
  sysTips,

  /// 没有
  none
}

enum MSXJCDepthChooseType {
  // 默认
  defaultText(0),
  // 只看卖单
  onlySeeSellOrder(1),
  // 只看买单
  onlySeeBuyorder(2);

  const MSXJCDepthChooseType(this.value);

  final int value;

  static MSXJCDepthChooseType? fromInt(dynamic value) => MSXJCDepthChooseType.values
      .firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXJCDepthChooseType.defaultText:
        return context.l10n().default_text;
      case MSXJCDepthChooseType.onlySeeSellOrder:
        return context.l10n().only_see_sell_order;
      case MSXJCDepthChooseType.onlySeeBuyorder:
        return context.l10n().only_see_buy_order;
    }
  }
}

/// 持仓反手二次确认
enum MSXJCShowReveresDialogType {
  // 都显示
  all(0),
  // 只显示第一个
  first(1),
  // 只显示第二个
  second(2),
  // 都不显示
  none(3);

  const MSXJCShowReveresDialogType(this.value);

  final int value;

  static MSXJCShowReveresDialogType? fromInt(dynamic value) =>
      MSXJCShowReveresDialogType.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 合约时限策略选择
enum MSXJCAllCoinStrategyType {
  gtc(0),
  ioc(1),
  foc(2);

  const MSXJCAllCoinStrategyType(this.value);

  final int value;

  static MSXJCAllCoinStrategyType? fromInt(dynamic value) =>
      MSXJCAllCoinStrategyType.values
          .firstOrNullWhere((element) => element.value == value);

  String get title {
    switch (this) {
      case MSXJCAllCoinStrategyType.gtc:
        return "GTC";
      case MSXJCAllCoinStrategyType.ioc:
        return "IOC";
      case MSXJCAllCoinStrategyType.foc:
        return "FOK";
    }
  }

  String intro(BuildContext context) {
    switch (this) {
      case MSXJCAllCoinStrategyType.gtc:
        return "GTC(${context.l10n().futures_until_cancelled})";
      case MSXJCAllCoinStrategyType.ioc:
        return "IOC(${context.l10n().futures_deal_cancel_now})";
      case MSXJCAllCoinStrategyType.foc:
        return "FOK(${context.l10n().futures_completed_cancelled})";
    }
  }

  String description(BuildContext context) {
    switch (this) {
      case MSXJCAllCoinStrategyType.gtc:
        return context.l10n().futures_until_cancelled_value;
      case MSXJCAllCoinStrategyType.ioc:
        return context.l10n().futures_deal_cancel_now_value;
      case MSXJCAllCoinStrategyType.foc:
        return context.l10n().futures_completed_cancelled_value;
    }
  }
}

/// 合约头部的更多弹窗
enum MSXJCFuturesMoreType {
  // 划转  偏好设置  计算器   合约信息   合约费率   新手引导   交易教程   取消自选   自选
  // 充值  划转  偏好设置  合约费率  新手引导  交易教程  取消自选  自选

  recharge, // 充值
  transfer, // 划转
  settings, // 偏好设置
  calculator, // 计算器
  futuresInfo, // 合约信息
  tradeFee, // 交易费率
  futuresFee, // 合约费率
  // beginnerGuide,   // 新手引导
  tradingTutorial, // 交易教程
  favorites, // 自选
  cancelFavorites, // 取消自选
  powerSubsidy; // 算力补贴

  String title(BuildContext context) {
    switch (this) {
      // 充值
      case MSXJCFuturesMoreType.recharge:
        return context.l10n().wallet_recharge;
      // 划转
      case MSXJCFuturesMoreType.transfer:
        return context.l10n().app_common_transfer;
      // 偏好设置
      case MSXJCFuturesMoreType.settings:
        return context.l10n().futures_preferences;
      // 计算器
      case MSXJCFuturesMoreType.calculator:
        return context.l10n().futures_calculator;
      // 合约信息
      case MSXJCFuturesMoreType.futuresInfo:
        return context.l10n().futures_contract_info;
      // 交易费率
      case MSXJCFuturesMoreType.tradeFee:
        return context.l10n().jc_trade_fee;
      // 合约费率
      case MSXJCFuturesMoreType.futuresFee:
        return context.l10n().futures_contract_fee;
      // 新手引导
      //   case MSXJCFuturesMoreType.beginnerGuide:
      //     return context.l10n().otc_beginner_guide;
      // 交易教程
      case MSXJCFuturesMoreType.tradingTutorial:
        return context.l10n().jc_trading_tutorial;
      // 自选
      case MSXJCFuturesMoreType.favorites:
        return context.l10n().futures_favorites;
      // 取消自选
      case MSXJCFuturesMoreType.cancelFavorites:
        return context.l10n().jc_cancel_favorites;

      // 算力补贴
      case MSXJCFuturesMoreType.powerSubsidy:
        return context.l10n().futures_power_subsidy;
    }
  }

  String get iconName {
    switch (this) {
      // 充值
      case MSXJCFuturesMoreType.recharge:
        return MsximageAsset.assetSvgMsxFuturesRecharge;
      // 划转
      case MSXJCFuturesMoreType.transfer:
        return MsximageAsset.assetSvgMsxFuturesTransfer;
      // 偏好设置
      case MSXJCFuturesMoreType.settings:
        return MsximageAsset.assetSvgMsxFuturesSettings;
      // 计算器
      case MSXJCFuturesMoreType.calculator:
        return MsximageAsset.assetSvgMsxFuturesCalculator;
      // 合约信息
      case MSXJCFuturesMoreType.futuresInfo:
        return MsximageAsset.assetSvgMsxFuturesInfo;
      // 交易费率
      case MSXJCFuturesMoreType.tradeFee:
        return MsximageAsset.assetSvgMsxFuturesFee;
      // 合约费率
      case MSXJCFuturesMoreType.futuresFee:
        return MsximageAsset.assetSvgMsxFuturesFee;
      // 交易教程
      case MSXJCFuturesMoreType.tradingTutorial:
        return MsximageAsset.assetSvgMsxFuturesTradingtutorial;
      // 自选
      case MSXJCFuturesMoreType.favorites:
        return MsximageAsset.assetSvgMsxFuturesFavorites;
      // 取消自选
      case MSXJCFuturesMoreType.cancelFavorites:
        return MsximageAsset.assetSvgMsxFuturesCancelfavorites;
      // 算力补贴
      case MSXJCFuturesMoreType.powerSubsidy:
        return MsximageAsset.assetSvgMsxFuturesPowersubsidy;
    }
  }

  /// isFutures: 是否是合约
  static List<MSXJCFuturesMoreType> getItemList(bool isFutures, bool isFavorites, MSXKlineMarketType coinType) {
    List<MSXJCFuturesMoreType> list = [];
    if (isFutures) {
      list = [
        if (Global.channelConfigModel?.appConfig?.showTransfer == true)
          MSXJCFuturesMoreType.transfer,
        MSXJCFuturesMoreType.settings,
        MSXJCFuturesMoreType.calculator,
        MSXJCFuturesMoreType.futuresInfo,
        MSXJCFuturesMoreType.futuresFee,
        MSXJCFuturesMoreType.powerSubsidy,
        // MSXJCFuturesMoreType.beginnerGuide,
        // MSXJCFuturesMoreType.tradingTutorial,
      ];
    } else {
      list = [
        MSXJCFuturesMoreType.recharge,
        if (Global.channelConfigModel?.appConfig?.showTransfer == true)
          MSXJCFuturesMoreType.transfer,
        MSXJCFuturesMoreType.settings,
        // 现货更多功能暂不展示交易费率入口。
        // if (coinType != MSXKlineMarketType.stock)
        //   MSXJCFuturesMoreType.tradeFee,
        // MSXJCFuturesMoreType.beginnerGuide,
        // MSXJCFuturesMoreType.tradingTutorial,
      ];
    }
    if (isFavorites) {
      list.add(MSXJCFuturesMoreType.cancelFavorites);
    } else {
      list.add(MSXJCFuturesMoreType.favorites);
    }
    return list;
  }

  bool get isNewType {
    return this == MSXJCFuturesMoreType.powerSubsidy;
  }
}

/// 下单布局
enum MSXJCOrderLayoutType {
  // 左侧下单
  left(0),
  // 右侧下单
  right(1);

  const MSXJCOrderLayoutType(this.value);

  final int value;

  static MSXJCOrderLayoutType? fromInt(dynamic value) => MSXJCOrderLayoutType.values
      .firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXJCOrderLayoutType.left:
        return context.l10n().jc_order_layout_left;
      case MSXJCOrderLayoutType.right:
        return context.l10n().jc_order_layout_right;
    }
  }
}

/// 交易页minikline位置
enum MSXJCMiniKlinePosition {
  // 顶部
  top(0),
  // 底部
  bottom(1),
  // 不展示
  none(2);

  const MSXJCMiniKlinePosition(this.value);

  final int value;

  static MSXJCMiniKlinePosition? fromInt(dynamic value) => MSXJCMiniKlinePosition.values
      .firstOrNullWhere((element) => element.value == value);

}

enum MSXJCDrawerIconType {
  none(0),
  hotIcon(1),
  newIcon(2),
  allIcon(3);

  const MSXJCDrawerIconType(this.value);

  final int value;

  static MSXJCDrawerIconType? fromInt(dynamic value) => MSXJCDrawerIconType.values
      .firstOrNullWhere((element) => element.value == value);
}

enum MSXFuturesEntrustTabType {
  all(-1), // 全部
  limit(0), // 限价|市价
  stopPL(1), // 止盈止损
  plan(2), // 计划委托
  tracking(3), // 跟踪委托
  // ---------- ----------
  liqEntrust(4), // 强平委托
  takeover(5), // 仓位接管
  deleverage(6); // 自动减仓

  final int number;

  const MSXFuturesEntrustTabType(this.number);

  static MSXFuturesEntrustTabType fromInt(dynamic number) =>
      MSXFuturesEntrustTabType.values
          .firstOrNullWhere((element) => element.number == number) ??
      MSXFuturesEntrustTabType.limit;

  String title(BuildContext context) {
    switch (this) {
      case MSXFuturesEntrustTabType.all:
        return "";
      case MSXFuturesEntrustTabType.limit:
        return context.l10n().futures_current_limit;
      case MSXFuturesEntrustTabType.stopPL:
        return context.l10n().futures_tp_sl;
      case MSXFuturesEntrustTabType.plan:
        return context.l10n().futures_trigger;
      case MSXFuturesEntrustTabType.tracking:
        return context.l10n().futures_tracking;
      case MSXFuturesEntrustTabType.liqEntrust:
        return context.l10n().futures_force_entrust;
      case MSXFuturesEntrustTabType.takeover:
        return context.l10n().position_takeover;
      case MSXFuturesEntrustTabType.deleverage:
        return context.l10n().futures_auto_deleveraging;
    }
  }
}

void showFuturesBatchCancellationResult(
    BuildContext context, Map<MSXFuturesEntrustTabType, bool> results) {
  final l10n = context.l10n();
  String categories(bool confirmed) => results.entries
      .where((entry) => entry.value == confirmed)
      .map((entry) => entry.key.title(context))
      .join(' / ');
  final unconfirmed = categories(false);
  if (unconfirmed.isEmpty) {
    XCMToast.success(l10n.spot_all_order_cancel);
    return;
  }
  final confirmed = categories(true);
  unawaited(showBasicDialog(
    context: context,
    title: l10n.jc_batch_cancellation,
    positiveText: l10n.confirm,
    customContent: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.futures_cancel_unconfirmed(unconfirmed)),
        if (confirmed.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(l10n.futures_cancel_confirmed(confirmed)),
        ],
      ],
    ),
  ));
}

// 历史列表委托方向类型
enum MSXFuturesEntrustSideType {
  all(0),
  openLong(1),
  openShort(2),
  closeLong(3),
  closeShort(4),
  ;

  final int number;
  const MSXFuturesEntrustSideType(this.number);
  static MSXFuturesEntrustSideType fromInt(dynamic number) =>
      MSXFuturesEntrustSideType.values
          .firstOrNullWhere((e) => e.number == number) ??
      MSXFuturesEntrustSideType.all;

  /// 根据类型获取title
  String title(BuildContext context) {
    switch (this) {
      case MSXFuturesEntrustSideType.all:
        return context.l10n().all;
      case MSXFuturesEntrustSideType.openLong:
        return context.l10n().futures_open_long;
      case MSXFuturesEntrustSideType.openShort:
        return context.l10n().futures_open_short;
      case MSXFuturesEntrustSideType.closeLong:
        return context.l10n().futures_close_long;
      case MSXFuturesEntrustSideType.closeShort:
        return context.l10n().futures_close_short;
    }
  }
}

// enum MSXJCFuturesAmplitudeType {
//   none("0"), // none
//   five("5"), // 5%
//   ten("10"); // 10%
//
//   final String value;
//   const MSXJCFuturesAmplitudeType(this.value);
//
//   static MSXJCFuturesAmplitudeType fromValue(dynamic value) =>
//       MSXJCFuturesAmplitudeType.values.firstOrNullWhere((element) => element.value == value) ?? MSXJCFuturesAmplitudeType.none;
// }

enum MSXJCCurrentTrackType {
  // 明细
  details(1),
  // 汇总
  summary(2);

  final int value;
  const MSXJCCurrentTrackType(this.value);

  static MSXJCCurrentTrackType fromInt(dynamic number) =>
      MSXJCCurrentTrackType.values
          .firstOrNullWhere((element) => element.value == number) ??
      MSXJCCurrentTrackType.details;

  String title(BuildContext context) {
    switch (this) {
      case MSXJCCurrentTrackType.summary:
        return context.l10n().futures_summary;
      case MSXJCCurrentTrackType.details:
        return context.l10n().futures_details;
    }
  }
}

enum MSXJCHistoryPageType {
  current(0), // 当前委托
  history(1), // 历史委托
  position(2), // 仓位历史
  capital(3); // 资金流水

  final int value;

  const MSXJCHistoryPageType(this.value);

  static MSXJCHistoryPageType fromInt(dynamic number) =>
      MSXJCHistoryPageType.values
          .firstOrNullWhere((element) => element.value == number) ??
      MSXJCHistoryPageType.current;

  String title(BuildContext context) {
    switch (this) {
      case MSXJCHistoryPageType.current:
        return context.l10n().current_ordering;
      case MSXJCHistoryPageType.history:
        return context.l10n().history_order;
      case MSXJCHistoryPageType.capital:
        return context.l10n().transaction;
      case MSXJCHistoryPageType.position:
        return context.l10n().position_history;
    }
  }
}

/// 侧边栏的类型
enum MSXJCFuturesDrawerType {
  // 自选
  favorites(0),
  // 永续
  perpetual(1);
  // // 交割
  // delivery(2);

  final int value;
  const MSXJCFuturesDrawerType(this.value);

  static MSXJCFuturesDrawerType fromInt(dynamic number) =>
      MSXJCFuturesDrawerType.values
          .firstOrNullWhere((element) => element.value == number) ??
      MSXJCFuturesDrawerType.favorites;

  String title(BuildContext context) {
    switch (this) {
      case MSXJCFuturesDrawerType.favorites:
        return context.l10n().futures_favorites;
      case MSXJCFuturesDrawerType.perpetual:
        return context.l10n().futures_perpetual;
      // case MSXJCFuturesDrawerType.delivery:
      //   return context.l10n().futures_delivery;
    }
  }
}
