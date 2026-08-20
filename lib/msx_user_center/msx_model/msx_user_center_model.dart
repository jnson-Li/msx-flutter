class MSXReviewAvatarNickname {
  bool? headImgIsAudit; //头像是否正在审核中
  bool? nickIsAudit; //昵称是否正在审核中

  MSXReviewAvatarNickname(this.headImgIsAudit, this.nickIsAudit);

  MSXReviewAvatarNickname.fromJson(Map<String, dynamic> json) {
    headImgIsAudit = json['headImgIsAudit'];
    nickIsAudit = json['nickIsAudit'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['headImgIsAudit'] = headImgIsAudit;
    data['nickIsAudit'] = nickIsAudit;
    return data;
  }
}

class MSXNickImgModel {
  int? userId;
  int? accountId;
  String? nickName;
  String? headImg;

  MSXNickImgModel({
    this.userId,
    this.accountId,
    this.nickName,
    this.headImg,
  });

  MSXNickImgModel.fromMap(Map<String, dynamic> data) {
    userId = data['userId'];
    accountId = data['accountId'];
    nickName = data['nickName'];
    headImg = data['headImg'];
  }
}
