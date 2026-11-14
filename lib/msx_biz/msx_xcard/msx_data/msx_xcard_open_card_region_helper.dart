import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_iso_regions_data.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_iso_regions_locales_asia.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_iso_regions_locales_global.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';

/// 开卡国家/地区与手机区号选项模型
class MSXXCardCountryOption {
  final String code;
  final String standardCode;
  final String nameZh;
  final String nameZhTw;
  final String nameEn;
  final String areaCode;

  const MSXXCardCountryOption({
    required this.code,
    required this.standardCode,
    required this.nameZh,
    String? nameZhTw,
    required this.nameEn,
    required this.areaCode,
  }) : nameZhTw = nameZhTw ?? nameZh;

  /// 根据当前是否为中文环境返回展示名称
  String displayName({required bool isZh}) => isZh ? nameZh : nameEn;

  /// 根据完整语言编码返回本地化国家/地区名称（对齐 Web `Intl.DisplayNames` 覆盖全部 11 种应用语言）
  String displayNameForLanguage(String langCode) {
    final canonicalLang = MSXXCardOpenCardStrings.normalizeLanguageTag(langCode);
    if (canonicalLang == 'zh_TW') {
      return nameZhTw;
    }
    if (canonicalLang == 'zh') {
      return nameZh;
    }
    if (canonicalLang.isEmpty || canonicalLang == 'en') {
      return nameEn;
    }
    final upperCode = code.trim().toUpperCase();
    final asiaMatch =
        MSXXCardIsoRegionsLocalesAsia.namesByIso2[upperCode]?.byLanguage(
      canonicalLang,
    );
    if (asiaMatch != null && asiaMatch.isNotEmpty) {
      return asiaMatch;
    }
    final globalMatch =
        MSXXCardIsoRegionsLocalesGlobal.namesByIso2[upperCode]?.byLanguage(
      canonicalLang,
    );
    if (globalMatch != null && globalMatch.isNotEmpty) {
      return globalMatch;
    }
    return nameEn;
  }

  /// 判断国家/地区选项是否匹配搜索关键词（覆盖全部 11 种语言名称、ISO 二字码及带/不带 `+` 的国际区号）
  bool matchesSearchKeyword(String rawKeyword) {
    final kw = rawKeyword.trim().toLowerCase().replaceAll('\u0307', '');
    if (kw.isEmpty) return true;
    if (nameZh.toLowerCase().contains(kw) ||
        nameZhTw.toLowerCase().contains(kw) ||
        nameEn.toLowerCase().contains(kw) ||
        code.toLowerCase().contains(kw)) {
      return true;
    }
    if (areaCode.isNotEmpty) {
      final lowerArea = areaCode.toLowerCase();
      if (lowerArea.contains(kw) || '+$lowerArea'.contains(kw)) {
        return true;
      }
    }
    final upperCode = code.trim().toUpperCase();
    if (MSXXCardIsoRegionsLocalesAsia.namesByIso2[upperCode]
            ?.matchesLowerKeyword(kw) ==
        true) {
      return true;
    }
    if (MSXXCardIsoRegionsLocalesGlobal.namesByIso2[upperCode]
            ?.matchesLowerKeyword(kw) ==
        true) {
      return true;
    }
    return false;
  }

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

  /// 供 `MSXCountryFlagWidget` 解析本地静态国旗的规范二字码（历史/属地保留码映射至现行主权或标准二字码）
  String get flagShortName =>
      MSXXCardOpenCardRegionHelper.resolveFlagShortName(code);

