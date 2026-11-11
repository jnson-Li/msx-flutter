import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';

/// 开卡国家/地区与手机区号选项模型
class MSXXCardCountryOption {
  final String code;
  final String standardCode;
  final String nameZh;
  final String nameEn;
  final String areaCode;

  const MSXXCardCountryOption({
    required this.code,
    required this.standardCode,
    required this.nameZh,
    required this.nameEn,
    required this.areaCode,
  });

  /// 根据当前是否为中文环境返回展示名称
  String displayName({required bool isZh}) => isZh ? nameZh : nameEn;

  /// 将两位 ISO 国家码转换为国旗 Emoji（如 HK -> 🇭🇰）
  String get flagEmoji {
    final upper = code.trim().toUpperCase();
    if (upper.length != 2) return '🌐';
    final first = upper.codeUnitAt(0);
    final second = upper.codeUnitAt(1);
    if (first < 65 || first > 90 || second < 65 || second > 90) {
      return '🌐';
    }
    return String.fromCharCodes([0x1F1E6 + first - 65, 0x1F1E6 + second - 65]);
  }
}

/// 开卡州/省与下属城市级联节点模型（对齐 Web 端 `region-options` 响应）
class MSXXCardTownOption {
  final String code;
  final String name;
  final String country;
  final String parentCode;
  final List<MSXXCardTownOption> children;

  const MSXXCardTownOption({
    required this.code,
    required this.name,
    required this.country,
    required this.parentCode,
    this.children = const <MSXXCardTownOption>[],
  });

  factory MSXXCardTownOption.fromMap(Map<dynamic, dynamic> raw) {
    final rawChildren = raw['children'];
    final parsedChildren = rawChildren is List
        ? rawChildren
            .whereType<Map>()
            .map(MSXXCardTownOption.fromMap)
            .toList(growable: false)
        : const <MSXXCardTownOption>[];
    return MSXXCardTownOption(
      code: (raw['code'] ?? '').toString().trim(),
      name: (raw['name'] ?? '').toString().trim(),
      country: (raw['country'] ?? '').toString().trim().toUpperCase(),
      parentCode: (raw['parentCode'] ?? '0').toString().trim(),
      children: parsedChildren,
    );
  }
}

/// XCard B2C 开卡国籍、居住地红区规则与州省城市级联解析工具
///
/// 严格对齐 Web 端 `src/view/xcard/open-card/index.jsx`：
/// - `RED_MARKET_COUNTRIES = new Set(['HK'])`
/// - 香港籍开放 `HK_HKID`，其他国籍开放 `PASSPORT` / `ID_CARD`
/// - `countryCodesInTowns` / `statesForCountry` / `resolveTownState` / `cityOptionsForState`
class MSXXCardOpenCardRegionHelper {
  /// 红区国家/地区集合（需额外上传 POA 住址证明与签发日期）
  static const Set<String> redMarketCountries = {'HK'};

  /// 判断国籍或居住国家/地区是否命中红区规则
  static bool isRedMarket(String? countryCode) {
    if (countryCode == null || countryCode.trim().isEmpty) return false;
    return redMarketCountries.contains(countryCode.trim().toUpperCase());
  }

  /// 根据国籍代码返回可选证件类型列表（仅中国香港籍支持 HK_HKID）
  static List<String> documentTypesForNationality(String? nationalityCode) {
    final normalized = (nationalityCode ?? '').trim().toUpperCase();
    if (normalized == 'HK') {
      return const <String>['PASSPORT', 'ID_CARD', 'HK_HKID'];
    }
    return const <String>['PASSPORT', 'ID_CARD'];
  }

