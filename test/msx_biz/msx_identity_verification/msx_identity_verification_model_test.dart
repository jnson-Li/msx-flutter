import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';

void main() {
  // 覆盖认证接口状态到客户端枚举的映射，未知状态不能被误判为通过。
  group('实名认证响应', () {
    test('企业与个人认证标记独立保留，缺失保持未知', () {
      final info = MSXEnterpriseAuthInfo.fromJson({
        'isEnterpriseAuth': true,
        'isPersonalAuth': false,
      });
      expect(info.isEnterpriseAuth, isTrue);
      expect(info.isPersonalAuth, isFalse);
      final empty = MSXEnterpriseAuthInfo.fromJson({});
      expect(empty.isEnterpriseAuth, isNull);
      expect(empty.isPersonalAuth, isNull);
    });

    for (final status in MSXEnterpriseApplyStatus.values) {
      test('企业申请状态 ${status.value} 映射正确', () {
        final result = MSXEnterpriseApplyResult.fromJson({
          'enterpriseName': 'Fixture Company',
          'reason': 'fixture reason',
          'status': status.value,
        });
        expect(result.enterpriseName, 'Fixture Company');
        expect(result.reason, 'fixture reason');
        expect(result.status, status);
      });
    }

    test('空详情不创建虚构的国家或个人认证信息', () {
      final info = MSXRealAuthInfoVO.fromJson({});
      expect(info.country, isNull);
      expect(info.userAuthInfoVo, isNull);
      expect(info.isKycBlack, isNull);
      expect(info.isJumioKycLimit, isNull);
      expect(info.jumioKycLimitTime, isNull);
      expect(info.isJc, isNull);
    });

    test('详情解析嵌套国家、限制和认证状态', () {
      final info = MSXRealAuthInfoVO.fromJson({
        'isKycBlack': 0,
        'isJumioKycLimit': 1,
        'jumioKycLimitTime': 1700000000123,
        'isJc': 1,
        'country': {'id': 7, 'code': '65', 'shortName': 'SG'},
        'userAuthInfoVo': {
          'cardType': 2,
          'countryId': '7',
          'countryCode': '65',
          'advanceAuthStatus': 3,
          'failReason': 'fixture reason',
          'type': 3,
          'upgradeSumsub': true,
        },
      });
      expect(info.isKycBlack, 0);
      expect(info.isJumioKycLimit, 1);
      expect(info.jumioKycLimitTime, 1700000000123);
      expect(info.isJc, 1);
      expect(info.country!.code, '65');
      final user = info.userAuthInfoVo!;
      expect(user.cardType, MSXAuthCardType.passport);
      expect(user.countryId, '7');
      expect(user.countryCode, '65');
      expect(user.advanceAuthStatus, MSXUserAuthStatus.unapprovedAndRetry);
      expect(user.failReason, 'fixture reason');
      expect(user.type, 3);
      expect(user.upgradeSumsub, isTrue);
    });

    for (final status in MSXUserAuthStatus.values) {
      test('个人认证状态 ${status.value} 不丢失重试差异', () {
        final user = MSXUserAuthInfoVo.fromJson(
            {'advanceAuthStatus': status.value}, 'Fixture Country');
        expect(user.advanceAuthStatus, status);
        expect(user.countryName, 'Fixture Country');
      });
    }

    for (final card in MSXAuthCardType.values) {
      test('证件类型 ${card.value} 映射正确', () {
        expect(
            MSXUserAuthInfoVo.fromJson({'cardType': card.value}, null).cardType,
            card);
      });
    }

    test('未知或缺失状态不映射到审核通过', () {
      for (final unknown in <dynamic>[null, 99]) {
        expect(MSXEnterpriseApplyResult.fromJson({'status': unknown}).status,
            isNull);
        final user = MSXUserAuthInfoVo.fromJson(
            {'cardType': unknown, 'advanceAuthStatus': unknown}, null);
        expect(user.cardType, isNull);
        expect(user.advanceAuthStatus, isNull);
      }
    });

    test('只返回个人信息时无需国家对象也能解析', () {
      final info = MSXRealAuthInfoVO.fromJson({
        'userAuthInfoVo': {'advanceAuthStatus': 1},
      });
      expect(info.country, isNull);
      expect(
          info.userAuthInfoVo!.advanceAuthStatus, MSXUserAuthStatus.inReview);
      expect(info.userAuthInfoVo!.countryName, isNull);
    });

    test('认证方式支持人工和 Sumsub，已废弃及未知方式保持 null', () {
      expect(MSXKycTypeInfoVO.fromJson({'type': 1}).type, MSXKycType.manual);
      expect(MSXKycTypeInfoVO.fromJson({'type': 3}).type, MSXKycType.sumsub);
      for (final unknown in <dynamic>[null, 2, 99]) {
        expect(MSXKycTypeInfoVO.fromJson({'type': unknown}).type, isNull);
      }
    });

    test('认证准备信息缺失凭证时不填充伪造值', () {
      final info = MSXKycAccessInfoVO.fromJson({
        'countryNameAlph3': 'SGP',
        'verifyUrl': 'https://example.invalid/verify',
      });
      expect(info.countryNameAlph3, 'SGP');
      expect(info.verifyUrl, 'https://example.invalid/verify');
      expect(info.token, isNull);
      expect(info.verifyCode, isNull);
    });
  });

  // 提交结构使用合成夹具；不包含真实身份、认证凭证或用户数据。
  test('实名认证提交包含全部协议字段且不会交换正反面照片', () {
    final dto = MSXKycAuthInfoDTO(
      realName: 'Fixture Person',
      cardType: '2',
      countryId: '7',
      countryCode: '65',
      cardId: 'fixture-document',
      videoUrl: 'fixture-video',
      frontImg: 'fixture-front',
      backImg: 'fixture-back',
      faResultId: '',
      verifyCode: '',
    );
    expect(dto.toJson(), {
      'realName': 'Fixture Person',
      'cardType': '2',
      'countryId': '7',
      'countryCode': '65',
      'cardId': 'fixture-document',
      'videoUrl': 'fixture-video',
      'frontImg': 'fixture-front',
      'backImg': 'fixture-back',
      'faResultId': '',
      'verifyCode': '',
    });
  });
}
