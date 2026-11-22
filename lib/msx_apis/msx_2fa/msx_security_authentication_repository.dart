import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';

class MSXSecurityAuthenticationRepository {
  final String loginPath = '/ex/uaa/authorize';
  final String userPath = '/user/user/fa';


  /// 验证项输入完成进行验证
  String get _getFaResultV2 => '$userPath/getFaResultV2';

  ///获取邮箱，谷歌验证器，手机，通行密钥的启用状态
  String get _getFaEnableStatus => '/ex/user/user/fa';
}

extension MSXSecurityAuthenticationRequest on MSXSecurityAuthenticationRepository {

  ///2fa新流程验证
  Future<MSXFaAuthItemsModel?> getFaResultV2(
      String? faCheckId, String? faBizType) async {
    Map<String, dynamic> parameters;
    if (faCheckId.isNotNullOrEmpty) {
      parameters = {
        "faCheckId": faCheckId,
        "faBizType": faBizType,
      };
    } else {
      parameters = {
        "faBizType": faBizType,
      };
    }
    final response =
        await MSXRequest().get(path: _getFaResultV2, queryParameters: parameters);
    return response == null ? null : MSXFaAuthItemsModel.fromMap(response);
  }

  ///获取邮箱，谷歌验证器，手机，通行密钥的启用状态
  Future<List<MSXFaEnableStatus>?> getFaEnableStatus() async {
    final resultJson = await MSXRequest().get(path: _getFaEnableStatus);
    if(resultJson is List){
      return resultJson.map((e) => MSXFaEnableStatus.fromJson(e)).toList();
    }
    return null;
  }
}
