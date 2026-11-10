import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';

void main() {
  // 覆盖三方账户分流依据，缺失标记不能被解释为已有账户或已绑定。
  group('三方登录数据契约', () {
    test('缺失与 null 标记均回退 false', () {
      for (final json in <Map<String, dynamic>>[
        {},
        {'hasExists': null, 'hasBind': null, 'hasSetPwd': null},
      ]) {
        expect(MSXCheckThirdAccountData.fromMap(json).toMap(), {
          'hasExists': false,
          'hasBind': false,
          'hasSetPwd': false,
          'thirdEmail': null,
        });
      }
    });

    for (final exists in [false, true]) {
      for (final bound in [false, true]) {
        for (final password in [false, true]) {
          test('独立保留账户标记 $exists/$bound/$password', () {
            final json = <String, dynamic>{
              'hasExists': exists,
              'hasBind': bound,
              'hasSetPwd': password,
              'thirdEmail': 'fixture@example.invalid',
            };
            expect(MSXCheckThirdAccountData.fromMap(json).toMap(), json);
          });
        }
      }
    }

    test('拒绝把字符串布尔值静默当成账户状态', () {
      expect(() => MSXCheckThirdAccountData.fromMap({'hasBind': 'true'}),
          throwsA(isA<TypeError>()));
    });

    test('授权类型可序列化，缺失凭证保持 null', () {
      final dto = MSXThirdAuthDTO.fromMap({'authType': 'google'});
      expect(dto.toMap(), {'authType': 'google', 'idToken': null});
      expect(MSXThirdAuthDTO.fromMap({}).authType, '');
    });

    test('绑定项解析并完整序列化，缺失字段使用协议默认值', () {
      final json = <String, dynamic>{
        'id': 42,
        'authType': 'apple',
        'thirdEmail': 'fixture@example.invalid',
      };
      expect(MSXThirdAuthBindItem.fromMap(json).toMap(), json);
      expect(MSXThirdAuthBindItem.fromMap({}).toMap(), {
        'id': 0,
        'authType': '',
        'thirdEmail': '',
      });
    });

    test('登录、注册、绑定结果保留分流类型与检查结果', () {
      final dto = MSXThirdAuthDTO(authType: 'apple');
      final check = MSXCheckThirdAccountData.fromMap({'hasExists': true});
      for (final type in MSXThirdLoginType.values) {
        final result = MSXThirdLoginResult(
            type: type, thirdAuthDTO: dto, checkResult: check);
        expect(result.type, type);
        expect(result.thirdAuthDTO, same(dto));
        expect(result.checkResult, same(check));
      }
      expect(
          MSXThirdLoginResult(type: MSXThirdLoginType.login, thirdAuthDTO: dto)
              .checkResult,
          isNull);
    });
  });

  // 缓存只恢复已知登录方式；邮箱和子账户不要求存在国家信息。
  group('登录缓存', () {
    for (final type in MSXLoginType.values) {
      test('${type.value} 缓存往返保持用户名和登录方式', () {
        final cache = MSXLoginUserCache(
            loginType: type, userName: 'fixture@example.invalid');
        final restored = MSXLoginUserCache.fromJson(cache.toJson());
        expect(restored.loginType, type);
        expect(restored.userName, 'fixture@example.invalid');
        expect(restored.country, isNull);
        expect(restored.toJson(), cache.toJson());
      });
    }

    test('空缓存和未知登录方式不回退为任意已知方式', () {
      expect(MSXLoginUserCache.fromJson({}).toJson(), {
        'loginType': null,
        'userName': null,
        'country': null,
      });
      expect(MSXLoginUserCache.fromJson({'loginType': 'UNKNOWN'}).loginType,
          isNull);
    });

    test('手机登录缓存恢复国家区号', () {
      final cache = MSXLoginUserCache.fromJson({
        'loginType': 'MOBILE',
        'country': {'id': 7, 'code': '65', 'shortName': 'SG'},
      });
      expect(cache.country!.id, 7);
      expect(cache.country!.code, '65');
      expect(cache.toJson()['country']['shortName'], 'SG');
    });
  });

  test('IP 拦截结果保留 true、false 和未知状态', () {
    for (final flag in <bool?>[true, false, null]) {
      expect(
          MSXCheckCountryIpIsInterceptModel.fromMap({'isIntercept': flag})
              .isIntercept,
          flag);
    }
  });

  test('注册限制类型和关键字按接口保留，缺失保持 null', () {
    final model = MSXRegDisallowedModel.fromJson(
        {'type': 'EMAIL', 'keyword': 'example.invalid'});
    expect(model.type, 'EMAIL');
    expect(model.keyword, 'example.invalid');
    final empty = MSXRegDisallowedModel.fromJson({});
    expect(empty.type, isNull);
    expect(empty.keyword, isNull);
  });
}
