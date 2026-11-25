import 'package:msx/msx_extension/msx_json_extension.dart';

/// 链上可划转的币种 例如SOL等
class MSXSpotAssetModel {
  /// 币种
  String? symbol;

  /// 名称, 代币的全称
  String? name;

  /// 全部余额
  String? totalAmount;

  /// 可用余额
  String? balance;

  /// 冻结余额
  String? frozenAmount;

  /// 代币图片logo、目前只有sol
  String? imageUrl;

  MSXSpotAssetModel(
      {this.symbol,
      this.name,
      this.totalAmount,
      this.balance,
      this.frozenAmount,
      this.imageUrl});

  MSXSpotAssetModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    name = json['name'];
    totalAmount = json['totalAmount'];
    balance = json['balance'];
    frozenAmount = json['frozenAmount'];
    imageUrl = json['imageUrl'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['symbol'] = this.symbol;
    data['name'] = this.name;
    data['totalAmount'] = this.totalAmount;
    data['balance'] = this.balance;
    data['frozenAmount'] = this.frozenAmount;
    data['imageUrl'] = this.imageUrl;
    return data;
  }
}

/// 链上持仓币种
class MSXOnChainAssetModel {
  /// 币种
  String? symbol;

  /// 名称, 代币的全称
  String? name;

  /// 合约地址
  String? address;

  /// 链名
  String? chainName;

  /// 持仓数量,KMB格式化
  String? amount;

  /// 价值, usd计价
  String? valueInUsd;

  /// 余额，可用数量
  String? balance;

  /// 余额，可用数量，无格式化
  String? formattedBalance;

  /// 余额，可用数量，无格式化
  String? balanceCount;

  /// 成本价格，目前没有值
  String? costPrice;

  /// 最新价格
  String? currentPrice;

  /// 盈亏usd
  String? profitLossInUsd;

  /// 币种icon图片
  String? imageUrl;

  /// 链icon图片
  String? chainIconUrl;

  /// 是否已被删除
  bool? isDeleted;

  MSXOnChainAssetModel(
      {this.symbol,
      this.name,
      this.address,
      this.chainName,
      this.amount,
      this.valueInUsd,
      this.balance,
      this.formattedBalance,
      this.balanceCount,
      this.costPrice,
      this.currentPrice,
      this.profitLossInUsd,
      this.imageUrl,
      this.chainIconUrl});

  MSXOnChainAssetModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    name = json['name'];
    address = json['address'];
    chainName = json['chainName'];
    amount = json['amount'];
    valueInUsd = json['valueInUsd'];
    balance = json['balance'];
    formattedBalance = json['formattedBalance'];
    balanceCount = json['balanceCount'];
    costPrice = json['costPrice'];
    currentPrice = json['currentPrice'];
    profitLossInUsd = json['profitLossInUsd'];
    imageUrl = json['imageUrl'];
    chainIconUrl = json['chainIconUrl'];
    isDeleted = json.getBool(
      'isDeleted',
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['symbol'] = this.symbol;
    data['name'] = this.name;
    data['address'] = this.address;
    data['chainName'] = this.chainName;
    data['amount'] = this.amount;
    data['valueInUsd'] = this.valueInUsd;
    data['balance'] = this.balance;
    data['formattedBalance'] = this.formattedBalance;
    data['balanceCount'] = this.balanceCount;
    data['costPrice'] = this.costPrice;
    data['currentPrice'] = this.currentPrice;
    data['profitLossInUsd'] = this.profitLossInUsd;
    data['imageUrl'] = this.imageUrl;
    data['chainIconUrl'] = this.chainIconUrl;
    data['isDeleted'] = this.isDeleted;
    return data;
  }
}
