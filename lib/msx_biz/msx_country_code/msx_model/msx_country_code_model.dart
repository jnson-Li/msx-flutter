import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';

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

  /// 本地国旗静态图片资源路径，若本地无对应国家则返回 null
  String? get localFlagAssetPath =>
      MSXCountryFlagHelper.getLocalFlagAsset(shortName);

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
    String? name,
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
  }) : name = formatCountryName(name, shortName: shortName ?? shortNameAlph3, code: code);

  /// 规范化国家名称展示
  /// 业务规则：实名认证与国家选择列表中，中文语境下澳门统一前置加上“中国”，规范显示为“中国澳门”；
  /// 英文或非中文语境下若为 Macao/Macau，对齐“Hong Kong, China”与“Taiwan, China”显示为“Macao, China”。
  static String? formatCountryName(
    String? name, {
    String? shortName,
    String? code,
  }) {
    final normalizedShort = shortName?.trim().toUpperCase();
    final normalizedCode = code?.trim();

    // 识别是否为澳门（通过国家两字/三字编码、区号或名称判断）
    final isMacau = normalizedShort == 'MO' ||
        normalizedShort == 'MAC' ||
        normalizedCode == '853' ||
        normalizedCode == '+853' ||
        name == '澳门' ||
        name == '澳門' ||
        name == 'Macao' ||
        name == 'Macau';

    if (isMacau) {
      if (MSXAppInfoManager().languageIsChinese()) {
        // 繁体中文环境：已带有“中國”则保持，若是“澳門”则加上“中國”前缀
        if (MSXAppInfoManager().appInfo?.lang == 'zh_TW' || name == '澳門') {
          return (name != null && name.startsWith('中國')) ? name : '中國澳門';
        }
        // 简体中文及其他中文环境：统一显示为“中国澳门”
        return (name != null && (name.startsWith('中国') || name.startsWith('中國')))
            ? name
            : '中国澳门';
      } else {
        // 英文/多语言环境：对齐已有的 Hong Kong, China 与 Taiwan, China
        if (name == null || name.isEmpty || name == 'Macao' || name == 'Macau') {
          return 'Macao, China';
        }
      }
    }
    return name;
  }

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
    shortNameAlph3 = data['shortNameAlph3'];
    final list = data['providerIdType'];
    if (list is List) {
      providerIdType = list
          .mapNotNull((element) => element is int ? element : null)
          .toList();
    }
    jcId = data['jcId'];
    isKyc = data['isKyc'];

    // 针对特殊行政区进行名称格式化，确保中文环境下统一显示为“中国澳门”
    name = formatCountryName(name, shortName: shortName ?? shortNameAlph3, code: code);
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
