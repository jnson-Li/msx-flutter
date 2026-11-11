import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
//用户返佣信息的数据类
class MSXProfileInfo {
  // 比例可能以整数（如 0、1）下发，按 num 接收避免类型转换异常
  num? highCommissionRate; // 最高佣金比例
  String? inviteCode; //推荐码
  // 返佣比例可能以整数下发（如 0、1），统一按 num 保存，避免 int 赋值给 double 时类型转换异常
  num? selfCommissionRate; //我的返佣比例（旧协议，普通用户为现货兼容值）
  num? inviteeCommissionRate; //好友返佣比例（旧协议，普通用户为现货兼容值）
  num? spotSelfCommissionRate; //普通用户-本人占现货总佣金的份额，0～1
  num? futureSelfCommissionRate; //普通用户-本人占合约总佣金的份额，0～1
  num? spotInviteeCommissionRate; //普通用户-好友现货份额
  num? futureInviteeCommissionRate; //普通用户-好友合约份额
  bool? isPartner; // 是否合伙人
  bool? isLoginLimit; //账户是否封禁,true-封禁，false-正常
  bool? isDirector; //为true代表非自然客
  num? partnerSpotSelfCommissionRate; //合伙人时-我的现货返佣比例
  num? partnerSpotInviteeCommissionRate; //合伙人时-好友现货返佣比例
  num? partnerFutureSelfCommissionRate; //合伙人时-我的合约返佣比例
  num? partnerFutureInviteeCommissionRate; //合伙人时-好友合约返佣比例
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
    highCommissionRate = json['highCommissionRate'] as num?;
    inviteCode = json['inviteCode'];
    selfCommissionRate = json['selfCommissionRate'] as num?;
    inviteeCommissionRate = json['inviteeCommissionRate'] as num?;
    spotSelfCommissionRate = json['spotSelfCommissionRate'] as num?;
    futureSelfCommissionRate = json['futureSelfCommissionRate'] as num?;
    spotInviteeCommissionRate = json['spotInviteeCommissionRate'] as num?;
    futureInviteeCommissionRate = json['futureInviteeCommissionRate'] as num?;
    partnerSpotSelfCommissionRate = json['partnerSpotSelfCommissionRate'] as num?;
    partnerSpotInviteeCommissionRate = json['partnerSpotInviteeCommissionRate'] as num?;
    partnerFutureSelfCommissionRate = json['partnerFutureSelfCommissionRate'] as num?;
    partnerFutureInviteeCommissionRate = json['partnerFutureInviteeCommissionRate'] as num?;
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
    data['spotSelfCommissionRate'] = spotSelfCommissionRate;
    data['futureSelfCommissionRate'] = futureSelfCommissionRate;
    data['spotInviteeCommissionRate'] = spotInviteeCommissionRate;
    data['futureInviteeCommissionRate'] = futureInviteeCommissionRate;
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

  // 邀请卡片返佣比例取值规则：
  // 合伙人/渠道继续使用角色实际返佣字段（partner*）；
  // 普通用户使用现货/合约独立份额，接口未下发某产品字段（如后端未升级）时回退旧统一份额字段。
  // 只做取值，不做任何运算，展示格式化统一交给 MSXInvitationUtils.formatCommissionRate。

  /// 我的合约返佣比例
  num? get displayFutureSelfRate =>
      isPartner == true ? partnerFutureSelfCommissionRate : (futureSelfCommissionRate ?? selfCommissionRate);

  /// 好友合约返佣比例
  num? get displayFutureInviteeRate =>
      isPartner == true ? partnerFutureInviteeCommissionRate : (futureInviteeCommissionRate ?? inviteeCommissionRate);

  /// 我的现货返佣比例
  num? get displaySpotSelfRate =>
      isPartner == true ? partnerSpotSelfCommissionRate : (spotSelfCommissionRate ?? selfCommissionRate);

