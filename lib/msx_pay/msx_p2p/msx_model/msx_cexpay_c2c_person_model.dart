
class MSXpayC2cPersonModel {
  MSXpayC2cPersonModel({
      this.pageCount, 
      this.totalCount, 
      this.items,});

  MSXpayC2cPersonModel.fromJson(dynamic json) {
    pageCount = json['pageCount'];
    totalCount = json['totalCount'];
    if (json['items'] != null) {
      items = [];
      json['items'].forEach((v) {
        items?.add(MSXItems.fromJson(v));
      });
    }
  }
  int? pageCount;
  int? totalCount;
  List<MSXItems>? items;
MSXpayC2cPersonModel copyWith({  int? pageCount,
  int? totalCount,
  List<MSXItems>? items,
}) => MSXpayC2cPersonModel(  pageCount: pageCount ?? this.pageCount,
  totalCount: totalCount ?? this.totalCount,
  items: items ?? this.items,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['pageCount'] = pageCount;
    map['totalCount'] = totalCount;
    if (items != null) {
      map['items'] = items?.map((v) => v.toJson()).toList();
    }
    return map;
  }

}

/// merchantId : 7291906424843
/// createTime : 1758618894000
/// updateTime : 1758618894000
/// id : 29
/// state : 1
/// merchantName : "自动化商家"

class MSXItems {
  MSXItems({
      this.merchantId, 
      this.createTime, 
      this.updateTime, 
      this.id, 
      this.state, 
      this.merchantName,});

  MSXItems.fromJson(dynamic json) {
    merchantId = json['merchantId'];
    createTime = json['createTime'];
    updateTime = json['updateTime'];
    id = json['id'];
    state = json['state'];
    merchantName = json['merchantName'];
  }
  int? merchantId;
  int? createTime;
  int? updateTime;
  int? id;
  int? state;
  String? merchantName;
MSXItems copyWith({  int? merchantId,
  int? createTime,
  int? updateTime,
  int? id,
  int? state,
  String? merchantName,
}) => MSXItems(  merchantId: merchantId ?? this.merchantId,
  createTime: createTime ?? this.createTime,
  updateTime: updateTime ?? this.updateTime,
  id: id ?? this.id,
  state: state ?? this.state,
  merchantName: merchantName ?? this.merchantName,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['merchantId'] = merchantId;
    map['createTime'] = createTime;
    map['updateTime'] = updateTime;
    map['id'] = id;
    map['state'] = state;
    map['merchantName'] = merchantName;
    return map;
  }

}