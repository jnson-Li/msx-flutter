import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_mock.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_symbol.dart';

/// 概况：简介、关键指标、基本资料。现货和合约详情都读交易对 ext_info。
class MSXRwaKlineOverviewPage extends StatelessWidget {
  const MSXRwaKlineOverviewPage({
    super.key,
    required this.symbol,
    this.ext,
    this.live = false,
  });

  final String symbol;
  final MSXRwaSpotExtInfo? ext;

  /// 为 true 时只展示接口字段，不再回退到本地 mock。
  final bool live;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final chinese = MSXAppInfoManager().languageIsChinese();
    final metrics = live ? _liveMetrics(l10n, chinese) : _mockMetrics(l10n);
    final companyName = msxRwaLocalizedCompanyName(
      chinese: chinese,
      companyNameZh: ext?.companyNameZh,
      companyNameEn: ext?.companyNameEn,
    );
    final profile = live ? _liveProfile(l10n, companyName) : _mockProfile(l10n);
    final overview = live
        ? (msxRwaLocalizedText(
              chinese: chinese,
              zh: ext?.introductionZh,
              en: ext?.introductionEn,
            ) ??
            '--')
        : MSXRwaKlineMock.overview;
    // 概况滚动区：简介、关键指标两列、基本资料。底栏交易按钮由详情页统一放置。
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _title(context, l10n.k_line_coin_info),
        _intro(context, overview),
        _divider(context),
        _title(context, l10n.rwa_kline_key_metrics),
        _metricGrid(context, metrics),
        _divider(context),
        _title(context, l10n.rwa_kline_basic_info),
        _profileList(context, profile),
      ],
    );
  }

  /// 分区标题：上 16、下 8、左右 16，16 号中黑。
  Widget _title(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        text,
        style: context.cvColors().textFirst.s16W500.copyWith(height: 1.3),
      ),
    );
  }

  /// 公司简介正文用主文字色，底部留 16。
  Widget _intro(BuildContext context, String text) {
    return _MSXRwaIntroText(text: text);
  }

  Widget _divider(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(
          height: 1, thickness: 1, color: context.cvColors().borderSubtle),
    );
  }

  /// 关键指标两列：左列靠左，右列靠右，行距 16，标签与数值间距 4。
  Widget _metricGrid(BuildContext context, List<MSXRwaKlineFinancialRow> rows) {
    final lines = <Widget>[];
    for (var i = 0; i < rows.length; i += 2) {
      if (lines.isNotEmpty) {
        lines.add(const SizedBox(height: 16));
      }
      final right = i + 1 < rows.length ? rows[i + 1] : null;
      lines.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _metricCell(context, rows[i], alignEnd: false)),
          const SizedBox(width: 16),
          Expanded(
            child: right == null
                ? const SizedBox.shrink()
                : _metricCell(context, right, alignEnd: true),
          ),
        ],
      ));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: lines,
      ),
    );
  }

  Widget _metricCell(
    BuildContext context,
    MSXRwaKlineFinancialRow row, {
    required bool alignEnd,
  }) {
    final align = alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          row.label,
          style: context.cvColors().textSecond.s14W400.copyWith(height: 1.3),
        ),
        const SizedBox(height: 4),
        Text(
          row.value,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: context.cvColors().textFirst.s14W500.copyWith(height: 1.3),
        ),
      ],
    );
  }

  /// 基本资料是通栏描述列表，标签与数值同一行，行距 12。
  Widget _profileList(
      BuildContext context, List<MSXRwaKlineFinancialRow> rows) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  rows[i].label,
                  style: context
                      .cvColors()
                      .textSecond
                      .s14W400
                      .copyWith(height: 1.3),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    rows[i].value,
                    textAlign: TextAlign.end,
                    style: context
                        .cvColors()
                        .textFirst
                        .s14W400
                        .copyWith(height: 1.3),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<MSXRwaKlineFinancialRow> _liveMetrics(Lt l10n, bool chinese) {
    final source = ext != null && ext!.isValid ? ext : null;
    return [
      MSXRwaKlineFinancialRow(
          l10n.rwa_kline_pe, _text(msxRwaFormatDecimal(source?.peTtm))),
      MSXRwaKlineFinancialRow(
          l10n.stock_quote_pb, _text(msxRwaFormatDecimal(source?.pbRatio))),
      MSXRwaKlineFinancialRow(
        l10n.stock_quote_total_shares,
        _text(msxRwaFormatAmount(source?.issuedShares, chinese: chinese)),
      ),
      MSXRwaKlineFinancialRow(
        l10n.stock_quote_market_cap,
        _text(msxRwaFormatAmount(source?.totalMarketVal, chinese: chinese)),
      ),
      MSXRwaKlineFinancialRow(l10n.stock_quote_52w_high,
          _text(msxRwaFormatDecimal(source?.highest52WeeksPrice))),
      MSXRwaKlineFinancialRow(l10n.stock_quote_52w_low,
          _text(msxRwaFormatDecimal(source?.lowest52WeeksPrice))),
    ];
  }

  List<MSXRwaKlineFinancialRow> _mockMetrics(Lt l10n) {
    return [
      MSXRwaKlineFinancialRow(l10n.rwa_kline_pe, '--'),
      MSXRwaKlineFinancialRow(l10n.stock_quote_pb, '24.04'),
      MSXRwaKlineFinancialRow(l10n.stock_quote_total_shares, '241亿'),
      MSXRwaKlineFinancialRow(l10n.stock_quote_market_cap, '5.5万亿'),
      MSXRwaKlineFinancialRow(l10n.stock_quote_52w_high, '236.00'),
      MSXRwaKlineFinancialRow(l10n.stock_quote_52w_low, '163.89'),
    ];
  }

  List<MSXRwaKlineFinancialRow> _liveProfile(Lt l10n, String? companyName) {
    final code = ext?.symbol?.trim();
    final name = companyName?.trim();
    return [
      MSXRwaKlineFinancialRow(
        l10n.rwa_kline_code,
        code != null && code.isNotEmpty
            ? code
            : symbol.split('_').first.toUpperCase(),
      ),
      MSXRwaKlineFinancialRow(
        l10n.coin_name,
        name != null && name.isNotEmpty ? name : '--',
      ),
      MSXRwaKlineFinancialRow(
          l10n.rwa_kline_listing_date, _text(ext?.listingDate)),
    ];
  }

  List<MSXRwaKlineFinancialRow> _mockProfile(Lt l10n) {
    return [
      MSXRwaKlineFinancialRow(
          l10n.rwa_kline_code, symbol.split('_').first.toUpperCase()),
      MSXRwaKlineFinancialRow(l10n.coin_name, '--'),
      MSXRwaKlineFinancialRow(l10n.rwa_kline_listing_date, '1999-01-22'),
    ];
  }

  String _text(String? value) => value == null || value.isEmpty ? '--' : value;
}

/// 概况简介。默认最多 4 行，超出用省略号；点击展开全文，再点击收回。
class _MSXRwaIntroText extends StatefulWidget {
  const _MSXRwaIntroText({required this.text});

  final String text;

  @override
  State<_MSXRwaIntroText> createState() => _MSXRwaIntroTextState();
}

class _MSXRwaIntroTextState extends State<_MSXRwaIntroText> {
  bool _expanded = false;

  @override
  void didUpdateWidget(covariant _MSXRwaIntroText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _expanded = !_expanded),
        child: Text(
          widget.text,
          maxLines: _expanded ? null : 4,
          overflow: _expanded ? TextOverflow.clip : TextOverflow.ellipsis,
          style: context.cvColors().textFirst.s14W400.copyWith(height: 1.3),
        ),
      ),
    );
  }
}
