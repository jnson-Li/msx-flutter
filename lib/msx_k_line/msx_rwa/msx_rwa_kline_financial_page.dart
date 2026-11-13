import 'dart:async';

import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial_controller.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial_repository.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// RWA 现货、合约 K 线财务三张表。两个市场各自请求最新一期。
class MSXRwaKlineFinancialPage extends StatefulWidget {
  const MSXRwaKlineFinancialPage({
    super.key,
    required this.symbol,
    required this.isFutures,
    this.source,
  });

  final String symbol;

  /// 为 true 时走合约财务接口，否则走现货财务接口。
  final bool isFutures;

  /// 可替换的财务数据源。缺省走公开财务接口。
  final MSXRwaFinancialSource? source;

  @override
  State<MSXRwaKlineFinancialPage> createState() =>
      _MSXRwaKlineFinancialPageState();
}

class _MSXRwaKlineFinancialPageState extends State<MSXRwaKlineFinancialPage>
    with AutomaticKeepAliveClientMixin {
  late final MSXRwaFinancialController _controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller = MSXRwaFinancialController(
      source: widget.source ?? MSXRwaFinancialRepository(),
      market: msxRwaContentMarketOf(futures: widget.isFutures),
      symbol: widget.symbol,
      onError: _report,
    );
    _controller.addListener(_onController);
    // 首帧后再请求，避免加载状态回调发生在 initState 里。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_controller.reload());
    });
  }

  @override
  void didUpdateWidget(covariant MSXRwaKlineFinancialPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.updateTarget(
      market: msxRwaContentMarketOf(futures: widget.isFutures),
      symbol: widget.symbol,
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onController);
    _controller.dispose();
    super.dispose();
  }

  void _report(String message, StackTrace stackTrace) {
    logger.e(message, stackTrace: stackTrace);
  }

  void _onController() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final latest = _controller.latest;
    if (_controller.loading && latest == null) {
      // 财务首次加载：居中展示全局 Logo 描边 loading（默认 36，无底框）
      return const Center(child: MSXLogoLoadingIndicator());
    }
    if (_controller.failed && latest == null) {
      return _retry(context, () => unawaited(_controller.reload()));
    }
    if (latest == null || latest.isEmpty) {
      return const MSXEmptyDataWidget(isCenter: true);
    }
    final sections = msxRwaFinancialSections(
      latest,
      style: _amountStyle(),
    );
    if (sections.isEmpty) {
      return const MSXEmptyDataWidget(isCenter: true);
    }
    return _list(context, sections);
  }

  /// 三张表从上到下排列。每张表右侧是报告期，行内左侧指标、右侧数值。
  Widget _list(
      BuildContext context, List<MSXRwaFinancialSectionView> sections) {
    final l10n = context.l10n();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final section in sections) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _sectionTitle(l10n, section.kind),
                    style: context.cvColors().textFirst.s16W500,
                  ),
                ),
                Text(
                  section.period,
                  style: context.cvColors().textThird.s12W400,
                ),
              ],
            ),
          ),
          for (final row in section.rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _fieldLabel(l10n, row),
                      style: context.cvColors().textSecond.s14W400,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    row.valueText,
                    style: context.cvColors().textFirst.s14W400,
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _retry(BuildContext context, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            context.l10n().network_error_and_retry,
            textAlign: TextAlign.center,
            style: context.cvColors().textSecond.s14W400,
          ),
        ),
      ),
    );
  }
}

/// 简体、繁体用亿，其它语言跟行情缩写一样用 B/M/K。
MSXRwaFinancialAmountStyle _amountStyle() {
  final info = MSXAppInfoManager();
  if (info.languageIsTwChinese()) {
    return MSXRwaFinancialAmountStyle.traditionalChinese;
  }
  if (info.languageIsSimpleChinese()) {
    return MSXRwaFinancialAmountStyle.simplifiedChinese;
  }
  return MSXRwaFinancialAmountStyle.compact;
}

String _sectionTitle(Lt l10n, MSXRwaFinancialStatementKind kind) {
  switch (kind) {
    case MSXRwaFinancialStatementKind.income:
      return l10n.rwa_financial_income_statement;
    case MSXRwaFinancialStatementKind.balanceSheet:
      return l10n.rwa_financial_balance_sheet;
    case MSXRwaFinancialStatementKind.cashFlow:
      return l10n.rwa_financial_cash_flow_statement;
  }
}

String _fieldLabel(Lt l10n, MSXRwaFinancialRowView row) {
  switch (row.key) {
    case 'revenue':
      return l10n.rwa_financial_revenue;
    case 'revenue_yoy_growth':
      return l10n.rwa_financial_revenue_yoy_growth;
    case 'gross_profit':
      return l10n.rwa_financial_gross_profit;
    case 'net_income_attributable_common':
      return l10n.rwa_financial_net_income;
    case 'revenue_per_share':
      return l10n.rwa_financial_revenue_per_share;
    case 'ebitda':
      return l10n.rwa_financial_ebitda;
    case 'total_liabilities':
      return l10n.rwa_financial_total_liabilities;
    case 'liability_to_asset_ratio':
      return l10n.rwa_financial_liability_to_asset;
    case 'current_ratio':
      return l10n.rwa_financial_current_ratio;
    case 'cash_and_equivalents':
      return l10n.rwa_financial_cash_and_equivalents;
    case 'book_value_per_share':
      return l10n.rwa_financial_book_value_per_share;
    case 'long_term_debt':
      return l10n.rwa_financial_long_term_debt;
    case 'total_equity':
      return l10n.rwa_financial_total_equity;
    case 'operating_cash_flow':
      return l10n.rwa_financial_operating_cash_flow;
    case 'financing_cash_flow':
      return l10n.rwa_financial_financing_cash_flow;
    case 'free_cash_flow':
      return l10n.rwa_financial_free_cash_flow;
    case 'investing_cash_flow':
      return l10n.rwa_financial_investing_cash_flow;
    default:
      final apiLabel = row.apiLabel.trim();
      if (apiLabel.isNotEmpty) {
        return apiLabel;
      }
      return row.key;
  }
}
