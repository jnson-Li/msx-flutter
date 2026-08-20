import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:lpinyin/lpinyin.dart';

/// 国家信息 model
class MSXCountryInfoModel {
  /// 默认国家 id
  int? defaultCountryId;

  /// ip 对应的国家 id
  int? ipCountryId;

  /// ip 对应的国家 code
  String? ipCountryCode;

  /// 国家列表
  List<MSXCountry>? countryList;

  MSXCountryInfoModel({
    this.defaultCountryId,
    this.ipCountryId,
    this.ipCountryCode,
    this.countryList,
  });

  MSXCountryInfoModel.fromMap(Map<String, dynamic> data) {
    defaultCountryId = data['defaultCountryId'];
    ipCountryId = data['ipCountryId'];
    ipCountryCode = data['ipCountryCode'];
    final list = data['countryList'];
    if (list is List) {
      countryList = list.map((e) => MSXCountry.fromMap(e)).toList();
    }
  }

  /// 默认国家
  MSXCountry? get defaultCountry {
    return countryList?.firstOrNullWhere(
        (element) => element.id != null && element.id == defaultCountryId);
  }

  /// ip 对应国家
  MSXCountry? get ipCountry {
    return countryList?.firstOrNullWhere(
        (element) => element.id != null && element.id == ipCountryId);
  }
}

/// 国家
class MSXCountry {
  /// id
  int? id;

  /// 国家名
  String? name;

  /// 当地语言国家名
  String? des;

  /// 电话区位码
  String? code;

  /// 英文简写
  String? shortName;

  /// 国旗图标
  String? nationalFlagIcon;

  /// 是否开放注册 [1:是 0:否]
  int? isOpenRegister;

  // kyc
  /// 供应商，jumio国家简写
  String? providerCode;
  ///Alph3国家 目前用在jucard申请
  String? shortNameAlph3;

  /// 支持的证件类型：1，2，3 逗号隔开
  List<int>? providerIdType;

  /// jc配置的国家ID
  int? jcId;

  /// 是否kyc查询出来
  int? isKyc;

  MSXCountry({
    this.id,
    this.name,
    this.des,
    this.code,
    this.shortName,
    this.nationalFlagIcon,
    this.isOpenRegister,
    this.providerCode,
    this.shortNameAlph3,
    this.providerIdType,
    this.jcId,
    this.isKyc,
  });

  MSXCountry.fromMap(Map<String, dynamic> data) {
    id = data['id'];
    if (MSXAppInfoManager().languageIsChinese()) {
      name = data['name'];
    } else {
      name = data['nameEn'];
    }
    des = data['des'];
    code = data['code'];
    shortName = data['shortName'];
    nationalFlagIcon = data['nationalFlagIcon'];
    isOpenRegister = data['isOpenRegister'];

    providerCode = data['providerCode'];
    shortNameAlph3=data['shortNameAlph3'];
    final list = data['providerIdType'];
    if (list is List) {
      providerIdType = list
          .mapNotNull((element) => element is int ? element : null)
          .toList();
    }
    jcId = data['jcId'];
    isKyc = data['isKyc'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    if (MSXAppInfoManager().languageIsChinese()) {
      data['name'] = name;
    } else {
      data['nameEn'] = name;
    }
    data['des'] = des;
    data['code'] = code;
    data['shortName'] = shortName;
    data['nationalFlagIcon'] = nationalFlagIcon;
    data['isOpenRegister'] = isOpenRegister;
    data['providerCode'] = providerCode;
    data['shortNameAlph3']=shortNameAlph3;
    data['providerIdType'] = providerIdType?.map((v) => v.toString()).toList();
    data['jcId'] = jcId;
    data['isKyc'] = isKyc;
    return data;
  }
}

/// 国家分组 model
class MSXCountryModel {
  String section;
  List<MSXCountrySortModel> countries;

  MSXCountryModel({
    required this.section,
    required this.countries,
  });
}

/// 国家排序 model
class MSXCountrySortModel {
  String? firstKey;
  String? sortKey;
  MSXCountry? data;

  MSXCountrySortModel.fromCountry(MSXCountry model) {
    final name = model.name;
    if (MSXAppInfoManager().languageIsChinese() && name != null) {
      sortKey =
          PinyinHelper.getPinyin(name).replaceAll(RegExp(r'\s+\b|\b\s'), '');
    } else {
      sortKey = name;
    }
    firstKey = sortKey?[0].toUpperCase();
    data = model;
  }
}
