
import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

extension MSXFuturesOrderModelExt on MSXFuturesOrderModel {

  bool get isHiddenShare {
    // 是否为平仓
    bool isCloseSide = false;
    if (orderSide == "BUY" && positionSide == "LONG") {
      // 开多
      isCloseSide = false;
    } else if (orderSide == "SELL" && positionSide == "SHORT") {
      // 开空
      isCloseSide = false;
    } else if (orderSide == "SELL" && positionSide == "LONG") {
      // 平多
      isCloseSide = true;
    } else if (orderSide == "BUY" && positionSide == "SHORT") {
      // 平空
      isCloseSide = true;
    }
    bool isHidden = true;
    if (isCloseSide && (state == "PARTIALLY_FILLED" || state == "FILLED")) {
      isHidden = false;
    }
    return isHidden;
  }

  MSXJCCoinSelectedPrice get coinSelectedPrice {
    return MSXJCCoinSelectedPrice.fromType(triggerPriceType) ?? MSXJCCoinSelectedPrice.NEW;
  }

  Decimal typePrice(WidgetRef ref, MSXKlineMarketType coinType) {
    // 最新价触发参考与盘口共用数据和订阅，标记/指数触发仍使用各自价格。
    final newestPrice = ref.watch(futuresStateProvider(type: coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(symbol)));
    final markPriceMap = ref.watch(futuresStateProvider(type: coinType).select((v) => v.allMarkPriceMap));
    final markPrice = markPriceMap[symbol]?.p ?? "0";
    final indexPriceMap = ref.watch(futuresStateProvider(type: coinType).select((v) => v.allIndexPriceMap));
    final indexPrice = indexPriceMap[symbol]?.p ?? "0";
    // 价格
    Decimal typePrice = 0.decimal;
    switch (triggerPriceType) {
      case "MARK_PRICE":
        typePrice = markPrice.decimal;
        break;
      case "INDEX_PRICE":
        typePrice = indexPrice.decimal;
        break;
      case "LATEST_PRICE":
        typePrice = newestPrice.decimal;
        break;
      default:
        typePrice = newestPrice.decimal;
        break;
    }
    return typePrice;
  }

  String sourceTypeValue(BuildContext context) {
    if (sourceType == "DEFAULT") {
      if (orderType.contains("MARKET") ||
          entrustType.contains("MARKET")) {
        // 市价普通
        return context.l10n().futures_market_ordinary;
      } else {
        // 限价普通
        return context.l10n().futures_limit_ordinary;
      }
    } else if (sourceType == "GRID") {
      // 网格委托
      return context.l10n().futures_grid_delegation;
    } else if (sourceType == "COPY_TRADE_FOLLOWER" ||
        sourceType == "COPY_TRADE_LEADER" ||
        sourceType == "COPY_TRADE_LEADER_REVERSE") {
      // 跟单
      return context.l10n().futures_copy_follow;
    } else if (sourceType == "ENTRUST" ||
        sourceType == "PROFIT") {
      // 限价普通
      return context.l10n().futures_limit_ordinary;
    } else if (sourceType == "ADL") {
      // 自动减仓
      return context.l10n().futures_auto_deleveraging;
    }
    return context.l10n().futures_limit_ordinary;
  }

  // 仓位价值
  String positionValue({required bool isUBased, required String par}) {
    Decimal res = Decimal.zero;
    if (isUBased) {
      res = positionSize.decimal * par.decimal * avgPrice.decimal;
    } else {
      res = positionSize.decimal * par.decimal | avgPrice.decimal;
    }
    return res.toString();
  }

  // 激活价格
  // https://applink.larksuite.com/client/todo/detail?guid=0e79ed03-5f2a-47c6-a2df-1df42762091a&suite_entity_num=t115632
  // 获取激活价格显示
  //
  // 激活价格类型为最新价格时，
  // 如果设置的价格高于当前最新价格，则显示最新≥30000
  // 如果设置的价格低于当前最新价格，则显示最新≤30000
  //
  // 激活价格类型为标记价格时
  // 如果设置的价格高于当前标记价格，则显示标记≥30000
  // 如果设置的价格低于当前标记价格，则显示标记≤30000
  //
  // 激活价格类型为指数价格时，
  // 如果设置的价格高于当前指数价格，则显示指数≥30000
  // 如果设置的价格低于当前指数价格，则显示指数≤30000
  //
  // 未设置激活价格显示--
  String activatePrice(BuildContext context) {
    if (configActivation == false ||
        symbol.isNullOrEmpty ||
        currentPrice.isNullOrEmpty) {
      return "--";
    }
    // 激活价格
    final activationPriceString = activationPrice.decimal.formatString(digits: 1);
    // 触发价格类型：INDEX_PRICE(指数价格)，MARK_PRICE(标记价格)，LATEST_PRICE(最新价格)
    MSXJCCoinSelectedPrice priceType = MSXJCCoinSelectedPrice.fromType(triggerPriceType) ?? MSXJCCoinSelectedPrice.NEW;
    final sign = activationPrice.decimal > currentPrice.decimal ? "≥" : "≤";
    return "${priceType.shortTitle(context)}$sign$activationPriceString";
  }

  String triggerPriceSideTitle(BuildContext context) {
    if (triggerPriceSide == "PROFIT") {
      return context.l10n().futures_take_profit;
    }
    return context.l10n().futures_stop_loss;
  }

}