  /// 好友现货返佣比例
  num? get displaySpotInviteeRate =>
      isPartner == true ? partnerSpotInviteeCommissionRate : (spotInviteeCommissionRate ?? inviteeCommissionRate);
}

/// 渠道/合伙人可分配的返佣比例上限，来自 GET /ex/invite/partner/common/commission-limit。
/// 后端以字符串下发，直接解析为 Decimal 作为四字段创建时的总返佣率。
class MSXCommissionLimit {
  String? spotMaxCommissionRate; // 现货可分配上限
  String? futureMaxCommissionRate; // 合约可分配上限

  MSXCommissionLimit({this.spotMaxCommissionRate, this.futureMaxCommissionRate});

  MSXCommissionLimit.fromJson(Map<String, dynamic> json) {
    spotMaxCommissionRate = json['spotMaxCommissionRate']?.toString();
    futureMaxCommissionRate = json['futureMaxCommissionRate']?.toString();
  }

  Map<String, dynamic> toJson() => {
        'spotMaxCommissionRate': spotMaxCommissionRate,
        'futureMaxCommissionRate': futureMaxCommissionRate,
      };

  /// 现货总返佣率；缺失、非法或不在 (0, 1] 内时返回 null，调用方应禁止提交
  Decimal? get spotMaxRate => _parseRate(spotMaxCommissionRate);

  /// 合约总返佣率；规则同 [spotMaxRate]
  Decimal? get futureMaxRate => _parseRate(futureMaxCommissionRate);

  static Decimal? _parseRate(String? raw) {
    final rate = Decimal.tryParse(raw?.trim() ?? '');
    if (rate == null || rate <= Decimal.zero || rate > Decimal.one) return null;
    return rate;
  }
}

//默认最高返佣比例
class MSXCommissionLevelHigh {
  // 比例可能以整数（如 0、1）下发，按 num 接收避免类型转换异常
  num? highCommissionRate; //最高佣金比例

  MSXCommissionLevelHigh({this.highCommissionRate});

  MSXCommissionLevelHigh.fromJson(Map<String, dynamic> json) {
    highCommissionRate = json['highCommissionRate'] as num?;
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

  // 返佣比例可能以整数 0、1 下发，统一按 num 接收，避免 int 赋值给 double 时类型异常

  /// 好友返佣比例（旧协议，普通用户为现货兼容值）
  num? inviteeCommissionRate;

  ///是否默认
  bool? isDefault;

  ///备注
  String? remark;

  ///我的返佣比例（旧协议，普通用户为现货兼容值）
  num? selfCommissionRate;

  /// 普通用户-本人占现货/合约总佣金的份额，以及好友对应份额
  num? spotSelfCommissionRate;
  num? futureSelfCommissionRate;
  num? spotInviteeCommissionRate;
  num? futureInviteeCommissionRate;

  /// 渠道/合伙人-现货/合约的我的、好友实际返佣率（占手续费的比例，不是份额）
  num? partnerSpotSelfCommissionRate;
  num? partnerSpotInviteeCommissionRate;
  num? partnerFutureSelfCommissionRate;
  num? partnerFutureInviteeCommissionRate;

  MSXInviteCodeListItemModel({
    this.id,
    this.inviteCode,
    this.inviteNum,
    this.inviteeCommissionRate,
    this.isDefault,
    this.remark,
    this.selfCommissionRate,
    this.spotSelfCommissionRate,
    this.futureSelfCommissionRate,
    this.spotInviteeCommissionRate,
    this.futureInviteeCommissionRate,
    this.partnerSpotSelfCommissionRate,
    this.partnerSpotInviteeCommissionRate,
    this.partnerFutureSelfCommissionRate,
    this.partnerFutureInviteeCommissionRate,
  });

  MSXInviteCodeListItemModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    inviteCode = json['inviteCode'];
    inviteNum = json['inviteNum'];
    inviteeCommissionRate = json['inviteeCommissionRate'] as num?;
    isDefault = json['isDefault'];
    remark = json['remark'];
    selfCommissionRate = json['selfCommissionRate'] as num?;
    spotSelfCommissionRate = json['spotSelfCommissionRate'] as num?;
    futureSelfCommissionRate = json['futureSelfCommissionRate'] as num?;
    spotInviteeCommissionRate = json['spotInviteeCommissionRate'] as num?;
    futureInviteeCommissionRate = json['futureInviteeCommissionRate'] as num?;
    partnerSpotSelfCommissionRate = json['partnerSpotSelfCommissionRate'] as num?;
    partnerSpotInviteeCommissionRate = json['partnerSpotInviteeCommissionRate'] as num?;
    partnerFutureSelfCommissionRate = json['partnerFutureSelfCommissionRate'] as num?;
    partnerFutureInviteeCommissionRate = json['partnerFutureInviteeCommissionRate'] as num?;
  }

