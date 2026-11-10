
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 用户管理类
class MSXUserInfoCase {
  MSXUserInfoCase._internal();
  String? _riskToken;

  static final MSXUserInfoCase _instance = MSXUserInfoCase._internal();

  factory MSXUserInfoCase() => _instance;


  //用户信息
  MSXUserInfoModel? _userInfoCase;
  int _sessionGeneration = 0;

  int get sessionGeneration => _sessionGeneration;

  void invalidateSession() => _sessionGeneration++;

  MSXUserInfoModel? get getUserInfoCase {
    return _userInfoCase;
  }


  String? get riskToken => _riskToken;

  set setUserInfoCase(MSXUserInfoModel? data) {
    if (_userInfoCase?.userId != data?.userId ||
        _userInfoCase?.accountId != data?.accountId ||
        _hasLogin(_userInfoCase?.token) != _hasLogin(data?.token) ||
        (data?.userId == null && data?.accountId == null && _userInfoCase?.token != data?.token)) {
      invalidateSession();
    }
    _userInfoCase = data;
  }

  /// 仅更新当前账号的令牌，调用方须确认令牌属于该账号。
  /// 切换用户或子账号时，通过 [setUserInfoCase] 一并更新账号标识。
  set setUserAccessToken(String? token) {
    if (_userInfoCase != null && _userInfoCase?.token != token) {
      if (_hasLogin(_userInfoCase?.token) != _hasLogin(token) ||
          (_userInfoCase?.userId == null && _userInfoCase?.accountId == null)) {
        invalidateSession();
      }
      _userInfoCase?.token = token;
    }
  }

  bool _hasLogin(String? token) => token?.isNotEmpty == true;

  set setRiskToken(String? value) {
    _riskToken = value;
  }
}
