
class MSXJCBalanceBillsModel {
  /// 变动后余额
  String? afterAmount;
  /// 数量
  String? amount;
  /// 币种
  String? coin;
  /// 手续费抵扣金额及币种，仅供零金额 FEE 流水展示。
  String? deductFee;
  String? deductCoin;
  /// 时间
  int? createdTime;
  ///
  String? id;
  /// ADD:划入;SUB:转出
  String? side;
  /// 交易对
  String? symbol;
  int? assetType;

  /// EXCHANGE:划转;CLOSE_POSITION:平仓盈亏;TAKE_OVER:仓位接管;QIANG_PING_MANAGER:强平管理费（手续费）;
  /// FUND:资金费用;FEE:手续费 (开仓、平仓、强平);ADL:自动减仓;TAKE_OVER:仓位接管MERGE:仓位合并
  /// BONUS_GRANT:体验金发放 BONUS_TAKE_BACK:体验金回收;
  String? type;

  /// 体验金
  String? bonus;

  MSXJCBalanceBillsModel.fromMap(Map<String, dynamic> json) {
    afterAmount = json['afterAmount'];
    amount = json['amount']?.toString();
    coin = json['coin'];
    deductFee = json['deductFee']?.toString();
    deductCoin = json['deductCoin']?.toString();
    createdTime = json['createdTime'];
    id = json['id'];
    side = json['side'];
    symbol = json['symbol'];
    assetType = int.tryParse(json['assetType']?.toString() ?? '');
    type = json['type'];
    bonus = json['bonus'];
  }

}

// id: 319306242650554627,
// accountId: 3741708387070,
// coin: usdt,
// symbol: btc_usdt,
// type: FEE,
// amount: -0.0150,
// side: SUB,
// afterAmount: 9999993.7260,
// createdTime: 1705830540671
