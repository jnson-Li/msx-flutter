
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 用户管理类
class MSXUserInfoCase {
  MSXUserInfoCase._internal();
  String? _riskToken;

  static final MSXUserInfoCase _instance = MSXUserInfoCase._internal();

  factory MSXUserInfoCase() => _instance;


  //用户信息
  MSXUserInfoModel? _userInfoCase;

  MSXUserInfoModel? get getUserInfoCase {
    return _userInfoCase;
  }


  String? get riskToken => _riskToken;

  set setUserInfoCase(MSXUserInfoModel? data) {
    _userInfoCase = data;
  }

  set setUserAccessToken(String? token) {
    _userInfoCase?.token = token;
  }

  set setRiskToken(String? value) {
    _riskToken = value;
  }
}