  /// 对齐 Web 端 `flagcdn.com` 的远程国旗兜底地址（本地未内置 PNG 如 XK/YT/CU 时按需加载）
  String? get flagFallbackUrl =>
      MSXXCardOpenCardRegionHelper.resolveFlagFallbackUrl(code);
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

/// XCard B2C 开卡国籍、红区规则与州省城市级联解析工具
///
/// 严格对齐 Web 端 `src/view/xcard/open-card/index.jsx` 与 `DocumentTypeSheet.jsx`：
/// - `RED_MARKET_CODES` 17 国列表（需额外上传 POA 住址证明与签发日期，不含 `HK`）
/// - 香港籍（`HK`）开放 `PASSPORT` / `GOVERNMENT_ISSUED_ID_CARD` / `DLN` / `HK_HKID`，其他国籍开放前三项
/// - `countryCodesInTowns` / `statesForCountry` / `resolveTownState` / `cityOptionsForState`
class MSXXCardOpenCardRegionHelper {
  /// 红区国家/地区集合（严格对齐 Web `RED_MARKET_CODES`，需额外上传 POA 住址证明与签发日期）
  static const Set<String> redMarketCountries = <String>{
    'BD',
    'BY',
    'CN',
    'CU',
    'IN',
    'ID',
    'IR',
    'IQ',
    'KP',
    'MA',
    'NP',
    'RU',
    'LK',
    'SY',
    'TR',
    'UA',
    'US',
  };

  /// 判断国籍或居住国家/地区是否命中红区规则
  static bool isRedMarket(String? countryCode) {
    if (countryCode == null || countryCode.trim().isEmpty) return false;
    return redMarketCountries.contains(countryCode.trim().toUpperCase());
  }

  /// 根据国籍代码返回可选证件类型列表（对齐 Web `DOCUMENT_TYPES`：仅中国香港籍额外开放 `HK_HKID`）
  static List<String> documentTypesForNationality(String? nationalityCode) {
    final normalized = (nationalityCode ?? '').trim().toUpperCase();
    if (normalized == 'HK') {
      return const <String>[
        'PASSPORT',
        'GOVERNMENT_ISSUED_ID_CARD',
        'DLN',
        'HK_HKID',
      ];
    }
    return const <String>[
      'PASSPORT',
      'GOVERNMENT_ISSUED_ID_CARD',
      'DLN',
    ];
  }

  static final RegExp _iso2Pattern = RegExp(r'^[A-Z]{2}$');

  /// ISO 历史过渡码与例外保留属地码到现行规范二字国旗代码的映射（使本地 PNG 与 `flagcdn.com` 均能命中有效旗帜）
  static const Map<String, String> _flagCanonicalCodeAliases = <String, String>{
    'AN': 'CW', // 前荷属安的列斯 / 库拉索 -> CW
    'BU': 'MM', // 缅甸旧码 -> MM
    'CP': 'FR', // 克利珀顿岛 -> FR
    'CQ': 'GG', // 萨克岛 -> GG
    'CS': 'RS', // 塞黑旧码 / 塞尔维亚 -> RS
    'DD': 'DE', // 东德旧码 / 德国 -> DE
    'DG': 'IO', // 迪戈加西亚岛 -> IO
    'DY': 'BJ', // 达荷美旧码 / 贝宁 -> BJ
    'EA': 'ES', // 休达及梅利利亚 -> ES
    'FX': 'FR', // 法国本土保留码 -> FR
    'HV': 'BF', // 上沃尔特旧码 / 布基纳法索 -> BF
    'IC': 'ES', // 加纳利群岛 -> ES
    'NH': 'VU', // 新赫布里底旧码 / 瓦努阿图 -> VU
    'RH': 'ZW', // 罗得西亚旧码 / 津巴布韦 -> ZW
    'SU': 'RU', // 苏联旧码 / 俄罗斯 -> RU
    'TA': 'SH', // 特里斯坦-达库尼亚群岛 -> SH
    'TP': 'TL', // 东帝汶旧码 -> TL
    'UK': 'GB', // 英国例外保留码 -> GB
    'VD': 'VN', // 北越旧码 / 越南 -> VN
    'YD': 'YE', // 南也门旧码 / 也门 -> YE
  };

