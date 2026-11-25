import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 认证类型
enum MSXIdentityVerificationAuthType {
  /// 个人
  personal('1'),

  /// 企业
  enterprise('2');

  final String value;

  const MSXIdentityVerificationAuthType(this.value);

  static MSXIdentityVerificationAuthType? fromString(dynamic value) =>
      MSXIdentityVerificationAuthType.values
          .firstOrNullWhere(
            (element) => element.value == value,
          );
}

/// 企业认证结果
enum MSXEnterpriseApplyStatus {
  /// -1：未认证
  notVerified(-1),

  /// 0：待审核
  pendingReview(0),

  /// 1：已通过
  approved(1),

  /// 2：未通过
  unapproved(2);

  final int value;

  const MSXEnterpriseApplyStatus(this.value);

  static MSXEnterpriseApplyStatus? fromString(dynamic value) =>
      MSXEnterpriseApplyStatus.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 认证证件类型
enum MSXAuthCardType {
  /// 1：身份证
  idCard(1),

  /// 2：护照
  passport(2),

  /// 3：驾驶照
  drivingLicense(3),

  /// 4：其他
  others(4);

  final int value;

  const MSXAuthCardType(this.value);

  static MSXAuthCardType? fromString(dynamic value) =>
      MSXAuthCardType.values.firstOrNullWhere((element) => element.value == value);

  // 标题
  String title(BuildContext context) {
    switch (this) {
      case MSXAuthCardType.idCard:
        return context.l10n().kyc_id_card;
      case MSXAuthCardType.passport:
        return context.l10n().kyc_passport_name;
      case MSXAuthCardType.drivingLicense:
        return context.l10n().kyc_driving_license_name;
      case MSXAuthCardType.others:
        return context.l10n().kyc_other_name;
    }
  }
}

/// 个人认证状态
enum MSXUserAuthStatus {
  /// 0未提交
  notSubmit(0),

  /// 1审核中
  inReview(1),

  /// 2审核通过
  approved(2),

  /// 3审核不通过(可以再次提交)
  unapprovedAndRetry(3),

  /// 4审核不通过（不能再次提交）
  unapprovedAndEnd(4);

  final int value;

  const MSXUserAuthStatus(this.value);

  static MSXUserAuthStatus? fromString(dynamic value) => MSXUserAuthStatus.values
      .firstOrNullWhere((element) => element.value == value);
}

/// 认证方式
enum MSXKycType {
  /// 1-人工
  manual(1),

  /// 2-jumio(已经弃用)
  // jumio(2),

  /// 3-sumsub
  sumsub(3);

  final int value;

  const MSXKycType(this.value);

  static MSXKycType? fromString(dynamic value) =>
      MSXKycType.values.firstOrNullWhere((element) => element.value == value);
}

/// 实名认证等级
enum MSXAuthLevel {
  /// 0:没认证
  notVerify(0),

  /// 1:初级认证
  // primaryAuth(1),

  /// 2：实名认证，
  advanceAuth(2),

  /// 3:企业认证
  enterpriseAuth(3);

  final int value;

  const MSXAuthLevel(this.value);

  static MSXAuthLevel? fromString(dynamic value) =>
      MSXAuthLevel.values.firstOrNullWhere((element) => element.value == value);
}
