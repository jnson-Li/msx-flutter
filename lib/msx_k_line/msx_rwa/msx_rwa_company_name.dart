/// RWA 交易对上的公司名。中文、繁体展示用 `company_name_zh`，其他语言用 `company_name_en`。
/// `company_name` 和 `lang_company_name` 只给搜索匹配，不改行情副标题。
class MSXRwaCompanyNames {
  const MSXRwaCompanyNames({this.zh, this.en, this.name, this.langName});

  final String? zh;
  final String? en;

  /// `company_name`。现货和合约搜索都会匹配。
  final String? name;

  /// `lang_company_name`。只有现货搜索匹配。
  final String? langName;

  /// 优先读 `ext_info`，没有再读交易对对象上的同名字段。
  /// 现货来自 `/public/symbol`，合约来自 `/public/symbol/list`。
  factory MSXRwaCompanyNames.fromSymbolJson(Map<dynamic, dynamic> json) {
    final ext = json['ext_info'];
    final extJson = ext is Map ? ext : null;
    return MSXRwaCompanyNames(
      zh: _firstText(extJson?['company_name_zh'], json['company_name_zh']),
      en: _firstText(extJson?['company_name_en'], json['company_name_en']),
      name: _firstText(extJson?['company_name'], json['company_name']),
      langName:
          _firstText(extJson?['lang_company_name'], json['lang_company_name']),
    );
  }
}

/// 中文、繁体取中文文案，其他语言取英文文案。选中的字段为空时不改用另一种语言。
String? msxRwaLocalizedText({
  required bool chinese,
  String? zh,
  String? en,
}) {
  final text = (chinese ? zh : en)?.trim() ?? '';
  if (text.isEmpty) {
    return null;
  }
  return text;
}

/// 详情页公司名。中文、繁体用中文名，其他语言用英文名。
String? msxRwaLocalizedCompanyName({
  required bool chinese,
  String? companyNameZh,
  String? companyNameEn,
}) {
  return msxRwaLocalizedText(
    chinese: chinese,
    zh: companyNameZh,
    en: companyNameEn,
  );
}

/// 行情名称下方的公司名。选中的语言字段为空时，回退成大写标的币，避免这一行变空。
String msxRwaCompanyLabel({
  required bool chinese,
  String? companyNameZh,
  String? companyNameEn,
  String? baseCurrency,
}) {
  final company = (chinese ? companyNameZh : companyNameEn)?.trim() ?? '';
  if (company.isNotEmpty) {
    return company;
  }
  final base = baseCurrency?.trim() ?? '';
  if (base.isEmpty) {
    return '--';
  }
  return base.toUpperCase();
}

String? _firstText(dynamic primary, dynamic fallback) {
  return _text(primary) ?? _text(fallback);
}

String? _text(dynamic value) {
  final text = value?.toString().trim() ?? '';
  if (text.isEmpty || text == 'null') {
    return null;
  }
  return text;
}
