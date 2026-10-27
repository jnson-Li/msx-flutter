import 'package:decimal/decimal.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';

const String msxRwaSpotFinancialLatestPath =
    '/ex/spot/market/public/rwa/financial/latest';
const String msxRwaFuturesFinancialLatestPath =
    '/ex/future-u/market/public/rwa/financial/latest';

/// 金额展示口径。中文固定用「亿」作单位，其它语言用 B/M/K。
enum MSXRwaFinancialAmountStyle {
  simplifiedChinese,
  traditionalChinese,
  compact,
}

enum MSXRwaFinancialStatementKind { income, balanceSheet, cashFlow }

const List<String> msxRwaFinancialIncomeKeys = [
  'revenue',
  'revenue_yoy_growth',
  'gross_profit',
  'net_income_attributable_common',
  'revenue_per_share',
  'ebitda',
];

const List<String> msxRwaFinancialBalanceKeys = [
  'total_liabilities',
  'liability_to_asset_ratio',
  'current_ratio',
  'cash_and_equivalents',
  'book_value_per_share',
  'long_term_debt',
  'total_equity',
];

/// 现金流量表主体。自由现金流和投资净现金流不在这里，固定放到表尾。
const List<String> msxRwaFinancialCashFlowKeys = [
  'operating_cash_flow',
  'financing_cash_flow',
];

/// 现金流量表最下方两行。报表存在时即使接口没给这两个 key 也展示占位。
const List<String> msxRwaFinancialCashFlowTailKeys = [
  'free_cash_flow',
  'investing_cash_flow',
];

String msxRwaFinancialLatestPath(MSXRwaContentMarket market) {
  switch (market) {
    case MSXRwaContentMarket.spot:
      return msxRwaSpotFinancialLatestPath;
    case MSXRwaContentMarket.futures:
      return msxRwaFuturesFinancialLatestPath;
  }
}

/// 最新一期三张表。现货和合约字段相同，只是公共行情路径不同。
class MSXRwaFinancialLatest {
  const MSXRwaFinancialLatest({
    this.income,
    this.balanceSheet,
    this.cashFlow,
  });

  final MSXRwaFinancialStatement? income;
  final MSXRwaFinancialStatement? balanceSheet;
  final MSXRwaFinancialStatement? cashFlow;

  bool get isEmpty =>
      income == null && balanceSheet == null && cashFlow == null;

  static MSXRwaFinancialLatest parse(dynamic raw) {
    if (raw == null) {
      return const MSXRwaFinancialLatest();
    }
    final map = _asMap(raw);
    if (map == null) {
      throw const FormatException('rwa financial latest is not an object');
    }
    return MSXRwaFinancialLatest(
      income: MSXRwaFinancialStatement.tryParse(map['INCOME']),
      balanceSheet: MSXRwaFinancialStatement.tryParse(map['BALANCE_SHEET']),
      cashFlow: MSXRwaFinancialStatement.tryParse(map['CASH_FLOW']),
    );
  }
}

class MSXRwaFinancialStatement {
  const MSXRwaFinancialStatement({
    required this.periodEnd,
    required this.fields,
  });

  /// 报告期截止日，例如 2026-06-27。缺失时页面显示 `--`。
  final String periodEnd;
  final List<MSXRwaFinancialField> fields;

  static MSXRwaFinancialStatement? tryParse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      return null;
    }
    final rows = map['fields'];
    final fields = <MSXRwaFinancialField>[];
    final seen = <String>{};
    if (rows is List) {
      for (final row in rows) {
        final field = MSXRwaFinancialField.tryParse(row);
        if (field != null && seen.add(field.key)) {
          fields.add(field);
        }
      }
    }
    return MSXRwaFinancialStatement(
      periodEnd: _asString(map['periodEnd']),
      fields: fields,
    );
  }
}

class MSXRwaFinancialField {
  const MSXRwaFinancialField({
    required this.key,
    required this.label,
    required this.value,
  });

  final String key;
  final String label;
  final num? value;

