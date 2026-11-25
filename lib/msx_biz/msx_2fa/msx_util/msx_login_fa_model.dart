import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';

class MSXLoginFaModel {
  MSXCountry? country;
  MSXLoginType? loginType;
  String? loginUser;

  MSXLoginFaModel._createSingleton();

  static final MSXLoginFaModel _singleton =
  MSXLoginFaModel._createSingleton();

  factory MSXLoginFaModel() => _singleton;

  bool isSubAccountLogin(){
    return loginType == MSXLoginType.subAccount;
  }

  bool isMobile(){
    return loginType == MSXLoginType.mobile;
  }

  void setLoginFaModel(
      {MSXCountry? mCountry, MSXLoginType? mLoginType, String? mLoginUser}) {
      country = mCountry;
      loginType = mLoginType;
      loginUser = mLoginUser;
  }

  void clear() {
    country = null;
    loginType = null;
    loginUser = null;
  }
}