  /// 新建方案时作为默认值的本人合约份额：未下发独立份额时回退旧统一份额
  num? get templateFutureSelfRate => futureSelfCommissionRate ?? selfCommissionRate;

  /// 新建方案时作为默认值的本人现货份额：未下发独立份额时回退旧统一份额
  num? get templateSpotSelfRate => spotSelfCommissionRate ?? selfCommissionRate;

  // 方案列表比例文案取值规则：
  // 合伙人/渠道读取 partner* 实际返佣率，缺失显示 "--"（旧字段语义不同，不做回退）；
  // 普通用户读取现货/合约独立份额，某产品缺失时回退旧统一份额，均缺失显示 "--"。

  /// 方案列表「我的 (合约/现货)」文案，如 50%/30%
  String getSelfFutureSpotRateText({bool isPartner = false}) => isPartner
      ? _futureSpotText(partnerFutureSelfCommissionRate, partnerSpotSelfCommissionRate)
      : _futureSpotText(futureSelfCommissionRate ?? selfCommissionRate, spotSelfCommissionRate ?? selfCommissionRate);

  /// 方案列表「好友 (合约/现货)」文案，取值规则同 [getSelfFutureSpotRateText]
  String getFriendFutureSpotRateText({bool isPartner = false}) => isPartner
      ? _futureSpotText(partnerFutureInviteeCommissionRate, partnerSpotInviteeCommissionRate)
      : _futureSpotText(
          futureInviteeCommissionRate ?? inviteeCommissionRate, spotInviteeCommissionRate ?? inviteeCommissionRate);

  String _futureSpotText(num? future, num? spot) =>
      "${MSXInvitationUtils.formatCommissionRate(future)}/${MSXInvitationUtils.formatCommissionRate(spot)}";

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['inviteCode'] = inviteCode;
    data['inviteNum'] = inviteNum;
    data['inviteeCommissionRate'] = inviteeCommissionRate;
    data['isDefault'] = isDefault;
    data['remark'] = remark;
    data['selfCommissionRate'] = selfCommissionRate;
    data['spotSelfCommissionRate'] = spotSelfCommissionRate;
    data['futureSelfCommissionRate'] = futureSelfCommissionRate;
    data['spotInviteeCommissionRate'] = spotInviteeCommissionRate;
    data['futureInviteeCommissionRate'] = futureInviteeCommissionRate;
    data['partnerSpotSelfCommissionRate'] = partnerSpotSelfCommissionRate;
    data['partnerSpotInviteeCommissionRate'] = partnerSpotInviteeCommissionRate;
    data['partnerFutureSelfCommissionRate'] = partnerFutureSelfCommissionRate;
    data['partnerFutureInviteeCommissionRate'] = partnerFutureInviteeCommissionRate;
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
  // 返佣比例可能以整数 0、1 下发，统一按 num 接收，避免 int 赋值给 double 时整页解析失败
  num? selfCommissionRate; // 旧协议我的比例（普通用户为现货兼容值）
  bool? isTrade;
  num? id;
  num? inviteeCommissionRate; // 旧协议好友比例（普通用户为现货兼容值）
  num? userId;
  // 普通用户：该好友绑定邀请码的现货/合约本人份额与好友份额
  num? spotSelfCommissionRate;
  num? futureSelfCommissionRate;
  num? spotInviteeCommissionRate;
  num? futureInviteeCommissionRate;
  // 合伙人：现货和合约实际返佣比例
  num? selfSpotCommissionRate; // 我的现货返佣比例
  num? selfFuturesCommissionRate; // 我的合约返佣比例
  num? inviteeSpotCommissionRate; // 受邀人现货返佣比例
  num? inviteeFuturesCommissionRate; // 受邀人合约返佣比例

