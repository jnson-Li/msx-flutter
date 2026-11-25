import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_record.dart';

/// C-5 `/corporate-actions/cash-flows` 的 `type` 筛选。
enum MSXCorporateActionCashFlowType {
  all('ALL'),
  dividend('DIVIDEND'),
  cashInLieu('CASH_IN_LIEU');

  const MSXCorporateActionCashFlowType(this.value);

  /// 接口 `type` 参数值
  final String value;
}

/// C-5 一页现金流水的结果。
class MSXCorporateActionCashFlowPage {
  const MSXCorporateActionCashFlowPage({
    required this.items,
    required this.hasNext,
    this.total,
  });

  final List<MSXCorporateActionRecord> items;

  /// 是否还有下一页：按服务端 `total` 判断，缺失时才按本页是否满页判断。
  final bool hasNext;

  /// 服务端总条数
  final int? total;

  /// 解析 C-5 的 `data`。无法识别的记录（缺 id、未知类型、金额缺失）会被丢弃，
  /// `total` 仍保留服务端值，不影响分页判断。响应体不是对象时返回 null，由调用方按失败处理。
  static MSXCorporateActionCashFlowPage? tryParse(
    Object? data, {
    required int page,
    required int pageSize,
  }) {
    if (data is! Map) return null;
    final json = Map<String, dynamic>.from(data);
    final items = <MSXCorporateActionRecord>[];
    final list = json['list'];
    // 过滤之前先记下原始条数：非对象的脏条目虽然不生成记录，但仍占着服务端的一个名额，
    // 不计入的话满页会被算成不满页，误判为最后一页而漏掉后面的记录。
    final rawCount = list is List ? list.length : 0;
    if (list is List) {
      for (final raw in list) {
        if (raw is! Map) continue;
        final record = parseRecord(Map<String, dynamic>.from(raw));
        if (record != null) items.add(record);
      }
    }
    final total = int.tryParse('${json['total'] ?? ''}');
    // 服务端 total 优先；缺失时按本页原始条数是否满页判断，丢弃的记录也算一条
    final hasNext =
        total != null ? page * pageSize < total : rawCount >= pageSize;
    return MSXCorporateActionCashFlowPage(
      items: items,
      hasNext: hasNext,
      total: total,
    );
  }

  /// 单条现金流水转资金记录。接口只列已到账记录，因此状态固定为已完成；
  /// 金额保持接口原始字符串，不经过浮点运算。
  static MSXCorporateActionRecord? parseRecord(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final kind = _kind(json['type']?.toString());
    final amount = json['amountUsdt']?.toString().trim() ?? '';
    final occurredAt = _millis(json['occurredAt']);
    if (id.isEmpty || kind == null || amount.isEmpty || occurredAt == null) {
      return null;
    }
    // 展示码缺失时由交易对名推导（aapl_usdt → AAPL）；去掉展示用的 .M 后缀，
    // 与公司行动卡片一致，标题由页面按本地化拼接。
    final code = (json['symbolCode']?.toString().trim() ?? '');
    final fallback = (json['symbol']?.toString() ?? '').split('_').first;
    final symbol = (code.isNotEmpty ? code : fallback)
        .toUpperCase()
        .replaceFirst(RegExp(r'\.M$'), '');
    return MSXCorporateActionRecord(
      id: id,
      symbol: symbol,
      kind: kind,
      amount: amount,
      currency: 'USDT',
      timestamp: occurredAt,
      status: MSXCorporateActionRecordStatus.completed,
    );
  }

  static MSXCorporateActionRecordKind? _kind(String? type) {
    switch (type) {
      case 'DIVIDEND':
        return MSXCorporateActionRecordKind.cashDividend;
      case 'CASH_IN_LIEU':
        return MSXCorporateActionRecordKind.fractionalCompensation;
    }
    return null;
  }

  static int? _millis(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
