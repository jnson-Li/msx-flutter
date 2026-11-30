/// C-4 返回里 `next`：该标的最近一条进行中的公司行动，用于停牌前的预告横幅。
///
/// 只保留横幅需要的字段：类型、比例和除权日。
class MSXCorporateActionHaltNext {
  const MSXCorporateActionHaltNext({
    required this.type,
    required this.ratioText,
    required this.exDate,
    this.dividendPerShare = '',
  });

  /// 接口原始类型，如 `SPLIT`（拆股）、`REVERSE_SPLIT`（合股）、`DIVIDEND`（现金派息），已转大写
  final String type;

  /// 每股派息金额（USD），十进制字符串原样保留不转浮点；仅派息有值，缺失时为空串
  final String dividendPerShare;

  /// 比例文本，如 `1:10`；缺失时为空串
  final String ratioText;

  /// 除权日 `yyyy-MM-dd`（美东）；缺失时为空串
  final String exDate;

  /// 解析 `next`；不是对象（含 null）时返回 null，表示没有进行中的事项。
  static MSXCorporateActionHaltNext? tryParse(Object? json) {
    if (json is! Map) return null;
    String text(Object? value) => value?.toString().trim() ?? '';
    return MSXCorporateActionHaltNext(
      type: text(json['type']).toUpperCase(),
      ratioText: text(json['ratioText']),
      exDate: text(json['exDate']),
      dividendPerShare: text(json['dividendPerShare']),
    );
  }
}

/// C-4 `/corporate-actions/status` 中单个标的的公司行动状态。
///
/// 只保留交易页需要的字段：是否停牌、最近一条进行中的事项 `next`。
/// 停牌的真实状态以行情 `ss=HALTED` 为准，这里只补充横幅展示；横幅文案由客户端本地化生成，
/// 不使用服务端下发的中文文案。
class MSXCorporateActionHaltStatus {
  const MSXCorporateActionHaltStatus({
    required this.halted,
    this.next,
    this.error,
  });

  /// 是否因公司行动停牌
  final bool halted;

  /// 最近一条进行中的事项；没有时为 null
  final MSXCorporateActionHaltNext? next;

  /// 标的查不到时的错误码（如 `CA_003`），此时按未停牌处理
  final String? error;

  /// 没有任何公司行动：不停牌、不展示横幅
  static const none = MSXCorporateActionHaltStatus(halted: false);

  /// 解析单个标的的状态；结构不对时按未停牌处理，不让异常数据误禁用交易。
  factory MSXCorporateActionHaltStatus.fromJson(Object? json) {
    if (json is! Map) return none;
    final error = json['error']?.toString().trim();
    return MSXCorporateActionHaltStatus(
      // 只有明确为 true 才算停牌，字符串 "true" 等异常值不当作停牌
      halted: json['halted'] == true,
      next: MSXCorporateActionHaltNext.tryParse(json['next']),
      error: error == null || error.isEmpty ? null : error,
    );
  }

  /// 解析 C-4 的 `data`：以交易对名为 key 的 map。响应不是对象时返回空 map。
  ///
  /// 接口现在每个标的返回数组（可能有多条公司行动，已按日期升序）；产品要求
  /// App 只展示第一条的横幅，因此只取数组首个元素，空数组按没有公司行动处理。
  /// 仍兼容旧的单条对象结构。
  static Map<String, MSXCorporateActionHaltStatus> parseMap(Object? data) {
    if (data is! Map) return const {};
    return {
      for (final entry in data.entries)
        entry.key.toString().toLowerCase():
            MSXCorporateActionHaltStatus.fromJson(
          entry.value is List
              ? ((entry.value as List).isEmpty
                  ? null
                  : (entry.value as List).first)
              : entry.value,
        ),
    };
  }
}
