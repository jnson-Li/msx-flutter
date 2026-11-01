import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_biz/msx_user_center/msx_model/msx_user_vip_info_model.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

///现货交易页面的计算公式
class MSXSpotTradeMath {
  MSXSpotTradeMath(
      {this.tradeDeductionFeeModel,
      this.effectiveFeeRate,
      this.useEffectiveRate = false,
      this.userVipInfoModel,
      this.vipModel,
      this.symbol,
      this.spotMarketConfig}) {
    symbol?.let((self) {
      spotMarketConfig =
          MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: self);
    });
  }

  //$1JC$2
  MSXTradeDeductionFeeModel? tradeDeductionFeeModel;

  // 新概览已包含方向覆盖、VIP 和理论减免，预估只使用最终费率，禁止再次叠加。
  final String? effectiveFeeRate;
  final bool useEffectiveRate;

  MSXUserVipInfoModel? userVipInfoModel;

  MSXVipModel? vipModel;

  ///当前市场
  String? symbol;

  ///市场配置
  MSXSpotMarketConfig? spotMarketConfig;

  /// 计算预估手续费
  /*
  * 限价,止盈止损(maker手续费)：
  * 未开$1JC$2：
  *     （买）预估手续费=数量*VIP费率
  *      (卖) 预估手续费=价格*数量*VIP费率
  * 开$1JC$2：
  *      （买）预估手续费=数量*VIP费率*（1-折扣比例）
  *       (卖) 预估手续费=价格*数量*VIP费率*（1-折扣比例）
  * ---------------------------------------------------
  *
  * (开$1JC$2（1-折扣比例）)
  * 市价,跟踪委托（taker手续费）：
  * 1、成交额:
  *  (买) 预估手续费=成交额/最新价*VIP费率
  *  （卖）预估手续费=成交额*VIP费率
  *
  * 2.数量：
  *   (买) 预估手续费=数量*VIP费率
  *   (卖) 预估手续费=数量*最新价*VIP费率
  * */
  String? getEstimatedFee(
      {required MSXSpotDoOrderModel spotDoOrderModel,
      required bool isSellState,
      required String amount,
      required String price,
      required String lastPrice,
      String? volume //成交额
      }) {
    if (useEffectiveRate && Decimal.tryParse(effectiveFeeRate ?? '') == null) return null;
    switch (spotDoOrderModel) {
      case MSXSpotDoOrderModel.limit:
      case MSXSpotDoOrderModel.profitLoss:
        if (amount.isEmpty) {
          return null;
        }
        var result1 = Decimal.parse(amount) *
            (useEffectiveRate ? Decimal.parse(effectiveFeeRate!) :
                Decimal.parse((userVipInfoModel?.vipMakerFeeRate ?? 0).toString()) *
                Decimal.parse((vipModel?.makerFeeRate ?? 0).toString()));
        if (!useEffectiveRate && tradeDeductionFeeModel?.deductEnable == true) {
          result1 *= Decimal.parse(
              (1 - (tradeDeductionFeeModel?.discountRate?.toDouble() ?? 0))
                  .toString());
        }
        if (isSellState) {
          if (price.isEmpty) {
            return null;
          }
          result1 *= Decimal.parse(price);
        }
        return result1.toDouble().toDecimalString(
                scale: isSellState
                    ? spotMarketConfig?.quoteCurrencyPrecision ?? 18
                    : spotMarketConfig?.baseCurrencyPrecision ?? 18,
                mode: MSXRoundingMode.ceil) ??
            '0';
      case MSXSpotDoOrderModel.market:
      case MSXSpotDoOrderModel.tracking:
        if (volume.isNullOrEmpty == true && amount.isNullOrEmpty) {
          return null;
        }
        var result1 = Decimal.parse(volume ?? amount) *
            (useEffectiveRate ? Decimal.parse(effectiveFeeRate!) :
                Decimal.parse((userVipInfoModel?.vipMakerFeeRate ?? 0).toString()) *
                Decimal.parse((vipModel?.takerFeeRate ?? 0).toString()));
        if (lastPrice.isEmpty) {
          return null;
        } else {
          if (lastPrice.toDouble() == 0) {
            return null;
          }
        }
        if (volume != null) {
          if (!isSellState) {
            result1 = result1 | lastPrice.decimal;
          }
        } else {
          if (isSellState) {
            result1 =
                Decimal.parse(result1.toString()) * Decimal.parse(lastPrice);
          }
        }
        if (!useEffectiveRate && tradeDeductionFeeModel?.deductEnable == true) {
          result1 *= Decimal.parse(
              (1 - (tradeDeductionFeeModel?.discountRate?.toDouble() ?? 0))
                  .toString());
        }
        return result1.toDouble().toDecimalString(
                scale: isSellState
                    ? spotMarketConfig?.quoteCurrencyPrecision ?? 18
                    : spotMarketConfig?.baseCurrencyPrecision ?? 18,
                mode: MSXRoundingMode.ceil) ??
            '0';
    }
  }
}
