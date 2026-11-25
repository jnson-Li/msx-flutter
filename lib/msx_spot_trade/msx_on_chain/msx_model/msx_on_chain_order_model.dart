import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_json_extension.dart';


class MSXOnChainOrderResponse {

  int? total;
  List<MSXOnChainOrderModel>? items;

  MSXOnChainOrderResponse.fromJson(Map<String, dynamic> json) {

    total = json.getInt('total');
    var list = json['items'];

    if (list is List) {
      items = list.map(
        (e) => MSXOnChainOrderModel.fromJson(e),
      ).toList();

    }
  }

}

class MSXOnChainOrderModel {
  /// 订单 ID
  String? id;

  /// 用户 ID
  String? userId;

  /// 用户钱包哈希
  String? userHash;

  /// 用户浏览器链接
  String? userBrowserUrl;

  /// 区块链名称
  String? chain;
  String? chainIconUrl;

  /// 交易方向 1:买入 2：卖出
  int? direction;

  /// 基础代币
  String? baseSymbol;
  String? baseSymbolIcon;

  /// 基础代币合约地址
  String? baseAddress;

  /// 报价代币 一般都是 SOL
  String? quotaSymbol;

  /// 报价代币合约地址
  String? quotaAddress;

  /// 订单金额
  String? orderAmount;

  /// 数量，购买多少个基础代币
  String? tokenQuantity;

  /// 价值，以基础代币计算
  String? value;

  /// 价值，以USD计算
  String? valueInUsd;

  /// 订单类型 1: 市价 2:限价
  int? orderType;

  /// 交易状态 1: 待成交 2:交易中 3: 己成交 4:交易失败 5:己取消
  int? orderStatus;

  /// 订单时间
  String? orderTime;
  int? orderTimestamp;

  /// 交易费用
  String? tradingFee;

  /// 成交价格，单位 USD
  String? price;

  /// 交易哈希
  String? txHash;

  /// 交易浏览器链接
  String? txBrowserUrl;

  /// 状态标识
  String getStatusStr(BuildContext context) {
    switch (orderStatus) {
      case 1:
        return context.l10n().on_chain_trade_status_wait;//'待成交'
      case 2:
        return context.l10n().on_chain_trade_status_inprogress;//'交易中'
      case 3:
        return context.l10n().on_chain_trade_status_success;//'交易成功'
      case 4:
        return context.l10n().on_chain_trade_status_failed;//'交易失败'
      default:
        return context.l10n().on_chain_trade_status_cancel;//'己取消'
    }
  }

  MSXOnChainOrderModel(
      {this.id,
      this.userId,
      this.userHash,
      this.userBrowserUrl,
      this.chain,
      this.chainIconUrl,
      this.direction,
      this.baseSymbol,
      this.baseSymbolIcon,
      this.baseAddress,
      this.quotaSymbol,
      this.quotaAddress,
      this.orderAmount,
      this.tokenQuantity,
      this.value,
      this.valueInUsd,
      this.orderType,
      this.orderStatus,
      this.orderTime,
      this.orderTimestamp,
      this.tradingFee,
      this.price,
      this.txHash,
      this.txBrowserUrl});

  MSXOnChainOrderModel.fromJson(Map<String, dynamic> json) {
    id = json.getString('id');
    userId = json.getString('userId');
    userHash = json['userHash'];
    userBrowserUrl = json['userBrowserUrl'];
    chain = json['chain'];
    chainIconUrl = json['chainIconUrl'];
    direction = json['direction'];
    baseSymbol = json['baseSymbol'];
    baseSymbolIcon = json['baseSymbolIcon'];
    baseAddress = json['baseAddress'];
    quotaSymbol = json['quotaSymbol'];
    quotaAddress = json['quotaAddress'];
    orderAmount = json['orderAmount'];
    tokenQuantity = json['tokenQuantity'];
    value = json['value'];
    valueInUsd = json['valueInUsd'];
    orderType = json['orderType'];
    orderStatus = json['orderStatus'];
    orderTime = json['orderTime'];
    orderTimestamp = json['orderTimestamp'];
    tradingFee = json['tradingFee'];
    price = json['price'];
    txHash = json['txHash'];
    txBrowserUrl = json['txBrowserUrl'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['userId'] = this.userId;
    data['userHash'] = this.userHash;
    data['userBrowserUrl'] = this.userBrowserUrl;
    data['chain'] = this.chain;
    data['chainIconUrl'] = this.chainIconUrl;
    data['direction'] = this.direction;
    data['baseSymbol'] = this.baseSymbol;
    data['baseSymbolIcon'] = this.baseSymbolIcon;
    data['baseAddress'] = this.baseAddress;
    data['quotaSymbol'] = this.quotaSymbol;
    data['quotaAddress'] = this.quotaAddress;
    data['orderAmount'] = this.orderAmount;
    data['tokenQuantity'] = this.tokenQuantity;
    data['value'] = this.value;
    data['valueInUsd'] = this.valueInUsd;
    data['orderType'] = this.orderType;
    data['orderStatus'] = this.orderStatus;
    data['orderTime'] = this.orderTime;
    data['tradingFee'] = this.tradingFee;
    data['price'] = this.price;
    data['txHash'] = this.txHash;
    data['txBrowserUrl'] = this.txBrowserUrl;
    return data;
  }
}