  /// 解析用于国旗图标检索的规范大写二字码（不改变业务提交原始 `code`）
  static String resolveFlagShortName(String? countryCode) {
    final normalized = (countryCode ?? '').trim().toUpperCase();
    if (normalized.isEmpty) return '';
    return _flagCanonicalCodeAliases[normalized] ?? normalized;
  }

  /// 对齐 Web 端 `CountrySelectSheet.jsx` 与 `open-card/index.jsx` 生成 `flagcdn.com` 远程兜底国旗 URL；
  /// 仅对已知 ISO 国家/地区生成有效二字码地址，非法或私有合成代码（如 `ZZ`）返回 `null` 避免无效请求
  static String? resolveFlagFallbackUrl(String? countryCode) {
    final rawUpper = (countryCode ?? '').trim().toUpperCase();
    if (!_iso2Pattern.hasMatch(rawUpper)) return null;
    final canonical = _flagCanonicalCodeAliases[rawUpper] ?? rawUpper;
    if (!_iso2Pattern.hasMatch(canonical)) return null;
    if (!MSXXCardIsoRegionsData.regionsByIso2.containsKey(rawUpper) &&
        !MSXXCardIsoRegionsData.regionsByIso2.containsKey(canonical)) {
      return null;
    }
    return 'https://flagcdn.com/w40/${canonical.toLowerCase()}.png';
  }

  /// 根据单个 ISO 二字码解析完整多语言名称与区号配置（优先全量 ISO 表，兼容 KYC 表，未知代码兜底原值）
  static MSXXCardCountryOption _resolveSingleIso2(String iso2) {
    final record = MSXXCardIsoRegionsData.regionsByIso2[iso2];
    if (record != null) {
      return MSXXCardCountryOption(
        code: record.code,
        standardCode: record.standardCode,
        nameZh: record.nameZh,
        nameZhTw: record.nameZhTw,
        nameEn: record.nameEn,
        areaCode: record.areaCode,
      );
    }
    for (final item in MSXKYCOptionsData.countryList) {
      final code = (item['code'] ?? '').trim().toUpperCase();
      if (code == iso2) {
        final zh = (item['nameZh'] ?? iso2).trim();
        return MSXXCardCountryOption(
          code: iso2,
          standardCode: (item['standardCode'] ?? iso2).trim().toUpperCase(),
          nameZh: zh,
          nameZhTw: zh,
          nameEn: (item['nameEn'] ?? iso2).trim(),
          areaCode: (item['dialCode'] ?? '').trim(),
        );
      }
    }
    return MSXXCardCountryOption(
      code: iso2,
      standardCode: iso2,
      nameZh: iso2,
      nameZhTw: iso2,
      nameEn: iso2,
      areaCode: '',
    );
  }

  /// 构建国家/区号列表（对齐 Web `Intl.DisplayNames` 全量映射与 `tel-phone.js` 默认顺序）；
  /// 若传入非空 `allowedIso2Codes` 则严格按白名单顺序保留并映射完整中英文名称与区号
  static List<MSXXCardCountryOption> buildCountryOptions({
    Iterable<String>? allowedIso2Codes,
    bool onlyWithAreaCode = false,
  }) {
    final normalizedAllowed = allowedIso2Codes
        ?.map((e) => e.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);

    final targetCodes =
        (normalizedAllowed == null || normalizedAllowed.isEmpty)
            ? MSXXCardIsoRegionsData.webTelPhoneOrder
            : normalizedAllowed;

    final result = <MSXXCardCountryOption>[];
    final seen = <String>{};
    for (final iso2 in targetCodes) {
      if (!seen.add(iso2)) continue;
      final option = _resolveSingleIso2(iso2);
      if (onlyWithAreaCode && option.areaCode.isEmpty) {
        continue;
      }
      result.add(option);
    }
    return result;
  }

  /// 根据两位国家码查找单个国家配置
  static MSXXCardCountryOption? findCountryByCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase();
    if (normalized.isEmpty) return null;
    return _resolveSingleIso2(normalized);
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

