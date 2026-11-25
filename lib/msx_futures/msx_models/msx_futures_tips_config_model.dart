

class MSXFuturesMarketTipsConfigModel {
    
    ///业务类型0现货,1合约,默认0
    int? bizType;
    
    ///提示内容
    String? content;
    
    ///结束时间
    DateTime? endTime;
    
    ///id
    int? id;
    
    ///链接
    String? link;
    
    ///市场id
    int? marketId;
    
    ///市场名称
    String? marketName;
    
    ///模块 1.交易
    int? module;
    
    ///模块名称
    String? moduleName;
    
    ///开始时间
    DateTime? startTime;
    
    ///提示类型 1.弱 2.强 3.超强
    int? tipsType;
    
    ///提示类型
    String? tipsTypeName;

    MSXFuturesMarketTipsConfigModel({
        this.bizType,
        this.content,
        this.endTime,
        this.id,
        this.link,
        this.marketId,
        this.marketName,
        this.module,
        this.moduleName,
        this.startTime,
        this.tipsType,
        this.tipsTypeName,
    });


  Map<String, dynamic> toMap() {
    return {
      'bizType': bizType,
      'content': content,
      'endTime': endTime?.millisecondsSinceEpoch,
      'id': id,
      'link': link,
      'marketId': marketId,
      'marketName': marketName,
      'module': module,
      'moduleName': moduleName,
      'startTime': startTime?.millisecondsSinceEpoch,
      'tipsType': tipsType,
      'tipsTypeName': tipsTypeName,
    };
  }

  factory MSXFuturesMarketTipsConfigModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesMarketTipsConfigModel(
      bizType: int.tryParse('${map['bizType']}'),
      content: map['content'],
      endTime: map['endTime'] != null ? DateTime.fromMillisecondsSinceEpoch(map['endTime']) : null,
      id: int.tryParse('${map['id']}'),
      link: map['link'],
      marketId: int.tryParse(
        '${map['marketId']}',
      ),
      marketName: map['marketName'],
      module: int.tryParse('${map['module']}'),
      moduleName: map['moduleName'],
      startTime: map['startTime'] != null ? DateTime.fromMillisecondsSinceEpoch(map['startTime']) : null,
      tipsType: int.tryParse('${map['tipsType']}'),
      tipsTypeName: map['tipsTypeName'],
    );
  }
}
