class MSXWalletBillListTotal {
  bool? hasPrev;
  bool? hasNext;
  List<MSXWalletBillListItem>? items;

  MSXWalletBillListTotal({this.hasPrev, this.hasNext, this.items});

  MSXWalletBillListTotal.fromJson(Map<String, dynamic> json) {
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
    if (json['items'] != null) {
      items = <MSXWalletBillListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXWalletBillListItem.fromJson(v));
      },
      );
    }
  }
}

class MSXWalletBillListItem {
  String? id;
  String? currency;
  String? amount;
  String? afterAmount;
  String? from;
  String? to;
  String? side;
  String? type;
  int? timestamp;
  String? bizId; //业务id
  String? remark;

  MSXWalletBillListItem(
      {this.id,
      this.currency,
      this.amount,
      this.afterAmount,
      this.from,
      this.to,
      this.side,
      this.type,
      this.timestamp,
      this.bizId,
      this.remark});

  MSXWalletBillListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    currency = json['currency'];
    amount = json['amount'];
    afterAmount = json['afterAmount'];
    from = json['from'];
    to = json['to'];
    side = json['side'];
    type = json['type'];
    timestamp = json['timestamp'];
    bizId = json['bizId'];
    remark = json['remark'];
  }
}