/// C-4 `/corporate-actions/status` 中单个标的的公司行动状态。
///
/// 只保留交易页需要的字段：是否停牌和服务端生成的横幅文案。
/// 停牌的真实状态以行情 `ss=HALTED` 为准，这里只补「原因 + 文案」。
class MSXCorporateActionHaltStatus {
  const MSXCorporateActionHaltStatus({
    required this.halted,
    this.bannerText,
    this.dismissible = true,
    this.error,
  });

  /// 是否因公司行动停牌；停牌时交易入口需要禁用
  final bool halted;

  /// 服务端下发的横幅文案；为空或缺失时不展示横幅
  final String? bannerText;

  /// 横幅是否可关闭
  final bool dismissible;

  /// 标的查不到时的错误码（如 `CA_003`），此时按未停牌处理
  final String? error;

  /// 没有任何公司行动：不停牌、不展示横幅
  static const none = MSXCorporateActionHaltStatus(halted: false);

  /// 是否需要展示顶部横幅：停牌且有非空文案。
  bool get showsBanner => halted && (bannerText?.trim().isNotEmpty ?? false);

  /// 解析单个标的的状态；结构不对时按未停牌处理，不让异常数据误禁用交易。
  factory MSXCorporateActionHaltStatus.fromJson(Object? json) {
    if (json is! Map) return none;
    final banner = json['banner'];
    final text = banner is Map ? banner['text']?.toString().trim() : null;
    final dismissible = banner is Map ? banner['dismissible'] : null;
    final error = json['error']?.toString().trim();
    return MSXCorporateActionHaltStatus(
      // 只有明确为 true 才算停牌，字符串 "true" 等异常值不当作停牌
      halted: json['halted'] == true,
      bannerText: text == null || text.isEmpty ? null : text,
      dismissible: dismissible is bool ? dismissible : true,
      error: error == null || error.isEmpty ? null : error,
    );
  }

  /// 解析 C-4 的 `data`：以交易对名为 key 的 map。响应不是对象时返回空 map。
  static Map<String, MSXCorporateActionHaltStatus> parseMap(Object? data) {
    if (data is! Map) return const {};
    return {
      for (final entry in data.entries)
        entry.key.toString().toLowerCase():
            MSXCorporateActionHaltStatus.fromJson(entry.value),
    };
  }
}
