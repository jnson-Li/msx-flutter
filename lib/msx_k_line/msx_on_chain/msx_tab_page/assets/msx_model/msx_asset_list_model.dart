
import '../../../../../msx_extension/msx_json_extension.dart';

class XCMAssetListModel {
  String? symbol;//币种
  String? name;//名称, 代币的全称
  String? totalAmount;//全部余额
  String? balance;//可用余额
  String? frozenAmount;//冻结余额
  String? imageUrl; //代币图片logo、目前只有sol

  XCMAssetListModel(this.symbol, this.name, this.totalAmount, this.balance,
      this.frozenAmount, this.imageUrl);

  XCMAssetListModel.fromJson(Map<dynamic, dynamic> json) {

    symbol = json.getString('symbol');
    name = json.getString('name');
    totalAmount = json.getString('totalAmount');
    balance = json.getString('balance');
    frozenAmount = json.getString(
      'frozenAmount',
    );
    imageUrl = json.getString('imageUrl');
  }
}