  MSXInvitationFriendItem({this.regTime, this.isLoginLimit, this.selfCommissionRate,
      this.isTrade, this.id, this.inviteeCommissionRate, this.userId,
      this.selfSpotCommissionRate, this.selfFuturesCommissionRate,
      this.inviteeSpotCommissionRate, this.inviteeFuturesCommissionRate,
      this.spotSelfCommissionRate, this.futureSelfCommissionRate,
      this.spotInviteeCommissionRate, this.futureInviteeCommissionRate});

  // 邀请记录比例文案取值规则（「合约/现货」）：
  // 合伙人/渠道读取 self*/invitee* 实际返佣率，缺失显示 "--"（旧份额字段语义不同，不做回退）；
  // 普通用户读取现货/合约独立份额，某产品缺失时回退旧统一份额，均缺失显示 "--"。

  /// 邀请记录「我的返佣 (合约/现货)」文案，如 45%/0%
  String getSelfFutureSpotRateText({bool isPartner = false}) => isPartner
      ? _futureSpotText(selfFuturesCommissionRate, selfSpotCommissionRate)
      : _futureSpotText(futureSelfCommissionRate ?? selfCommissionRate, spotSelfCommissionRate ?? selfCommissionRate);

  /// 邀请记录「好友返佣 (合约/现货)」文案，取值规则同 [getSelfFutureSpotRateText]
  String getFriendFutureSpotRateText({bool isPartner = false}) => isPartner
      ? _futureSpotText(inviteeFuturesCommissionRate, inviteeSpotCommissionRate)
      : _futureSpotText(
          futureInviteeCommissionRate ?? inviteeCommissionRate, spotInviteeCommissionRate ?? inviteeCommissionRate);

  String _futureSpotText(num? future, num? spot) =>
      "${MSXInvitationUtils.formatCommissionRate(future)}/${MSXInvitationUtils.formatCommissionRate(spot)}";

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
    selfCommissionRate = json['selfCommissionRate'] as num?;
    isTrade = json['isTrade'];
    id = json['id'];
    inviteeCommissionRate = json['inviteeCommissionRate'] as num?;
    userId = json['userId'];
    spotSelfCommissionRate = json['spotSelfCommissionRate'] as num?;
    futureSelfCommissionRate = json['futureSelfCommissionRate'] as num?;
    spotInviteeCommissionRate = json['spotInviteeCommissionRate'] as num?;
    futureInviteeCommissionRate = json['futureInviteeCommissionRate'] as num?;
    selfSpotCommissionRate = json['selfSpotCommissionRate'] as num?;
    selfFuturesCommissionRate = json['selfFuturesCommissionRate'] as num?;
    inviteeSpotCommissionRate = json['inviteeSpotCommissionRate'] as num?;
    inviteeFuturesCommissionRate = json['inviteeFuturesCommissionRate'] as num?;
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
    data['spotSelfCommissionRate'] = spotSelfCommissionRate;
    data['futureSelfCommissionRate'] = futureSelfCommissionRate;
    data['spotInviteeCommissionRate'] = spotInviteeCommissionRate;
    data['futureInviteeCommissionRate'] = futureInviteeCommissionRate;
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
