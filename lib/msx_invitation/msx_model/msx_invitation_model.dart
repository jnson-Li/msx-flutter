import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
//用户返佣信息的数据类
class MSXProfileInfo {
  double? highCommissionRate; // 最高佣金比例
  String? inviteCode; //推荐码
  double? selfCommissionRate; //我的返佣比例
  double? inviteeCommissionRate; //好友返佣比例
  bool? isPartner; // 是否合伙人
  bool? isLoginLimit; //账户是否封禁,true-封禁，false-正常
  bool? isDirector; //为true代表非自然客
  double? partnerSpotSelfCommissionRate; //合伙人时-我的现货返佣比例
  double? partnerSpotInviteeCommissionRate; //合伙人时-好友现货返佣比例
  double? partnerFutureSelfCommissionRate; //合伙人时-我的合约返佣比例
  double? partnerFutureInviteeCommissionRate; //合伙人时-好友合约返佣比例
  bool? bindBD; // 是否绑定BD
  double? spotCommissionRate; // 现货手续费返佣基数
  double? futureCommissionRate; // 合约手续费返佣基数

  MSXProfileInfo(
      {this.highCommissionRate,
      this.inviteCode,
      this.selfCommissionRate,
      this.inviteeCommissionRate,
      this.isPartner,
      this.isLoginLimit,
      this.bindBD});

  MSXProfileInfo.fromJson(Map<String, dynamic> json) {
    highCommissionRate = json['highCommissionRate'];
    inviteCode = json['inviteCode'];
    selfCommissionRate = json['selfCommissionRate'];
    inviteeCommissionRate = json['inviteeCommissionRate'];
    partnerSpotSelfCommissionRate = json['partnerSpotSelfCommissionRate'];
    partnerSpotInviteeCommissionRate = json['partnerSpotInviteeCommissionRate'];
    partnerFutureSelfCommissionRate = json['partnerFutureSelfCommissionRate'];
    partnerFutureInviteeCommissionRate = json['partnerFutureInviteeCommissionRate'];
    isPartner = json['isPartner'];
    isLoginLimit = json['isLoginLimit'];
    isDirector=json['isDirector'];
    bindBD=json['bindBD'];
    // 返佣基数可能以整数下发（如 0），统一按 num 转为 double，避免类型转换异常
    spotCommissionRate = (json['spotCommissionRate'] as num?)?.toDouble();
    futureCommissionRate = (json['futureCommissionRate'] as num?)?.toDouble();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['highCommissionRate'] = highCommissionRate;
    data['inviteCode'] = inviteCode;
    data['selfCommissionRate'] = selfCommissionRate;
    data['inviteeCommissionRate'] = inviteeCommissionRate;
    data['partnerSpotSelfCommissionRate'] = partnerSpotSelfCommissionRate;
    data['partnerSpotInviteeCommissionRate'] = partnerSpotInviteeCommissionRate;
    data['partnerFutureSelfCommissionRate'] = partnerFutureSelfCommissionRate;
    data['partnerFutureInviteeCommissionRate'] = partnerFutureInviteeCommissionRate;
    data['isPartner'] = isPartner;
    data['isLoginLimit'] = isLoginLimit;
    data['isDirector']=isDirector;
    data['bindBD']=bindBD;
    data['spotCommissionRate'] = spotCommissionRate;
    data['futureCommissionRate'] = futureCommissionRate;
    return data;
  }
}

//默认最高返佣比例
class MSXCommissionLevelHigh {
  double? highCommissionRate; //最高佣金比例

  MSXCommissionLevelHigh({this.highCommissionRate});

  MSXCommissionLevelHigh.fromJson(Map<String, dynamic> json) {
    highCommissionRate = json['highCommissionRate'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['highCommissionRate'] = highCommissionRate;
    return data;
  }

  /// 未登录时展示的最高返佣比例文案，规则同 [MSXInvitationUtils.formatCommissionRate]，未返回时按 0% 展示
  String getStringRate() {
    return MSXInvitationUtils.formatCommissionRate(highCommissionRate ?? 0);
  }
}

//数据总览
class MSXDataSummary {
  String? rebateAmount; //累计返佣
  String? rebateBackAmount; //累计返现
  int? tradeUserNum; //参与交易的总好友数
  int? inviteesNum; //邀请好友数

