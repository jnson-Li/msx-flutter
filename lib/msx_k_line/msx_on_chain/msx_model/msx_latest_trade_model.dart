


import 'package:msx/msx_extension/msx_json_extension.dart';

class MSXLatestTradeModel {

  String? tokenAddress;// 交易合约地址
  String? pairAddress;// 交易对合约地址
  String? baseAddress;// 代币合约地址
  String? quoteAddress;// 报价代币合约地址
  int? act;// 交易类型：1=买入 2=卖出 3=新增入池 4=移除入池
  String? maker;// 交易者
  String? amount;// 数量
  String? formattedAmount;// 数量描述
  String? priceInSol;// 以SOL计价的价格
  String? formattedPriceInSol;// 以SOL计价的价格描述
  String? priceInUsd;// 以USD计价的价格
  String? formattedPriceInUsd;// 以USD计价的价格描述
  String? volumeInUsd;// 以USD计价的成交额
  String? formattedVolumeInUsd;// 以USD计价的成交额描述
  String? volumeInSol;// 以SOL计价的成交额
  String? formattedVolumeInSol;// 以SOL计价的成交额描述
  String? tx;// 交易哈希
  String? txBrowserUrl;// 交易浏览器链接
  int? timestamp;// 交易时间戳
  String? formattedTimestamp;// 交易时间戳描述
  String? dexName;// 交易平台
  int? createdAt;// 创建时间戳


  MSXLatestTradeModel.fromJson(Map<dynamic, dynamic> json) {
    tokenAddress = json.getString('tokenAddress');
    pairAddress = json.getString('pairAddress');
    baseAddress = json.getString('baseAddress');
    quoteAddress = json.getString('quoteAddress');
    act = json.getInt('act');
    maker = json.getString('maker');
    amount = json.getString('amount');
    formattedAmount = json.getString('formattedAmount');
    priceInSol = json.getString('priceInSol');
    formattedPriceInSol = json.getString('formattedPriceInSol');
    priceInUsd = json.getString('priceInUsd');
    formattedPriceInUsd = json.getString('formattedPriceInUsd');
    volumeInUsd = json.getString('volumeInUsd');
    formattedVolumeInUsd = json.getString(
      'formattedVolumeInUsd',
    );
    volumeInSol = json.getString('volumeInSol');
    formattedVolumeInSol = json.getString('formattedVolumeInSol');
    tx = json.getString('tx');
    txBrowserUrl = json.getString('txBrowserUrl');
    timestamp = (json.getInt('timestamp') ?? 0) * 1000;
    formattedTimestamp = json.getString('formattedTimestamp');
    dexName = json.getString('dexName');
    createdAt = json.getInt('createdAt');
  }
}