  /// 从 `region-options` 递归提取所有去重后的居住国家/地区合法两位 ISO 码（对齐 Web `countryCodesInTowns`）
  static List<String> countryCodesInTowns(dynamic rawTowns) {
    final towns = decorateTownOptions(rawTowns);
    final codes = <String>[];
    final seen = <String>{};
    void walk(List<MSXXCardTownOption> items) {
      for (final item in items) {
        final code = item.country.trim().toUpperCase();
        if (_iso2Pattern.hasMatch(code) && seen.add(code)) {
          codes.add(code);
        }
        if (item.children.isNotEmpty) {
          walk(item.children);
        }
      }
    }

    walk(towns);
    return codes;
  }

  /// 获取指定居住国家/地区下的一级州/省列表（对齐 Web `statesForCountry`：优先 `parentCode == '0'`，无顶级节点时回退含子节点的项）
  static List<MSXXCardTownOption> statesForCountry(
    dynamic rawTowns,
    String? countryCode,
  ) {
    final target = (countryCode ?? '').trim().toUpperCase();
    if (target.isEmpty) return const <MSXXCardTownOption>[];
    final towns = decorateTownOptions(rawTowns);
    final scoped = towns
        .where((item) => item.country == target && item.name.isNotEmpty)
        .toList(growable: false);
    final top = scoped
        .where((item) => item.parentCode.isEmpty || item.parentCode == '0')
        .toList(growable: false);
    if (top.isNotEmpty) return top;
    return scoped
        .where((item) => item.children.isNotEmpty)
        .toList(growable: false);
  }

  /// 根据州/省的 code 或 name（忽略大小写）匹配对应的一级节点
  static MSXXCardTownOption? resolveTownState(
    List<MSXXCardTownOption> stateOptions,
    String? stateCodeOrName, {
    String? preferredCode,
  }) {
    final target = (stateCodeOrName ?? '').trim();
    if (target.isEmpty) return null;
    final targetLower = target.toLowerCase();
    final pref = (preferredCode ?? '').trim();
    if (pref.isNotEmpty) {
      for (final item in stateOptions) {
        if (item.code == pref &&
            (item.code.toLowerCase() == targetLower ||
                item.name.toLowerCase() == targetLower)) {
          return item;
        }
      }
    }
    for (final item in stateOptions) {
      if (item.code == target) {
        return item;
      }
    }
    final nameMatches = stateOptions
        .where((item) => item.name.toLowerCase() == targetLower)
        .toList(growable: false);
    if (nameMatches.length == 1) {
      return nameMatches.first;
    }
    return null;
  }

  /// 获取当前选中州/省下属的城市选项列表（对齐 Web `cityOptionsForState`：去重，无下级城市时回退州/省自身名称）
  static List<MSXXCardTownOption> cityOptionsForState(
    List<MSXXCardTownOption> stateOptions,
    String? stateCodeOrName,
  ) {
    final matchedState = resolveTownState(stateOptions, stateCodeOrName);
    if (matchedState == null) return const <MSXXCardTownOption>[];
    final validChildren = matchedState.children
        .where((item) => item.name.isNotEmpty)
        .toList(growable: false);
    if (validChildren.isEmpty) {
      if (matchedState.name.isEmpty) return const <MSXXCardTownOption>[];
      return <MSXXCardTownOption>[
        MSXXCardTownOption(
          code: '${matchedState.code}::self',
          name: matchedState.name,
          country: matchedState.country,
          parentCode: matchedState.code,
        ),
      ];
    }
    final seenCodes = <String>{};
    final deduped = <MSXXCardTownOption>[];
    for (final child in validChildren) {
      final key = child.code.isNotEmpty ? child.code : child.name;
      if (seenCodes.add(key)) {
        deduped.add(child);
      }
    }
    return deduped;
  }
}
