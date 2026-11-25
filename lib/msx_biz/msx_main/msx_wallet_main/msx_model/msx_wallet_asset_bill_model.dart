import 'package:msx/msx_extension/msx_string_extension.dart';

class MSXWalletAssetBillModel {

  String? time;
  String? symbol;
  String? symbolImage;
  String? chain;
  String? amount;
  String? token;
  ///操作类型 1划转 2交易 3划转费用 4交易费用
  int? opCode;
  String? plusMinusSigns;


  MSXWalletAssetBillModel({this.symbol, this.time, this.symbolImage, this.chain, this.amount, this.token, this.plusMinusSigns, this.opCode});

  MSXWalletAssetBillModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    time = json['time'].toString();
    symbolImage = json['symbolImage'];
    chain = json['chain'];
    amount = json['amount'];
    token = json['token'];
    opCode = json['opCode'];
    plusMinusSigns = json['plusMinusSigns'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['symbol'] = symbol;
    data['time'] = time;
    data['symbolImage'] = symbolImage;
    data['chain'] = chain;
    data['amount'] = amount;
    data['token'] = token;
    data['opCode'] = opCode;
    data['plusMinusSigns'] = plusMinusSigns;
    return data;
  }

  get formatAmount {
    if (amount == null) return '0';
    if (amount!.startsWith('-')) {
      return "-${amount!.replaceFirst(
        '-', '',
      ).onChainPriceFormat()}";
    }else{
      return amount!.onChainPriceFormat();
    }
  }
}
