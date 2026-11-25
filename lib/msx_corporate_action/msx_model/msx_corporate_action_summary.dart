/// C-3 `/corporate-actions/summary` 返回的入口角标摘要。
///
/// 个人中心公司行动入口只需要知道「有没有进行中的事项」，
/// 所以只保留 [hasOngoing] 和 [ongoingCount]。
class MSXCorporateActionSummary {
  const MSXCorporateActionSummary({
    required this.hasOngoing,
    this.ongoingCount = 0,
  });

  /// 是否有进行中（含待派息）的公司行动，为 true 时入口展示角标
  final bool hasOngoing;

  /// 进行中（含待派息）的条数，接口缺失或非法时为 0
  final int ongoingCount;

  /// 没有进行中的事项：不展示角标。未登录、接口异常和响应体异常都按这个处理。
  static const none = MSXCorporateActionSummary(hasOngoing: false);

  /// 解析 C-3 的 `data`。
  ///
  /// 只有 `hasOngoing` 明确为布尔 `true` 才展示角标，字符串 `"true"`、数字等
  /// 异常值一律按没有处理，避免误展示角标；响应体不是对象时返回 [none]。
  factory MSXCorporateActionSummary.fromJson(Object? json) {
    if (json is! Map) return none;
    final count = int.tryParse('${json['ongoingCount'] ?? ''}') ?? 0;
    return MSXCorporateActionSummary(
      hasOngoing: json['hasOngoing'] == true,
      ongoingCount: count < 0 ? 0 : count,
    );
  }
}