  /// 构建国家/区号列表；若传入 `allowedIso2Codes` 则仅保留白名单内的国家码
  static List<MSXXCardCountryOption> buildCountryOptions({
    Iterable<String>? allowedIso2Codes,
  }) {
    final baseMap = <String, MSXXCardCountryOption>{};
    for (final item in MSXKYCOptionsData.countryList) {
      final code = (item['code'] ?? '').trim().toUpperCase();
      if (code.isEmpty) continue;
      baseMap[code] = MSXXCardCountryOption(
        code: code,
        standardCode: (item['standardCode'] ?? code).trim().toUpperCase(),
        nameZh: (item['nameZh'] ?? code).trim(),
        nameEn: (item['nameEn'] ?? code).trim(),
        areaCode: (item['dialCode'] ?? '').trim(),
      );
    }

    if (allowedIso2Codes == null) {
      return baseMap.values.toList(growable: false);
    }

    final normalizedAllowed = allowedIso2Codes
        .map((e) => e.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    if (normalizedAllowed.isEmpty) {
      return baseMap.values.toList(growable: false);
    }

    final result = <MSXXCardCountryOption>[];
    final seen = <String>{};
    for (final iso2 in normalizedAllowed) {
      if (!seen.add(iso2)) continue;
      final existing = baseMap[iso2];
      if (existing != null) {
        result.add(existing);
      } else {
        result.add(
          MSXXCardCountryOption(
            code: iso2,
            standardCode: iso2,
            nameZh: iso2,
            nameEn: iso2,
            areaCode: '',
          ),
        );
      }
    }
    return result;
  }

  /// 根据两位国家码查找单个国家配置
  static MSXXCardCountryOption? findCountryByCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase();
    if (normalized.isEmpty) return null;
    for (final opt in buildCountryOptions()) {
      if (opt.code == normalized) return opt;
    }
    return MSXXCardCountryOption(
      code: normalized,
      standardCode: normalized,
      nameZh: normalized,
      nameEn: normalized,
      areaCode: '',
    );
  }

  /// 将后端 `region-options` 原始列表解析为强类型树结构
  static List<MSXXCardTownOption> decorateTownOptions(dynamic rawTowns) {
    if (rawTowns is! List) return const <MSXXCardTownOption>[];
    return rawTowns
        .whereType<Map>()
        .map(MSXXCardTownOption.fromMap)
        .where((e) => e.code.isNotEmpty || e.name.isNotEmpty)
        .toList(growable: false);
  }

  /// 从 `region-options` 提取所有去重后的居住国家/地区二字码
  static List<String> countryCodesInTowns(dynamic rawTowns) {
    final towns = decorateTownOptions(rawTowns);
    final codes = <String>[];
    final seen = <String>{};
    for (final item in towns) {
      if (item.country.isNotEmpty && seen.add(item.country)) {
        codes.add(item.country);
      }
    }
    return codes;
  }

  /// 获取指定居住国家/地区下的一级州/省列表（parentCode == '0' 或空）
  static List<MSXXCardTownOption> statesForCountry(
    dynamic rawTowns,
    String? countryCode,
  ) {
    final target = (countryCode ?? '').trim().toUpperCase();
    if (target.isEmpty) return const <MSXXCardTownOption>[];
    final towns = decorateTownOptions(rawTowns);
    return towns
        .where(
          (item) =>
              item.country == target &&
              (item.parentCode.isEmpty || item.parentCode == '0'),
        )
        .toList(growable: false);
  }

  /// 根据州/省的 code 或 name 匹配对应的一级节点
  static MSXXCardTownOption? resolveTownState(
    List<MSXXCardTownOption> stateOptions,
    String? stateCodeOrName,
  ) {
    final target = (stateCodeOrName ?? '').trim();
    if (target.isEmpty) return null;
    for (final item in stateOptions) {
      if (item.code == target || item.name == target) {
        return item;
      }
    }
    return null;
  }

  /// 获取当前选中州/省下属的城市选项列表
  static List<MSXXCardTownOption> cityOptionsForState(
    List<MSXXCardTownOption> stateOptions,
    String? stateCodeOrName,
  ) {
    final matchedState = resolveTownState(stateOptions, stateCodeOrName);
    return matchedState?.children ?? const <MSXXCardTownOption>[];
  }
}
