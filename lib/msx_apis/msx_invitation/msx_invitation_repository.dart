import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_model/msx_partner_apply_request.dart';

//邀请返佣的接口定义
class MSXInvitationRepository {
  final MSXRequest _request;

  MSXInvitationRepository([MSXRequest? request])
      : _request = request ?? MSXRequest();
  //用户返佣信息
  Future<MSXProfileInfo?> getProfileInfo() async {
    final resultJson = await MSXRequest().get(path: "/ex/invite/profile/info");
    return resultJson == null ? null : MSXProfileInfo.fromJson(resultJson);
  }

  //默认最高返佣比例
  Future<MSXCommissionLevelHigh?> getCommissionLevelHigh() async {
    final resultJson =
        await MSXRequest().get(path: "/ex/invite/public/commission-level/high");
    return resultJson == null
        ? null
        : MSXCommissionLevelHigh.fromJson(resultJson);
  }

  //数据总览
  Future<MSXDataSummary?> getDataSummary(int? days) async {
    final resultJson = await MSXRequest().get(
        path: "/ex/invite/commission-data/summary",
        queryParameters: {"days": days});
    return resultJson == null ? null : MSXDataSummary.fromJson(resultJson);
  }

  //申请成为代理商的门槛
  Future<MSXTradeSummary?> getTradeSummary() async {
    final resultJson = await MSXRequest()
        .get(path: "/ex/invite/commission-data/trade-day-summary");
    return resultJson == null ? null : MSXTradeSummary.fromJson(resultJson);
  }

  //提交合伙人（渠道）申请，与申请记录查询同路径
  Future submitPartnerApply(MSXPartnerApplyRequest request) async {
    final resultJson = await MSXRequest()
        .post(path: "/ex/invite/partner/channel/apply", data: request.toMap());
    return resultJson;
  }

  //邀请码列表
  Future<MSXInviteCodeList?> getInviteCodeList() async {
    final resultJson = await MSXRequest().get(
        path: "/ex/invite/invite-code/list", queryParameters: {"pageSize": 20});
    return resultJson == null ? null : MSXInviteCodeList.fromJson(resultJson);
  }

  //新增推荐
  Future addInviteCode(double selfCommissionRate) async {
    final resultJsn = await MSXRequest().post(
        path: "/ex/invite/invite-code",
        data: {"selfCommissionRate": selfCommissionRate});
    return resultJsn;
  }

  //修改备注
  Future updateRemark(num? id, String newRemark) async {
    final resultJson = await MSXRequest().put(
        path: "/ex/invite/invite-code/remark/$id", data: {"remark": newRemark});
    return resultJson;
  }

  //设为默认
  Future setDefault(num? id) async {
    final resultJson =
        await MSXRequest().put(path: "/ex/invite/invite-code/default/$id");
    return resultJson;
  }

  //好友列表
  Future<MSXInvitees?> friendList(String? inviteCode, num? fromId) async {
    final resultJson = await MSXRequest().get(
        path: "/ex/invite/profile/invitees",
        queryParameters: {
          "inviteCode": inviteCode,
          "fromId": fromId,
          "direction": "NEXT",
          "limit": 20
        });
    return resultJson == null ? null : MSXInvitees.fromJson(resultJson);
  }

  /// 合伙人等级列表
  Future<List<MSXPartnerLevelBean>?> getPartnerLevel() async {
    final resultJson = await MSXRequest()
        .get(path: "/ex/invite/public/commission-level/partner-level");
    if (resultJson is List) {
      return resultJson.map((e) => MSXPartnerLevelBean.fromJson(e)).toList();
    }
    return null;
  }

  ///合伙人申请查询
  Future<List<MSXChannelApply>?> getChannelApply() async {
    final resultJson =
        await MSXRequest().get(path: "/ex/invite/partner/channel/apply");
    if (resultJson is List) {
      return resultJson.map((e) => MSXChannelApply.fromJson(e)).toList();
    }
    return null;
  }

  ///被邀请人列表
  Future<MSXInvitationFriend?> getInvitationFriends(
      int limite, num? fromId) async {
    final resultJson = await MSXRequest().get(
        path: "/ex/invite/commission-data/invitees",
        queryParameters: {
          "fromId": fromId,
          "direction": "NEXT",
          "limit": limite
        });
    return resultJson == null ? null : MSXInvitationFriend.fromJson(resultJson);
  }

  /// 合伙人海报配置接口：获取多语言海报背景图与分享文案配置列表
  Future<List<MSXShareConfigItem>?> getShareConfig() async {
    final resultJson =
        await _request.get(path: "/ex/invite/public/share/config");
    if (resultJson is List) {
      return resultJson.map((e) => MSXShareConfigItem.fromJson(e)).toList();
    }
    return null;
  }
}