  MSXDataSummary(
      {this.rebateAmount,
      this.rebateBackAmount,
      this.tradeUserNum,
      this.inviteesNum});

  MSXDataSummary.fromJson(Map<String, dynamic> json) {
    rebateAmount = json['rebateAmount'];
    rebateBackAmount = json['rebateBackAmount'];
    tradeUserNum = json['tradeUserNum'];
    inviteesNum = json['inviteesNum'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['rebateAmount'] = rebateAmount;
    data['rebateBackAmount'] = rebateBackAmount;
    data['tradeUserNum'] = tradeUserNum;
    data['inviteesNum'] = inviteesNum;
    return data;
  }
}

class MSXTradeSummary {
  String? applyChannelTradeLimit; //申请成为jc代理商的交易门槛
  String? inviteesTradeAmount; //被邀请人交易量
  MSXTradeSummary({this.applyChannelTradeLimit});

  MSXTradeSummary.fromJson(Map<String, dynamic> json) {
    applyChannelTradeLimit = json["applyChannelTradeLimit"];
    inviteesTradeAmount = json["inviteesTradeAmount"];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['applyChannelTradeLimit'] = applyChannelTradeLimit;
    data['inviteesTradeAmount'] = inviteesTradeAmount;
    return data;
  }
}

//邀请码列表
class MSXInviteCodeList {
  int? totalCount;
  int? pageCount;
  List<MSXInviteCodeListItemModel?>? items;

  MSXInviteCodeList({this.totalCount, this.pageCount, this.items});

