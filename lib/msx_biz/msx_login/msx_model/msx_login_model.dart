import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';

class MSXLoginBy2FaModel {
  String? accessToken;

  /// 登录ip所属国家，CN为中国
  String? clientIpCountryCode;

  /// 创建密码需要得传参,用于创建密码时跳过登录
  String? setPwdId;

  MSXLoginBy2FaModel({
    this.accessToken,
    this.clientIpCountryCode,
    this.setPwdId,
  });

  MSXLoginBy2FaModel.fromMap(Map<String, dynamic> data) {
    accessToken = data['accessToken'];
    clientIpCountryCode = data['clientIpCountryCode'];
    setPwdId = data['setPwdId'];
  }
}

class MSXCheckCountryIpIsInterceptModel {
  bool? isIntercept;

  MSXCheckCountryIpIsInterceptModel({
    this.isIntercept,
  });

  MSXCheckCountryIpIsInterceptModel.fromMap(Map<String, dynamic> data) {
    isIntercept = data['isIntercept'];
  }
}

class MSXRegDisallowedModel {
  String? type;
  String? keyword;

  MSXRegDisallowedModel({this.type, this.keyword});

  MSXRegDisallowedModel.fromJson(Map<String, dynamic> data) {
    type = data['type'];
    keyword = data['keyword'];
  }
}

/// 三方授权信息模型
class MSXThirdAuthDTO {
  final String authType; // 授权类型，如 'google', 'apple', 等
  final String? idToken; // 三方授权返回的 ID Token

  MSXThirdAuthDTO({
    required this.authType,
    this.idToken,
  });

  factory MSXThirdAuthDTO.fromMap(Map<String, dynamic> data) {
    return MSXThirdAuthDTO(
      authType: data['authType'] ?? '',
      idToken: data['idToken'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authType': authType,
      'idToken': idToken,
    };
  }
}

/// 三方授权绑定项模型
class MSXThirdAuthBindItem {
  final int id;
  final String authType;
  final String thirdEmail;

  MSXThirdAuthBindItem({
    required this.id,
    required this.authType,
    required this.thirdEmail,
  });

  factory MSXThirdAuthBindItem.fromMap(Map<String, dynamic> data) {
    return MSXThirdAuthBindItem(
      id: data['id'] ?? 0,
      authType: data['authType'] ?? '',
      thirdEmail: data['thirdEmail'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'authType': authType,
      'thirdEmail': thirdEmail,
    };
  }
}

class MSXLoginUserCache {
  MSXLoginType? loginType;
  String? userName;
  MSXCountry? country;

  MSXLoginUserCache({this.loginType, this.userName, this.country});

  MSXLoginUserCache.fromJson(Map<String, dynamic> data) {
    loginType = MSXLoginType.fromString(data['loginType']);
    var countryJson = data['country'];
    if (countryJson != null) {
      country = MSXCountry.fromMap(countryJson);
    }
    userName = data['userName'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['loginType'] = loginType?.value;
    data['userName'] = userName;
    data['country'] = country?.toJson();
    return data;
  }
}


/// 三方登录类型枚举
enum MSXThirdLoginType {
  login,    // 登录
  register, // 注册
  connect,  // 绑定
}

/// 检查三方账户响应数据
class MSXCheckThirdAccountData {
  final bool hasExists;      // 账户是否存在
  final bool hasBind;        // 是否已绑定
  final bool hasSetPwd;      // 是否已设置密码
  final String? thirdEmail;  // 第三方邮箱

  MSXCheckThirdAccountData({
    required this.hasExists,
    required this.hasBind,
    required this.hasSetPwd,
    this.thirdEmail,
  });

  factory MSXCheckThirdAccountData.fromMap(Map<String, dynamic> data) {
    return MSXCheckThirdAccountData(
      hasExists: data['hasExists'] as bool? ?? false,
      hasBind: data['hasBind'] as bool? ?? false,
      hasSetPwd: data['hasSetPwd'] as bool? ?? false,
      thirdEmail: data['thirdEmail'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hasExists': hasExists,
      'hasBind': hasBind,
      'hasSetPwd': hasSetPwd,
      'thirdEmail': thirdEmail,
    };
  }
}


/// 三方登录结果
class MSXThirdLoginResult {
  final MSXThirdLoginType type;
  final MSXThirdAuthDTO thirdAuthDTO;
  final MSXCheckThirdAccountData? checkResult;

  MSXThirdLoginResult({
    required this.type,
    required this.thirdAuthDTO,
    this.checkResult,
  });
}
