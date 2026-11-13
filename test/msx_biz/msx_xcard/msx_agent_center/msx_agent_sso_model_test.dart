import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_model.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

const _validTicket = '0123456789abcdef0123456789ABCDEF';

void main() {
  group('MSXAgentSsoTicket.tryParse', () {
    test('合法响应解析出票据、有效期和落地路径', () {
      final ticket = MSXAgentSsoTicket.tryParse({
        'ticket': _validTicket,
        'expiresIn': 60,
        'redirect': '/pages/index/index',
      });
      expect(ticket, isNotNull);
      expect(ticket!.ticket, _validTicket);
      expect(ticket.expiresIn, 60);
      expect(ticket.redirect, '/pages/index/index');
    });

    test('有效期兼容数字字符串，边界 1 与 60 合法', () {
      expect(
          MSXAgentSsoTicket.tryParse({'ticket': _validTicket, 'expiresIn': '1'})
              ?.expiresIn,
          1);
      expect(
          MSXAgentSsoTicket.tryParse({'ticket': _validTicket, 'expiresIn': 60})
              ?.expiresIn,
          60);
    });

    test('有效期超出 1–60 或缺失时视为非法', () {
      for (final value in [0, 61, -1, null, 'abc', 1.5]) {
        expect(
          MSXAgentSsoTicket.tryParse(
              {'ticket': _validTicket, 'expiresIn': value}),
          isNull,
          reason: 'expiresIn=$value',
        );
      }
    });

    test('票据不是 32 位十六进制时视为非法', () {
      for (final value in [
        null,
        '',
        '0123456789abcdef',
        '${_validTicket}0',
        'g123456789abcdef0123456789abcdef',
        123,
      ]) {
        expect(
          MSXAgentSsoTicket.tryParse({'ticket': value, 'expiresIn': 60}),
          isNull,
          reason: 'ticket=$value',
        );
      }
    });

    test('data 不是对象时返回 null', () {
      expect(MSXAgentSsoTicket.tryParse(null), isNull);
      expect(MSXAgentSsoTicket.tryParse('ticket'), isNull);
    });

    test('落地路径不合法时只丢弃 redirect，票据仍可用', () {
      final ticket = MSXAgentSsoTicket.tryParse({
        'ticket': _validTicket,
        'expiresIn': 60,
        'redirect': 'https://evil.example.com',
      });
      expect(ticket, isNotNull);
      expect(ticket!.redirect, isNull);
    });
  });

  group('MSXAgentSsoTicket.sanitizeRedirect', () {
    test('允许站内相对路径', () {
      expect(MSXAgentSsoTicket.sanitizeRedirect('/pages/index/index'),
          '/pages/index/index');
      expect(MSXAgentSsoTicket.sanitizeRedirect('/'), '/');
    });

    test('拒绝外部地址、协议相对路径、反斜杠、查询串和占位符', () {
      for (final value in [
        'https://evil.example.com/pages',
        '//evil.example.com',
        'pages/index',
        '/pages\\index',
        '/pages?x=1',
        '/pages#x',
        '/pages/__token__',
        '/pages/\n',
        '',
        null,
        1,
      ]) {
        expect(MSXAgentSsoTicket.sanitizeRedirect(value), isNull,
            reason: 'redirect=$value');
      }
    });
  });

  group('MSXUserInfoModel.xcardAgentStatus', () {
    test('解析整数与数字字符串状态', () {
      expect(
          MSXUserInfoModel.fromJson({'xcardAgentStatus': 1}).xcardAgentStatus,
          1);
      expect(
          MSXUserInfoModel.fromJson({'xcardAgentStatus': '2'}).xcardAgentStatus,
          2);
    });

    test('缺失或非法值为 null，不视为有资格', () {
      for (final json in [
        <String, dynamic>{},
        {'xcardAgentStatus': null},
        {'xcardAgentStatus': 'abc'},
        {'xcardAgentStatus': true},
      ]) {
        final model = MSXUserInfoModel.fromJson(json);
        expect(model.xcardAgentStatus, isNull, reason: '$json');
        expect(model.hasXcardAgentQualification, isFalse);
      }
    });

    test('仅状态 1 为有效资格', () {
      expect(MSXUserInfoModel(xcardAgentStatus: 1).hasXcardAgentQualification,
          isTrue);
      expect(MSXUserInfoModel(xcardAgentStatus: 0).hasXcardAgentQualification,
          isFalse);
      expect(MSXUserInfoModel(xcardAgentStatus: 2).hasXcardAgentQualification,
          isFalse);
    });

    test('缓存序列化后保留状态', () {
      final json = MSXUserInfoModel(xcardAgentStatus: 1).toJson();
      expect(json['xcardAgentStatus'], 1);
      expect(MSXUserInfoModel.fromJson(json).xcardAgentStatus, 1);
    });
  });
}