  static MSXRwaFinancialField? tryParse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      return null;
    }
    final key = _asString(map['key']).trim();
    if (key.isEmpty) {
      return null;
    }
    return MSXRwaFinancialField(
      key: key,
      label: _asString(map['label']).trim(),
      value: _asNum(map['value']),
    );
  }
}

class MSXRwaFinancialRowView {
  const MSXRwaFinancialRowView({
    required this.key,
    required this.apiLabel,
    required this.valueText,
  });

  final String key;
  final String apiLabel;
  final String valueText;
}

class MSXRwaFinancialSectionView {
  const MSXRwaFinancialSectionView({
    required this.kind,
    required this.period,
    required this.rows,
  });

  final MSXRwaFinancialStatementKind kind;
  final String period;
  final List<MSXRwaFinancialRowView> rows;
}

/// 把三张表转成页面行。只展示接口返回的字段；现金流量表额外把两行固定在最下方。
List<MSXRwaFinancialSectionView> msxRwaFinancialSections(
  MSXRwaFinancialLatest latest, {
  required MSXRwaFinancialAmountStyle style,
}) {
  final sections = <MSXRwaFinancialSectionView>[];
  final income = latest.income;
  if (income != null) {
    sections.add(_section(
      kind: MSXRwaFinancialStatementKind.income,
      statement: income,
      preferred: msxRwaFinancialIncomeKeys,
      style: style,
    ));
  }
  final balanceSheet = latest.balanceSheet;
  if (balanceSheet != null) {
    sections.add(_section(
      kind: MSXRwaFinancialStatementKind.balanceSheet,
      statement: balanceSheet,
      preferred: msxRwaFinancialBalanceKeys,
      style: style,
    ));
  }
  final cashFlow = latest.cashFlow;
  if (cashFlow != null) {
    sections.add(_section(
      kind: MSXRwaFinancialStatementKind.cashFlow,
      statement: cashFlow,
      preferred: msxRwaFinancialCashFlowKeys,
      tail: msxRwaFinancialCashFlowTailKeys,
      style: style,
    ));
  }
  return sections;
}

/// 已知字段走对应口径；未识别字段只保留两位小数，避免把新比率误当成金额。
String msxRwaFinancialFormatValue({
  required String key,
  required num? value,
  required MSXRwaFinancialAmountStyle style,
}) {
  if (value == null) {
    return '--';
  }
  final decimal = _decimalOf(value);
  switch (_kindOf(key)) {
    case _MSXRwaFinancialValueKind.money:
      return _money(decimal, style);
    case _MSXRwaFinancialValueKind.perShare:
      return _fixed(decimal);
    case _MSXRwaFinancialValueKind.percentPoint:
      // 同比已经是百分数，例如 16.36 表示 16.36%，不能再乘 100。
      return '${_fixed(decimal)}%';
    case _MSXRwaFinancialValueKind.ratioPercent:
      // 负债率和回报率是 0 到 1 左右的比例，展示前换成百分数。
      return '${_fixed(decimal * Decimal.fromInt(100))}%';
    case _MSXRwaFinancialValueKind.ratio:
      return _fixed(decimal);
    case null:
      return _fixed(decimal);
  }
}

abstract class MSXRwaFinancialSource {
  Future<MSXRwaFinancialLatest> fetchLatest({
    required MSXRwaContentMarket market,
    required String symbol,
  });
}

MSXRwaFinancialSectionView _section({
  required MSXRwaFinancialStatementKind kind,
  required MSXRwaFinancialStatement statement,
  required List<String> preferred,
  List<String> tail = const [],
  required MSXRwaFinancialAmountStyle style,
}) {
  final period =
      statement.periodEnd.trim().isEmpty ? '--' : statement.periodEnd.trim();
  return MSXRwaFinancialSectionView(
    kind: kind,
    period: period,
    rows: _rows(
      fields: statement.fields,
      preferred: preferred,
      tail: tail,
      style: style,
    ),
  );
}

