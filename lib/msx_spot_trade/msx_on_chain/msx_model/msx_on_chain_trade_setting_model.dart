import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_json_extension.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';

/// 链上交易设置model
class MSXOnChainTradeSettingModel {
  /// 滑点百分比
  String? slippage;
  String? marketOrderSlippage4Buy;
  String? marketOrderSlippage4Sell;
  String? limitOrderSlippage4Buy;
  String? limitOrderSlippage4Sell;

  /// 优先级别
  int? priorityLevel;

  /// 链上交易gasFee列表
  List<MSXOnChainGasFeesModel>? gasFeesList;

  MSXOnChainTradeSettingModel({this.slippage, this.priorityLevel, this.gasFeesList});

  MSXOnChainTradeSettingModel.fromJson(Map<String, dynamic> json) {
    slippage = json['slippage'];
    marketOrderSlippage4Buy = json['MarketOrderSlippage4Buy'];
    marketOrderSlippage4Sell = json['MarketOrderSlippage4Sell'];
    limitOrderSlippage4Buy = json['LimitOrderSlippage4Buy'];
    limitOrderSlippage4Sell = json['LimitOrderSlippage4Sell'];
    priorityLevel = json['priorityLevel'];
    if (json['gasFees'] != null) {
      gasFeesList = <MSXOnChainGasFeesModel>[];
      json['gasFees'].forEach((v) {
        gasFeesList!.add(new MSXOnChainGasFeesModel.fromJson(v));
      },
      );
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['slippage'] = this.slippage;
    data['priorityLevel'] = this.priorityLevel;
    if (this.gasFeesList != null) {
      data['gasFees'] = this.gasFeesList!.map((v) => v.toJson()).toList();
    }
    return data;
  }

  /// 滑点百分比，eg: 0.12 => 12%
  /// 暂不区分订单类型、订单方向，后续区分可拓展此函数
  String get slippageChangeRate {
    double priceChangeRate = (double.tryParse(slippageValue) ?? 0.0) *  100.0;
    String changeRate = priceChangeRate.toPercentsString(
      scale: 0, mode: MSXRoundingMode.truncate,
    ) ?? '';
    return "$changeRate%";
  }

  /// 滑点百分值，eg: 0.12 => 12
  /// 暂不区分订单类型、订单方向，后续区分可拓展此函数
  String get slippageChange {
    double priceChangeRate = (double.tryParse(slippageValue) ?? 0.0) *  100.0;
    String changeRate = priceChangeRate.toPercentsString(
      scale: 0, mode: MSXRoundingMode.truncate,
    ) ?? '';
    return changeRate;
  }

  /// 滑点值，eg: 0.12
  /// 暂不区分订单类型、订单方向，后续区分可拓展此函数
  String get slippageValue {
    return marketOrderSlippage4Buy ?? marketOrderSlippage4Sell ?? slippage ?? '';
  }

  /// 获取默认的滑点
  /// Solana: 30%,
  /// JuChain、BNB Chain: 2%
  static String defaultSlippageValue({required String chain}) {
    if (chain == solChain) {
      return "0.3";
    }
    return "0.02";
  }
}

/// gasFee
class MSXOnChainGasFeesModel {
  /// 优先级别
  int? level;

  /// 优先费
  double? gasFee;

  /// 优先费金额
  String? gasFeeAmount;

  /// 优先费，以USD计算
  double? value;

  MSXOnChainGasFeesModel({this.level, this.gasFee, this.gasFeeAmount, this.value});

  MSXOnChainGasFeesModel.fromJson(Map<String, dynamic> json) {
    level = json['level'];
    gasFee = json.getDouble('gasFee');
    gasFeeAmount = json.getString('gasFeeAmount');
    value = json.getDouble('value');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['level'] = this.level;
    data['gasFee'] = this.gasFee;
    data['gasFeeAmount'] = this.gasFeeAmount;
    data['value'] = this.value;
    return data;
  }
}
