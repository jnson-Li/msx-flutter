
import '../../../../../msx_extension/msx_json_extension.dart';
import '../../../../../msx_extension/msx_string_extension.dart';

class XCMAssetPositionListModel {
  String? symbol;//币种
  String? name;//名称, 代币的全称
  String? address;//合约地址
  String? chainName;//链名
  String? amount;//持仓数量,KMB格式化
  String? formattedAmount;//持仓数量,KMB格式化
  String? frozenAmount;//
  String? formattedFrozenAmount;//
  String? valueInUsd;//价值, usd计价
  String? formattedValueInUsd;//价值, usd计价
  String? balance;//余额，可用数量
  String? balanceCount;//余额，可用数量，无格式化
  String? formattedBalance;//余额，可用数量，无格式化
  String? costPrice;//成本价格，目前没有值
  String? formattedCostPrice;//成本价格，目前没有值
  String? currentPrice;//最新价格
  String? formattedCurrentPrice;//最新价格
  String? profitLossInUsd;//盈亏usd计，目前无
  String? formattedProfitLossInUsd;//盈亏usd计，目前无
  String? imageUrl;//代币图片logo、目前只有sol
  String? chainIconUrl; //链icon图片
  bool? isDeleted;//是否已被删除

  XCMAssetPositionListModel(
    this.symbol,
    this.name,
    this.address,
    this.chainName,
    this.amount,
    this.valueInUsd,
    this.balance,
    this.balanceCount,
    this.costPrice,
    this.currentPrice,
    this.profitLossInUsd,
    this.imageUrl,
    this.chainIconUrl,
    this.isDeleted,
  );

  XCMAssetPositionListModel.fromJson(Map<dynamic, dynamic> json) {

    symbol = json.getString('symbol');
    name = json.getString('name');
    address = json.getString('address');
    chainName = json.getString('chainName');
    amount = json.getString('amount');
    formattedAmount = json.getString('formattedAmount');
    valueInUsd = json.getString('valueInUsd');
    formattedValueInUsd = json.getString('formattedValueInUsd');
    balance = json.getString('balance');
    formattedBalance = json.getString('formattedBalance');
    balanceCount = json.getString('balanceCount');
    costPrice = json.getString('costPrice');
    formattedCostPrice = json.getString('formattedCostPrice');
    currentPrice = json.getString('currentPrice');
    formattedCurrentPrice = json.getString('formattedCurrentPrice');
    profitLossInUsd = json.getString('profitLossInUsd');
    formattedProfitLossInUsd = json.getString(
      'formattedProfitLossInUsd',
    );
    imageUrl = json.getString('imageUrl');
    chainIconUrl = json.getString('chainIconUrl');
    isDeleted = json.getBool('isDeleted');
  }

  String get getAmount{
    return amount?.onChainQuantityFormat(showK: false) ?? '--';
  }

  String get getBalance{
    return balance?.onChainQuantityFormat(showK: false) ?? '--';
  }

  String get getValueInUsd{
    return '\$${valueInUsd?.onChainPriceFormat() ?? '--'}';
  }

  String get getCostPrice {
    return '\$${costPrice?.onChainPriceFormat() ?? ''}';
  }

  String get getCurrentPrice {
    return '\$${currentPrice?.onChainPriceFormat() ?? ''}';
  }

  String get getProfitLoss {
    if (profitLossInUsd == null || profitLossInUsd == "0") {
      return "\$0";
    }
    if (profitLossInUsd!.startsWith('-')) {
      return "-\$${profitLossInUsd!.replaceFirst('-', '').onChainPriceFormat()}";
    }else {
      return "+\$${profitLossInUsd!.replaceFirst('+', '').onChainPriceFormat()}";
    }
  }
}
