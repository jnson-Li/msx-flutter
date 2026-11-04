import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_model/msx_partner_apply_request.dart';
import 'package:msx/msx_invitation/msx_model/msx_partner_apply_validator.dart';

MSXPartnerApplyChannelInput _channel({
  bool enabled = true,
  String account = 'acc',
  String channel = '',
  bool requiresChannel = false,
}) =>
    MSXPartnerApplyChannelInput(
      enabled: enabled,
      account: account,
      channel: channel,
      requiresChannel: requiresChannel,
    );

/// 以合法默认值调用校验器，单个用例只覆盖需要验证的字段
MSXPartnerApplyValidationError? _validate({
  String pid = '9527',
  String email = 'partner@example.com',
  String name = 'Tester',
  List<MSXPartnerApplyChannelInput>? promoChannels,
  List<MSXPartnerApplyChannelInput>? personalChannels,
}) =>
    MSXPartnerApplyValidator.validate(
      pid: pid,
      email: email,
      name: name,
      promoChannels: promoChannels ?? [_channel(enabled: false, account: '')],
      personalChannels: personalChannels ?? [_channel()],
    );

void main() {
  group('MSXPartnerApplyChannelInput', () {
    test('isFilled：勾选且账号非空才算有效，Others 还需填写渠道名', () {
      expect(_channel().isFilled, isTrue);
      expect(_channel(enabled: false).isFilled, isFalse);
      expect(_channel(account: '   ').isFilled, isFalse);
      expect(_channel(requiresChannel: true, channel: ' ').isFilled, isFalse);
      expect(
          _channel(requiresChannel: true, channel: 'Discord').isFilled, isTrue);
    });

    test('submitValue：未勾选传空字符串，普通渠道只传去空格后的账号', () {
      expect(_channel(enabled: false, account: 'acc').submitValue, '');
      expect(_channel(account: '  @msx  ').submitValue, '@msx');
    });

    test('submitValue：Others 渠道按「渠道名,账户」拼接并去除首尾空格', () {
      expect(
        _channel(requiresChannel: true, channel: ' Discord ', account: ' id1 ')
            .submitValue,
        'Discord,id1',
      );
    });
  });

  group('MSXPartnerApplyValidator.validate', () {
    test('所有必填项合法时校验通过', () {
      expect(_validate(), isNull);
    });

    test('PID、邮箱、名字为空或仅空格时返回对应必填错误', () {
      expect(_validate(pid: '  '), MSXPartnerApplyValidationError.pidRequired);
      expect(
          _validate(email: ' '), MSXPartnerApplyValidationError.emailRequired);
      expect(_validate(name: ''), MSXPartnerApplyValidationError.nameRequired);
    });

    test('邮箱格式校验：合法格式通过，缺少 @ 或域名后缀时报格式错误', () {
      expect(_validate(email: ' a.b+c@mail.example.com '), isNull);
      expect(_validate(email: 'abc.com'),
          MSXPartnerApplyValidationError.emailInvalid);
      expect(_validate(email: 'abc@mail'),
          MSXPartnerApplyValidationError.emailInvalid);
    });

    test('按页面字段顺序返回第一个错误', () {
      expect(_validate(pid: '', email: '', name: ''),
          MSXPartnerApplyValidationError.pidRequired);
      expect(_validate(email: 'bad', name: ''),
          MSXPartnerApplyValidationError.emailInvalid);
    });

    test('已勾选的推广或个人渠道漏填账号时报渠道账号错误', () {
      expect(
        _validate(promoChannels: [_channel(account: '')]),
        MSXPartnerApplyValidationError.channelAccountRequired,
      );
      expect(
        _validate(personalChannels: [_channel(), _channel(account: ' ')]),
        MSXPartnerApplyValidationError.channelAccountRequired,
      );
    });

    test('已勾选的 Others 渠道漏填渠道名时报渠道账号错误', () {
      expect(
        _validate(promoChannels: [_channel(requiresChannel: true)]),
        MSXPartnerApplyValidationError.channelAccountRequired,
      );
    });

    test('个人信息没有任何有效填写时报个人信息必填错误', () {
      expect(
        _validate(personalChannels: [_channel(enabled: false)]),
        MSXPartnerApplyValidationError.personalInfoRequired,
      );
      // 只填推广渠道不能替代个人信息
      expect(
        _validate(
          promoChannels: [_channel()],
          personalChannels: [_channel(enabled: false, account: '')],
        ),
        MSXPartnerApplyValidationError.personalInfoRequired,
      );
    });
  });

  group('MSXPartnerApplyRequest.toMap', () {
    test('输出接口约定的扁平字段，未填写渠道默认空字符串', () {
      const request = MSXPartnerApplyRequest(
        userId: '9527',
        email: 'a@b.com',
        name: 'Tester',
        partnerApplyType: '2',
      );

      expect(request.toMap(), {
        'userId': '9527',
        'email': 'a@b.com',
        'kycCountryId': null,
        'name': 'Tester',
        'partnerApplyType': '2',
        'twitterPromotionChannels': '',
        'youtubPromotionChannels': '',
        'telegramPromotionChannels': '',
        'othersPromotionChannels': '',
        'twitterPersonal': '',
        'youtubPersonal': '',
        'telegramPersonal': '',
        'mobile': '',
        'othersPersonal': '',
        'bdCode': '',
      });
    });

    test('透传国家 id、渠道值和 BD 邀请码，youtub 保持接口固有拼写', () {
      const request = MSXPartnerApplyRequest(
        userId: '9527',
        email: 'a@b.com',
        name: 'Tester',
        partnerApplyType: '2',
        kycCountryId: 86,
        youtubPersonal: '@tube',
        othersPersonal: 'Discord,id1',
        bdCode: 'BD01',
      );

      final map = request.toMap();
      expect(map['kycCountryId'], 86);
      expect(map['youtubPersonal'], '@tube');
      expect(map.containsKey('youtubePersonal'), isFalse);
      expect(map['othersPersonal'], 'Discord,id1');
      expect(map['bdCode'], 'BD01');
    });
  });
}
