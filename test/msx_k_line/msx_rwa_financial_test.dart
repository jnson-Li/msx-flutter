import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial_controller.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial_repository.dart';

void main() {
  test('routes spot and futures financial latest to their public paths', () {
    expect(
      msxRwaFinancialLatestPath(MSXRwaContentMarket.spot),
      '/ex/spot/market/public/rwa/financial/latest',
    );
    expect(
      msxRwaFinancialLatestPath(MSXRwaContentMarket.futures),
      '/ex/future-u/market/public/rwa/financial/latest',
    );
  });

  test('parses the latest statements and keeps the first duplicate field', () {
    final latest = MSXRwaFinancialLatest.parse({
      'INCOME': {
        'periodEnd': '2026-06-27',
        'fields': [
          {'key': 'revenue', 'label': 'revenue', 'value': '100'},
          {'key': ' ', 'label': 'blank'},
          {'label': 'missing key', 'value': 1},
          {'key': 'revenue', 'label': 'duplicate', 'value': 2},
          'not-a-field',
        ],
      },
      'BALANCE_SHEET': null,
      'CASH_FLOW': {'periodEnd': ' 2026-06-27 ', 'fields': []},
    });

    expect(latest.income?.periodEnd, '2026-06-27');
    expect(latest.income?.fields, hasLength(1));
    expect(latest.income?.fields.single.value, 100);
    expect(latest.balanceSheet, isNull);
    expect(latest.cashFlow?.fields, isEmpty);
    expect(latest.isEmpty, isFalse);
    expect(MSXRwaFinancialLatest.parse(null).isEmpty, isTrue);
    expect(
      () => MSXRwaFinancialLatest.parse(['not-an-object']),
      throwsFormatException,
    );
  });

  test('formats money, ratios and per-share values from the live payload', () {
    final sections = msxRwaFinancialSections(
      MSXRwaFinancialLatest.parse(_sample),
      style: MSXRwaFinancialAmountStyle.simplifiedChinese,
    );
    final income = _rowMap(sections[0]);
    final balance = _rowMap(sections[1]);
    final cashFlow = _rowMap(sections[2]);

    expect(sections[0].period, '2026-06-27');
    expect(sections[0].rows.map((row) => row.key), msxRwaFinancialIncomeKeys);
    expect(income['revenue'], '1094.17亿');
    expect(income.containsKey('cost_of_revenue'), isFalse);
    expect(income['revenue_yoy_growth'], '16.36%');
    expect(income['gross_profit'], '547.70亿');
    expect(income['net_income_attributable_common'], '297.89亿');
    expect(income['revenue_per_share'], '7.47');
    expect(income.containsKey('basic_earnings_per_share'), isFalse);
    expect(income['ebitda'], '390.15亿');

    expect(balance['total_liabilities'], '2757.46亿');
    expect(balance['liability_to_asset_ratio'], '71.95%');
    expect(balance['current_ratio'], '1.00');
    expect(balance['cash_and_equivalents'], '623.99亿');
    expect(balance['book_value_per_share'], '7.34');
    expect(balance.containsKey('return_on_assets'), isFalse);
    expect(balance.containsKey('return_on_equity'), isFalse);
    expect(balance.containsKey('ebitda'), isFalse);
    expect(balance['long_term_debt'], '713.40亿');
    expect(balance['total_equity'], '1075.20亿');

    expect(
      sections[2].rows.map((row) => row.key).toList(),
      [
        'operating_cash_flow',
        'financing_cash_flow',
        'free_cash_flow',
        'investing_cash_flow',
      ],
    );
    expect(cashFlow['operating_cash_flow'], '343.69亿');
    expect(cashFlow['financing_cash_flow'], '-326.40亿');
    expect(cashFlow['free_cash_flow'], '319.14亿');
    expect(cashFlow['investing_cash_flow'], '-77.57亿');
  });

  test('uses traditional and compact units without rescaling a percent', () {
    expect(
      msxRwaFinancialFormatValue(
        key: 'revenue',
        value: 109417000000,
        style: MSXRwaFinancialAmountStyle.traditionalChinese,
      ),
      '1094.17億',
    );
    expect(
      msxRwaFinancialFormatValue(
        key: 'investing_cash_flow',
        value: -7757000000,
        style: MSXRwaFinancialAmountStyle.compact,
      ),
      '-7.76B',
    );
    expect(
      msxRwaFinancialFormatValue(
        key: 'revenue_yoy_growth',
        value: 16.35650176528138,
        style: MSXRwaFinancialAmountStyle.compact,
      ),
      '16.36%',
    );
    expect(
      msxRwaFinancialFormatValue(
        key: 'operating_cash_flow',
        value: 0,
        style: MSXRwaFinancialAmountStyle.simplifiedChinese,
      ),
      '0.00亿',
    );
    expect(
      msxRwaFinancialFormatValue(
        key: 'free_cash_flow',
        value: null,
        style: MSXRwaFinancialAmountStyle.compact,
      ),
      '--',
    );
    expect(
      msxRwaFinancialFormatValue(
        key: 'new_ratio',
        value: 1.236,
        style: MSXRwaFinancialAmountStyle.simplifiedChinese,
      ),
      '1.24',
    );
  });

  test('pins free and investing cash flow to the bottom of the statement', () {
    final sections = msxRwaFinancialSections(
      const MSXRwaFinancialLatest(
        cashFlow: MSXRwaFinancialStatement(
          periodEnd: '',
          fields: [
            MSXRwaFinancialField(
              key: 'free_cash_flow',
              label: 'free cash flow',
              value: 10,
            ),
            MSXRwaFinancialField(
              key: 'operating_cash_flow',
              label: 'operating cash flow',
              value: 20,
            ),
            MSXRwaFinancialField(
              key: 'extra_cash_item',
              label: 'extra cash item',
              value: 3,
            ),
            MSXRwaFinancialField(
              key: 'investing_cash_flow',
              label: 'investing cash flow',
              value: -4,
            ),
          ],
        ),
      ),
      style: MSXRwaFinancialAmountStyle.compact,
    );

    final rows = sections.single.rows;
    expect(sections.single.period, '--');
    expect(rows.map((row) => row.key), [
      'operating_cash_flow',
      'free_cash_flow',
      'investing_cash_flow',
    ]);
    expect(rows[1].valueText, '10.00');
    expect(rows.last.valueText, '-4.00');

    final missingTail = msxRwaFinancialSections(
      const MSXRwaFinancialLatest(
        cashFlow: MSXRwaFinancialStatement(
          periodEnd: '2026-06-27',
          fields: [
            MSXRwaFinancialField(
              key: 'operating_cash_flow',
              label: 'operating cash flow',
              value: 20,
            ),
          ],
        ),
      ),
      style: MSXRwaFinancialAmountStyle.compact,
    ).single.rows;
    expect(missingTail.map((row) => row.key), [
      'operating_cash_flow',
      'free_cash_flow',
      'investing_cash_flow',
    ]);
    expect(missingTail[1].valueText, '--');
    expect(missingTail[2].valueText, '--');
  });

  test('requests the trimmed symbol on the market financial path', () async {
    final http = _Http(_sample);
    final repository = MSXRwaFinancialRepository(get: http.get);

    final spot = await repository.fetchLatest(
      market: MSXRwaContentMarket.spot,
      symbol: ' aapl_usdt ',
    );
    await repository.fetchLatest(
      market: MSXRwaContentMarket.futures,
      symbol: 'aapl_usdt',
    );
    final empty = await repository.fetchLatest(
      market: MSXRwaContentMarket.spot,
      symbol: ' ',
    );

    expect(http.calls, hasLength(2));
    expect(http.calls[0].path, msxRwaSpotFinancialLatestPath);
    expect(http.calls[0].query, {'symbol': 'aapl_usdt'});
    expect(http.calls[1].path, msxRwaFuturesFinancialLatestPath);
    expect(http.calls[1].query, {'symbol': 'aapl_usdt'});
    expect(spot.income?.fields.first.key, 'revenue');
    expect(empty.isEmpty, isTrue);
  });

  test('keeps an empty symbol off the network and reports a failed load',
      () async {
    final source = _MemorySource();
    final errors = <String>[];
    final controller = MSXRwaFinancialController(
      source: source,
      market: MSXRwaContentMarket.spot,
      symbol: ' ',
      onError: (message, _) => errors.add(message),
    );

    await controller.reload();
    expect(source.requests, isEmpty);
    expect(controller.latest?.isEmpty, isTrue);
    expect(controller.loading, isFalse);
    expect(controller.failed, isFalse);

    controller.updateTarget(
      market: MSXRwaContentMarket.spot,
      symbol: 'aapl_usdt',
    );
    await pumpEventQueue();
    expect(controller.failed, isTrue);
    expect(controller.latest, isNull);
    expect(errors.single, contains('symbol=aapl_usdt'));
    expect(errors.single, isNot(contains('109417')));
    expect(source.requests.single.symbol, 'aapl_usdt');

    controller.updateTarget(
      market: MSXRwaContentMarket.spot,
      symbol: 'aapl_usdt',
    );
    await pumpEventQueue();
    expect(source.requests, hasLength(1));
  });

  test('ignores a stale financial response after the symbol changes', () async {
    final first = Completer<MSXRwaFinancialLatest>();
    final second = Completer<MSXRwaFinancialLatest>();
    final source = _GateSource([first, second]);
    final controller = MSXRwaFinancialController(
      source: source,
      market: MSXRwaContentMarket.spot,
      symbol: 'aapl_usdt',
    );
    final loading = controller.reload();

    controller.updateTarget(
      market: MSXRwaContentMarket.futures,
      symbol: ' tsla_usdt ',
    );
    second.complete(
      const MSXRwaFinancialLatest(
        income: MSXRwaFinancialStatement(
          periodEnd: '2026-01-01',
          fields: [
            MSXRwaFinancialField(key: 'revenue', label: 'revenue', value: 100),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    first.complete(const MSXRwaFinancialLatest());
    await loading;
    await pumpEventQueue();

    expect(controller.market, MSXRwaContentMarket.futures);
    expect(controller.symbol, 'tsla_usdt');
    expect(controller.failed, isFalse);
    expect(controller.latest?.income?.periodEnd, '2026-01-01');
    expect(source.requests.last.symbol, 'tsla_usdt');
    expect(source.requests.last.market, MSXRwaContentMarket.futures);
  });
}

Map<String, String> _rowMap(MSXRwaFinancialSectionView section) {
  return {for (final row in section.rows) row.key: row.valueText};
}

final _sample = jsonDecode(r'''
{
  "INCOME": {
    "periodEnd": "2026-06-27",
    "fields": [
      {"key": "revenue", "label": "revenue", "value": 1.09417E+11},
      {"key": "cost_of_revenue", "label": "cost of revenue", "value": 5.4647E+10},
      {"key": "revenue_yoy_growth", "label": "revenue yoy growth", "value": 16.35650176528138},
      {"key": "gross_profit", "label": "gross profit", "value": 5.477E+10},
      {"key": "net_income_attributable_common", "label": "net income attributable common", "value": 2.9789E+10},
      {"key": "revenue_per_share", "label": "revenue per share", "value": 7.465623552224976},
      {"key": "basic_earnings_per_share", "label": "basic earnings per share", "value": 2.03},
      {"key": "ebitda", "label": "ebitda", "value": 3.9015E+10}
    ]
  },
  "BALANCE_SHEET": {
    "periodEnd": "2026-06-27",
    "fields": [
      {"key": "total_liabilities", "label": "total liabilities", "value": 2.75746E+11},
      {"key": "liability_to_asset_ratio", "label": "liability to asset ratio", "value": 0.7194637666790167},
      {"key": "current_ratio", "label": "current ratio", "value": 1.003294804655586},
      {"key": "cash_and_equivalents", "label": "cash and equivalents", "value": 6.2399E+10},
      {"key": "book_value_per_share", "label": "book value per share", "value": 7.336189480018914},
      {"key": "return_on_assets", "label": "return on assets", "value": 0.3364},
      {"key": "return_on_equity", "label": "return on equity", "value": 1.1991},
      {"key": "ebitda", "label": "ebitda", "value": 3.9015E+10},
      {"key": "long_term_debt", "label": "long term debt", "value": 7.134E+10},
      {"key": "total_equity", "label": "total equity", "value": 1.0752E+11}
    ]
  },
  "CASH_FLOW": {
    "periodEnd": "2026-06-27",
    "fields": [
      {"key": "operating_cash_flow", "label": "operating cash flow", "value": 3.4369E+10},
      {"key": "financing_cash_flow", "label": "financing cash flow", "value": -3.264E+10},
      {"key": "free_cash_flow", "label": "free cash flow", "value": 3.1914E+10},
      {"key": "investing_cash_flow", "label": "investing cash flow", "value": -7.757E+9}
    ]
  }
}
''');

class _Call {
  const _Call(this.path, this.query);

  final String path;
  final Map<String, dynamic>? query;
}

class _Http {
  _Http(this.payload);

  final dynamic payload;
  final calls = <_Call>[];

  Future<dynamic> get({
    required String path,
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add(_Call(path, queryParameters));
    return payload;
  }
}

class _Request {
  const _Request(this.market, this.symbol);

  final MSXRwaContentMarket market;
  final String symbol;
}

class _MemorySource implements MSXRwaFinancialSource {
  final requests = <_Request>[];

  @override
  Future<MSXRwaFinancialLatest> fetchLatest({
    required MSXRwaContentMarket market,
    required String symbol,
  }) async {
    requests.add(_Request(market, symbol));
    throw StateError('financial down');
  }
}

class _GateSource implements MSXRwaFinancialSource {
  _GateSource(this.gates);

  final List<Completer<MSXRwaFinancialLatest>> gates;
  final requests = <_Request>[];
  var _index = 0;

  @override
  Future<MSXRwaFinancialLatest> fetchLatest({
    required MSXRwaContentMarket market,
    required String symbol,
  }) {
    requests.add(_Request(market, symbol));
    return gates[_index++].future;
  }
}