List<MSXRwaFinancialRowView> _rows({
  required List<MSXRwaFinancialField> fields,
  required List<String> preferred,
  required List<String> tail,
  required MSXRwaFinancialAmountStyle style,
}) {
  final byKey = <String, MSXRwaFinancialField>{};
  for (final field in fields) {
    byKey.putIfAbsent(field.key, () => field);
  }
  final tailKeys = tail.toSet();
  final keys = <String>[];
  final used = <String>{};
  for (final key in preferred) {
    if (tailKeys.contains(key) || !byKey.containsKey(key) || !used.add(key)) {
      continue;
    }
    keys.add(key);
  }
  for (final key in tail) {
    if (used.add(key)) {
      keys.add(key);
    }
  }
  return [
    for (final key in keys)
      MSXRwaFinancialRowView(
        key: key,
        apiLabel: byKey[key]?.label ?? '',
        valueText: msxRwaFinancialFormatValue(
          key: key,
          value: byKey[key]?.value,
          style: style,
        ),
      ),
  ];
}

enum _MSXRwaFinancialValueKind {
  money,
  perShare,
  percentPoint,
  ratioPercent,
  ratio
}

_MSXRwaFinancialValueKind? _kindOf(String key) {
  switch (key) {
    case 'revenue':
    case 'gross_profit':
    case 'net_income_attributable_common':
    case 'ebitda':
    case 'total_liabilities':
    case 'cash_and_equivalents':
    case 'long_term_debt':
    case 'total_equity':
    case 'operating_cash_flow':
    case 'financing_cash_flow':
    case 'free_cash_flow':
    case 'investing_cash_flow':
      return _MSXRwaFinancialValueKind.money;
    case 'revenue_per_share':
    case 'book_value_per_share':
      return _MSXRwaFinancialValueKind.perShare;
    case 'revenue_yoy_growth':
      return _MSXRwaFinancialValueKind.percentPoint;
    case 'liability_to_asset_ratio':
      return _MSXRwaFinancialValueKind.ratioPercent;
    case 'current_ratio':
      return _MSXRwaFinancialValueKind.ratio;
    default:
      return null;
  }
}

/// 中文金额统一折成亿，不带「元」；其它语言按十亿、百万、千缩写。
String _money(Decimal value, MSXRwaFinancialAmountStyle style) {
  switch (style) {
    case MSXRwaFinancialAmountStyle.simplifiedChinese:
      return '${_divided(value, 100000000)}亿';
    case MSXRwaFinancialAmountStyle.traditionalChinese:
      return '${_divided(value, 100000000)}億';
    case MSXRwaFinancialAmountStyle.compact:
      final abs = value.abs();
      if (abs >= Decimal.fromInt(1000000000)) {
        return '${_divided(value, 1000000000)}B';
      }
      if (abs >= Decimal.fromInt(1000000)) {
        return '${_divided(value, 1000000)}M';
      }
      if (abs >= Decimal.fromInt(1000)) {
        return '${_divided(value, 1000)}K';
      }
      return _fixed(value);
  }
}

String _divided(Decimal value, int unit) {
  final scaled =
      (value / Decimal.fromInt(unit)).toDecimal(scaleOnInfinitePrecision: 12);
  return _fixed(scaled);
}

String _fixed(Decimal value) {
  return value.round(scale: 2).toStringAsFixed(2);
}

Decimal _decimalOf(num value) {
  final text = value.toString();
  final parsed = Decimal.tryParse(text);
  if (parsed != null) {
    return parsed;
  }
  // 极大或极小 double 的 toString 可能是科学计数法，Decimal 不能直接解析。
  return Decimal.parse(value.toStringAsFixed(8));
}

Map<String, dynamic>? _asMap(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    return raw;
  }
  if (raw is Map) {
    return Map<String, dynamic>.from(raw);
  }
  return null;
}

String _asString(dynamic value) {
  if (value == null) {
    return '';
  }
  return value.toString();
}

num? _asNum(dynamic value) {
  if (value is num) {
    return value;
  }
  if (value is String) {
    return num.tryParse(value.trim());
  }
  return null;
}