  MSXInviteCodeList.fromJson(Map<String, dynamic> json) {
    totalCount = json['totalCount'];
    pageCount = json['pageCount'];
    if (json['items'] != null) {
      items = <MSXInviteCodeListItemModel>[];
      json['items'].forEach((v) {
        items!.add(MSXInviteCodeListItemModel.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['totalCount'] = totalCount;
    data['pageCount'] = pageCount;
    data['items'] = items?.map((v) => v?.toJson()).toList();
    return data;
  }
}

//邀请码列表item
class MSXInviteCodeListItemModel {
  num? id;

  /// 邀请码
  String? inviteCode;

  /// 邀请人数量
  int? inviteNum;

  /// 好友返佣比例
  double? inviteeCommissionRate;

  ///是否默认
  bool? isDefault;

  ///备注
  String? remark;

  ///我的返佣比例
  double? selfCommissionRate;

  MSXInviteCodeListItemModel({
    this.id,
    this.inviteCode,
    this.inviteNum,
    this.inviteeCommissionRate,
    this.isDefault,
    this.remark,
    this.selfCommissionRate,
  });

  MSXInviteCodeListItemModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    inviteCode = json['inviteCode'];
    inviteNum = json['inviteNum'];
    inviteeCommissionRate = json['inviteeCommissionRate'];
    isDefault = json['isDefault'];
    remark = json['remark'];
    selfCommissionRate = json['selfCommissionRate'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['inviteCode'] = inviteCode;
    data['inviteNum'] = inviteNum;
    data['inviteeCommissionRate'] = inviteeCommissionRate;
    data['isDefault'] = isDefault;
    data['remark'] = remark;
    data['selfCommissionRate'] = selfCommissionRate;
    return data;
  }

  String getSelfRate() {
    // final invitationCommissionRate = kGlobalRef.read(invitationCommissionRateTextProvider);
    return MSXInvitationUtils.formatCommissionRate(selfCommissionRate ?? 0);
  }

  String getFriendRate() {
    // final invitationCommissionRate = kGlobalRef.read(invitationCommissionRateTextProvider);
    return MSXInvitationUtils.formatCommissionRate(inviteeCommissionRate ?? 0);
  }
}

class MSXInvitees {
  bool? hasNext;
  bool? hasPrev;
  List<MSXInviteesBean?>? items;

  MSXInvitees({this.items, this.hasNext, this.hasPrev});

  MSXInvitees.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXInviteesBean>[];
      json['items'].forEach((v) {
        items!.add(MSXInviteesBean.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasNext'] = hasNext;
    data['hasPrev'] = hasPrev;
    data['items'] = items?.map((v) => v?.toJson()).toList();
    return data;
  }
}

class MSXInviteesBean {
  num? id;
  num? userId;
  num? regTime;

  MSXInviteesBean({
    this.userId,
    this.regTime,
  });

  MSXInviteesBean.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    userId = json['userId'];
    regTime = json['regTime'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['userId'] = userId;
    data['regTime'] = regTime;
    return data;
  }
}

class MSXPartnerLevelBean {
  String? level;
  num? spotCommissionRate;
  num? futuresCommissionRate;
  num? monthTradeLimit;

  MSXPartnerLevelBean(
      {this.level,
      this.spotCommissionRate,
      this.futuresCommissionRate,
      this.monthTradeLimit});

  MSXPartnerLevelBean.fromJson(Map<String, dynamic> json) {
    level = json['level'];
    spotCommissionRate = json['spotCommissionRate'];
    futuresCommissionRate = json['futuresCommissionRate'];
    monthTradeLimit = json['monthTradeLimit'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['level'] = level;
    data['spotCommissionRate'] = spotCommissionRate;
    data['futuresCommissionRate'] = futuresCommissionRate;
    data['monthTradeLimit'] = monthTradeLimit;
    return data;
  }
}

class MSXChannelApply {
  int? auditStatus; //审核状态0 待审核 1审核通过 2 审核未通过
  num? id;
  String? rejectionReason; //拒绝原因
  num? time;

  MSXChannelApply({this.auditStatus, this.id, this.rejectionReason, this.time});

  MSXChannelApply.fromJson(Map<String, dynamic> json) {
    auditStatus = json['auditStatus'];
    id = json['id'];
    rejectionReason = json['rejectionReason'];
    time = json['time'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['auditStatus'] = auditStatus;
    data['id'] = id;
    data['rejectionReason'] = rejectionReason;
    data['time'] = time;
    return data;
  }
}

class MSXInvitationFriend {
  bool? hasNext;
  bool? hasPrev;
  List<MSXInvitationFriendItem?>? items;

  MSXInvitationFriend({this.items, this.hasNext, this.hasPrev});

  MSXInvitationFriend.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXInvitationFriendItem>[];
      json['items'].forEach((v) {
        items!.add(MSXInvitationFriendItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasNext'] = hasNext;
    data['hasPrev'] = hasPrev;
    data['items'] = items?.map((v) => v?.toJson()).toList();
    return data;
  }
}

class MSXInvitationFriendItem{
  int? regTime;
  bool?  isLoginLimit;
  double?  selfCommissionRate;
  bool? isTrade;
  num? id;
  double? inviteeCommissionRate;
  num? userId;
  // 新增字段：现货和合约返佣比例
  double? selfSpotCommissionRate; // 我的现货返佣比例
  double? selfFuturesCommissionRate; // 我的合约返佣比例
  double? inviteeSpotCommissionRate; // 受邀人现货返佣比例
  double? inviteeFuturesCommissionRate; // 受邀人合约返佣比例

  MSXInvitationFriendItem({this.regTime, this.isLoginLimit, this.selfCommissionRate,
      this.isTrade, this.id, this.inviteeCommissionRate, this.userId,
      this.selfSpotCommissionRate, this.selfFuturesCommissionRate,
      this.inviteeSpotCommissionRate, this.inviteeFuturesCommissionRate});

  /// 返佣比例展示文案「我的/好友」：比例 × 100，不乘全局返佣系数，接口未返回时按 0% 展示
  String getRebateRateText() =>
      "${MSXInvitationUtils.formatCommissionRate(selfCommissionRate ?? 0)}/${MSXInvitationUtils.formatCommissionRate(inviteeCommissionRate ?? 0)}";

  /// 合伙人现货返佣比例展示文案「我的/好友」，规则同 [getRebateRateText]
  String getSpotRateText() =>
      "${MSXInvitationUtils.formatCommissionRate(selfSpotCommissionRate ?? 0)}/${MSXInvitationUtils.formatCommissionRate(inviteeSpotCommissionRate ?? 0)}";

  /// 合伙人合约返佣比例展示文案「我的/好友」，规则同 [getRebateRateText]
  String getFuturesRateText() =>
      "${MSXInvitationUtils.formatCommissionRate(selfFuturesCommissionRate ?? 0)}/${MSXInvitationUtils.formatCommissionRate(inviteeFuturesCommissionRate ?? 0)}";

  MSXInvitationFriendItem.fromJson(Map<String, dynamic> json) {
    regTime = json['regTime'];
    isLoginLimit = json['isLoginLimit'];
    selfCommissionRate = json['selfCommissionRate'];
    isTrade = json['isTrade'];
    id = json['id'];
    inviteeCommissionRate = json['inviteeCommissionRate'];
    userId = json['userId'];
    selfSpotCommissionRate = json['selfSpotCommissionRate'];
    selfFuturesCommissionRate = json['selfFuturesCommissionRate'];
    inviteeSpotCommissionRate = json['inviteeSpotCommissionRate'];
    inviteeFuturesCommissionRate = json['inviteeFuturesCommissionRate'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['regTime'] = regTime;
    data['isLoginLimit'] = isLoginLimit;
    data['selfCommissionRate'] = selfCommissionRate;
    data['isTrade'] = isTrade;
    data['id'] = id;
    data['inviteeCommissionRate'] = inviteeCommissionRate;
    data['userId'] = userId;
    data['selfSpotCommissionRate'] = selfSpotCommissionRate;
    data['selfFuturesCommissionRate'] = selfFuturesCommissionRate;
    data['inviteeSpotCommissionRate'] = inviteeSpotCommissionRate;
    data['inviteeFuturesCommissionRate'] = inviteeFuturesCommissionRate;
    return data;
  }
}

/// 合伙人海报分享配置数据项
class MSXShareConfigItem {
  String? lang;
  String? content;
  String? posterUrl;

  MSXShareConfigItem({this.lang, this.content, this.posterUrl});

  MSXShareConfigItem.fromJson(Map<String, dynamic> json) {
    lang = json['lang'];
    content = json['content'];
    posterUrl = json['posterUrl'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['lang'] = lang;
    data['content'] = content;
    data['posterUrl'] = posterUrl;
    return data;
  }

  /// 根据当前语言匹配最合适的海报配置项：
  /// 1. 优先匹配当前语言且有海报或文案内容的配置项；
  /// 2. 兜底匹配英文 (en) 且有内容的配置项；
  /// 3. 兜底匹配任意有内容的配置项；
  /// 4. 匹配当前语言配置项（即使为空）；
  /// 5. 兜底英文配置项；
  /// 6. 兜底列表第一项。
  static MSXShareConfigItem? matchByLang(
    List<MSXShareConfigItem>? configs, {
    String? currentLang,
  }) {
    if (configs == null || configs.isEmpty) return null;
    final rawLang = currentLang ?? MSXAppInfoManager().appInfo?.lang ?? 'en';
    final lang = rawLang.toLowerCase().replaceAll('_', '-');

    final candidates = <String>[lang];
    if (lang == 'zh-cn' || lang == 'zh') {
      candidates.addAll(['zh', 'zh-cn', 'cn']);
    } else if (lang == 'zh-tw' || lang == 'zh-hk') {
      candidates.addAll(['zh-hk', 'zh-tw', 'hk']);
    } else if (lang == 'ko' || lang == 'kr') {
      candidates.addAll(['kr', 'ko']);
    } else if (lang == 'vi' || lang == 'vn') {
      candidates.addAll(['vn', 'vi']);
    } else if (lang == 'in' || lang == 'id') {
      candidates.addAll(['in', 'id']);
    }

    // 1. 优先匹配当前语言且有海报或文案内容的配置项
    for (final candidate in candidates) {
      for (final item in configs) {
        if (item.lang?.toLowerCase() == candidate &&
            ((item.posterUrl?.isNotEmpty ?? false) ||
                (item.content?.isNotEmpty ?? false))) {
          return item;
        }
      }
    }

    // 2. 兜底英文且有内容的配置项
    for (final item in configs) {
      if (item.lang?.toLowerCase() == 'en' &&
          ((item.posterUrl?.isNotEmpty ?? false) ||
              (item.content?.isNotEmpty ?? false))) {
        return item;
      }
    }

    // 3. 兜底任意有内容的配置项
    for (final item in configs) {
      if ((item.posterUrl?.isNotEmpty ?? false) ||
          (item.content?.isNotEmpty ?? false)) {
        return item;
      }
    }

    // 4. 匹配当前语言的配置项（即使海报/文案为空）
    for (final candidate in candidates) {
      for (final item in configs) {
        if (item.lang?.toLowerCase() == candidate) {
          return item;
        }
      }
    }

    // 5. 兜底英文项
    for (final item in configs) {
      if (item.lang?.toLowerCase() == 'en') {
        return item;
      }
    }

    // 6. 最终兜底列表首项
    return configs.first;
  }
}
