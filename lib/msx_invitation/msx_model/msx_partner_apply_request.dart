/// 成为合伙人申请的提交请求体
///
/// 契约来源：H5（affiliate/application）提交接口
/// `POST /ex/invite/partner/channel/apply`。
/// 注意：
/// - 渠道字段为扁平结构，每渠道一个字段，未勾选的渠道传空字符串；
/// - Others 渠道格式为「用户填写的渠道名,账户」逗号拼接；
/// - `youtub` 为接口字段固有拼写（非笔误）；
/// - `partnerApplyType` 固定传 "2"（与 H5 同源）。
class MSXPartnerApplyRequest {
  const MSXPartnerApplyRequest({
    required this.userId,
    required this.email,
    required this.name,
    required this.partnerApplyType,
    this.kycCountryId,
    this.twitterPromotionChannels = '',
    this.youtubPromotionChannels = '',
    this.telegramPromotionChannels = '',
    this.othersPromotionChannels = '',
    this.twitterPersonal = '',
    this.youtubPersonal = '',
    this.telegramPersonal = '',
    this.mobile = '',
    this.othersPersonal = '',
    this.bdCode = '',
  });

  /// 用户 ID
  final String userId;

  /// 账户绑定邮箱
  final String email;

  /// KYC 国家 id（选填，未选择传 null）
  final int? kycCountryId;

  /// 用户名字
  final String name;

  /// 申请类型，H5 同源固定值 "2"
  final String partnerApplyType;

  /// 1、推广渠道：X
  final String twitterPromotionChannels;

  /// 1、推广渠道：Youtobe
  final String youtubPromotionChannels;

  /// 1、推广渠道：Telegram
  final String telegramPromotionChannels;

  /// 1、推广渠道：Others，格式「渠道名,账户」
  final String othersPromotionChannels;

  /// 2、个人信息：X
  final String twitterPersonal;

  /// 2、个人信息：Youtobe
  final String youtubPersonal;

  /// 2、个人信息：Telegram
  final String telegramPersonal;

  /// 2、个人信息：Mobile
  final String mobile;

  /// 2、个人信息：Others，格式「渠道名,账户」
  final String othersPersonal;

  /// BD 邀请码（选填）
  final String bdCode;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'email': email,
      'kycCountryId': kycCountryId,
      'name': name,
      'partnerApplyType': partnerApplyType,
      'twitterPromotionChannels': twitterPromotionChannels,
      'youtubPromotionChannels': youtubPromotionChannels,
      'telegramPromotionChannels': telegramPromotionChannels,
      'othersPromotionChannels': othersPromotionChannels,
      'twitterPersonal': twitterPersonal,
      'youtubPersonal': youtubPersonal,
      'telegramPersonal': telegramPersonal,
      'mobile': mobile,
      'othersPersonal': othersPersonal,
      'bdCode': bdCode,
    };
  }
}
