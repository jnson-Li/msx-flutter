import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_quota/msx_quota_rwa_currency.dart';
import 'package:msx/msx_widgets/msx_image.dart';

/// 公司行动列表中的记录卡片（Figma「记录摘要」，宽 390，内边距 16，内部间距 12）。
///
/// 同时用于「进行中」和「已结束」两个列表，差别只在状态标签和描述字段。
///
/// 结构：
/// 1. 标题行（高 24）：左侧 24 圆形公司图标 + 16px 中粗「公司名 代码.M」，右侧 20 高状态标签；
/// 2. 描述列表：每行高 18，左侧 14px 次要色标签，右侧 14px 中粗值，行距 8；
/// 3. 底部说明条：圆角 6，内边距 12/8，12px 文案，底色和文字色随语义变化。
class MSXCorporateActionItemCard extends StatelessWidget {
  const MSXCorporateActionItemCard({super.key, required this.item});

  final MSXCorporateActionItem item;

  /// 公司图标：项目内已有苹果、谷歌、Meta 的矢量图标，其余公司显示灰底首字母兜底。
  static String? logoAssetOf(String symbol) {
    switch (symbol.toUpperCase()) {
      case 'AAPL':
        return ImagesCryptoAsset.assetSvgStockApple;
      case 'MSFT':
        return ImagesCryptoAsset.assetSvgStockMicrosoft;
      case 'GOOG':
      case 'GOOGL':
        return ImagesCryptoAsset.assetSvgStockGoogle;
      case 'META':
        return ImagesCryptoAsset.assetSvgStockMeta;
      default:
        return null;
    }
  }

  /// 标题文案：公司名 + 代码，并追加设计稿中的 `.M` 后缀，例如「苹果 AAPL.M」
  /// 接口列表不返回公司名，公司名为空时只展示代码，避免标题前出现空格。
  String get _title => item.companyName.trim().isEmpty
      ? '${item.symbol}.M'
      : '${item.companyName} ${item.symbol}.M';

  /// 类型文案：拆股、合股带比例，现金派息直接显示名称
  String _typeText(BuildContext context) {
    final l10n = context.l10n();
    switch (item.type) {
      case MSXCorporateActionType.split:
        return l10n.corporate_action_type_split_ratio(item.ratio ?? '--');
      case MSXCorporateActionType.reverseSplit:
        return l10n
            .corporate_action_type_reverse_split_ratio(item.ratio ?? '--');
      case MSXCorporateActionType.cashDividend:
        return l10n.corporate_action_record_cash_dividend;
    }
  }

  /// 描述列表：先固定展示「类型」，再按记录携带的字段依次追加，缺失字段不展示。
  List<_RowData> _rows(BuildContext context) {
    final l10n = context.l10n();
    String shares(String value) => l10n.corporate_action_shares_value(value);
    return [
      _RowData(l10n.type, _typeText(context)),
      // 停牌窗口行：「开始 - 结束 ET」，缺失的一端是 —，窗口本身已经按美东格式化好
      if (item.suspendWindow != null)
        _RowData(
          l10n.corporate_action_field_suspend_window,
          '${item.suspendWindow} ET',
        ),
      if (item.snapshotShares != null)
        _RowData(
          l10n.corporate_action_field_snapshot_shares,
          shares(item.snapshotShares!),
        ),
      if (item.dividendPerShare != null)
        _RowData(
          l10n.corporate_action_field_dividend_per_share,
          '\$${item.dividendPerShare}',
        ),
      if (item.originalPayDate != null)
        _RowData(
          l10n.corporate_action_field_original_pay_date,
          '${item.originalPayDate} ET',
        ),
      ..._endedRows(context, shares),
    ];
  }

  /// 「已结束」列表专用字段：结束时间、变动结果、碎股补偿、实发和取消说明。
  /// 缺失字段不展示；没有「持仓变动」「预计实发」等提示条。
  List<_RowData> _endedRows(
    BuildContext context,
    String Function(String) shares,
  ) {
    final l10n = context.l10n();
    return [
      if (item.endDate != null) _RowData(l10n.end_time, item.endDate!),
      // 拆合股持仓变动结果：10.0000股>100.0000股
      if (item.resultSharesBefore != null && item.resultSharesAfter != null)
        _RowData(
          l10n.corporate_action_field_result,
          l10n.corporate_action_shares_change(
            item.resultSharesAfter!,
            item.resultSharesBefore!,
          ),
        ),
      // 合股碎股补偿：金额用成功色，带正号
      if (item.fractionalCompensation != null)
        _RowData(
          l10n.corporate_action_field_fractional_compensation,
          _signedAmount(item.fractionalCompensation!,
              item.fractionalCompensationCurrency),
          spans: [
            _ValueSpan(
              _signedAmount(item.fractionalCompensation!,
                  item.fractionalCompensationCurrency),
              success: true,
            ),
          ],
        ),
      // 现金派息实发：「实发 +105.00USDT」金额绿色，有预扣税时第二行补充说明
      if (item.actualPayout != null)
        _RowData(
          l10n.corporate_action_field_result,
          '',
          multiline: item.withholdingTaxPercent != null,
          spans: [
            _ValueSpan(l10n.corporate_action_actual_payout_label),
            _ValueSpan(
              _signedAmount(item.actualPayout!, item.actualPayoutCurrency,
                  spaced: false),
              success: true,
            ),
            if (item.withholdingTaxPercent != null)
              _ValueSpan(
                '\n${l10n.corporate_action_withholding_tax_note(item.withholdingTaxPercent!)}',
              ),
          ],
        ),
      // 已取消：说明行，原因文案走本地化
      if (item.cancelReason != null)
        _RowData(l10n.info, _cancelReasonText(context, item.cancelReason!)),
    ];
  }

  /// 取消原因对应的本地化说明文案
  String _cancelReasonText(
    BuildContext context,
    MSXCorporateActionCancelReason reason,
  ) {
    switch (reason) {
      case MSXCorporateActionCancelReason.upstreamCancelled:
        return context.l10n().corporate_action_cancel_note_upstream;
    }
  }

  /// 带正号的金额文本：非数字金额显示 `--`，零值不加符号，保持后端原始小数位。
  String _signedAmount(String amount, String? currency, {bool spaced = true}) {
    final parsed = Decimal.tryParse(amount.trim());
    if (parsed == null) return '--';
    final prefix = parsed > Decimal.zero ? '+' : '';
    final unit = (currency ?? '').trim().toUpperCase();
    if (unit.isEmpty) return '$prefix${amount.trim()}';
    return '$prefix${amount.trim()}${spaced ? ' ' : ''}$unit';
  }

  /// 底部说明文案：按记录携带的信息选择持仓变动、预计实发或上游核对中。
  String? _noteText(BuildContext context) {
    final l10n = context.l10n();
    if (item.positionBefore != null && item.positionAfter != null) {
      // 注意：生成的本地化方法按占位符名称字母序排参数，签名是 (after, before)
      return l10n.corporate_action_note_position_change(
        item.positionAfter!,
        item.positionBefore!,
      );
    }
    // 待派息：始终展示预计实发提示条；到账日缺失时显示 -。
    // 金额缺失时整段金额（含「+」和币种）直接显示 -，使用单独文案，不拼「+- USDT」
    if (item.status == MSXCorporateActionStatus.pendingDividend) {
      final amount = item.expectedPayout?.trim() ?? '';
      final date = item.expectedArrivalDate?.trim() ?? '';
      final arrival = date.isEmpty ? '-' : date;
      if (amount.isEmpty) {
        return l10n.corporate_action_note_expected_payout_no_amount(arrival);
      }
      return l10n.corporate_action_note_expected_payout(
        amount,
        item.expectedPayoutCurrency ?? '',
        arrival,
      );
    }
    // 兼容只带预计实发字段的记录（金额、到账日都有时同样展示）
    if (item.expectedPayout != null && item.expectedArrivalDate != null) {
      return l10n.corporate_action_note_expected_payout(
        item.expectedPayout!,
        item.expectedPayoutCurrency ?? '',
        item.expectedArrivalDate!,
      );
    }
    if (item.noteTone == MSXCorporateActionNoteTone.error) {
      return l10n.corporate_action_note_upstream_checking;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final note = _noteText(context);
    final rows = _rows(context);
    // 卡片容器：整体内边距 16，标题区、描述区与说明条垂直间距 12
    return Padding(
      key: ValueKey('corporate_action_item_${item.id}'),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题行：公司图标和名称靠左，状态标签靠右
          SizedBox(
            height: 24,
            child: Row(
              children: [
                MSXCorporateActionCompanyLogo(symbol: item.symbol),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: colors.textFirst.s16W500.copyWith(height: 1.3),
                  ),
                ),
                const SizedBox(width: 8),
                MSXCorporateActionStatusTag(
                  key: const ValueKey('corporate_action_status_tag'),
                  status: item.status,
                ),
              ],
            ),
          ),
          // 描述列表：标题与列表间距 8，行与行之间同样为 8
          for (final row in rows) ...[
            const SizedBox(height: 8),
            _DescriptionRow(
              label: row.label,
              value: row.value,
              spans: row.spans,
              multiline: row.multiline,
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 12),
            _NoteBar(tone: item.noteTone, text: note),
          ],
        ],
      ),
    );
  }
}

/// 描述列表的一行数据：左侧标签与右侧值。
///
/// [spans] 不为空时右侧按富文本分段展示（用于「实发 +105.00USDT」里金额单独着色）；
/// [multiline] 为 true 时右侧允许换行，行高随内容撑开（设计稿里带预扣税说明的一行高 36）。
class _RowData {
  const _RowData(this.label, this.value, {this.spans, this.multiline = false});

  final String label;
  final String value;
  final List<_ValueSpan>? spans;
  final bool multiline;
}

/// 右侧值的一个文字片段；[success] 为 true 时使用成功色（绿色）。
class _ValueSpan {
  const _ValueSpan(this.text, {this.success = false});

  final String text;
  final bool success;
}

/// 公司行动状态标签：20 高、圆角 2、12px 中粗文字；
/// 执行中为橙色，待派息为灰色，处理中为红色，已完成为绿色，已取消为灰色。
/// 列表卡片和详情页共用，颜色全部来自主题。
class MSXCorporateActionStatusTag extends StatelessWidget {
  const MSXCorporateActionStatusTag({super.key, required this.status});

  final MSXCorporateActionStatus status;

  MSXTagColor get _color {
    switch (status) {
      case MSXCorporateActionStatus.executing:
        return MSXTagColor.orange;
      case MSXCorporateActionStatus.pendingDividend:
        return MSXTagColor.black;
      case MSXCorporateActionStatus.processing:
        return MSXTagColor.red;
      case MSXCorporateActionStatus.completed:
        return MSXTagColor.green;
      case MSXCorporateActionStatus.cancelled:
        return MSXTagColor.gray;
    }
  }

  String _text(BuildContext context) {
    final l10n = context.l10n();
    switch (status) {
      case MSXCorporateActionStatus.executing:
        return l10n.corporate_action_status_executing;
      case MSXCorporateActionStatus.pendingDividend:
        return l10n.corporate_action_status_pending_dividend;
      case MSXCorporateActionStatus.processing:
        return l10n.corporate_action_status_processing;
      case MSXCorporateActionStatus.completed:
        return l10n.corporate_action_status_completed;
      case MSXCorporateActionStatus.cancelled:
        return l10n.corporate_action_status_cancelled;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MSXTag(
      size: MSXTagSize.medium,
      color: _color,
      weight: MSXTagWeight.medium,
      label: _text(context),
    );
  }
}

/// 24 圆形公司图标。
///
/// 优先使用 RWA 币种配置里的 logo（与行情、财报日历同一份数据，行情页已加载时直接复用，
/// 没有时只请求一次并带失败冷却）；配置里没有时使用项目内置的矢量图标，
/// 都没有时显示灰底首字母。网络图加载失败同样退回灰底首字母，不出现红叉。
class MSXCorporateActionCompanyLogo extends StatelessWidget {
  const MSXCorporateActionCompanyLogo({
    super.key,
    required this.symbol,
    this.directory,
  });

  final String symbol;

  /// 币种目录，测试注入假数据；生产使用全局共享实例。
  final MSXQuotaRwaCurrencyDirectory? directory;

  static const double size = 24;

  @override
  Widget build(BuildContext context) {
    // 只有这一个图标随币种配置到达而重建，不影响整张卡片
    return MSXQuotaRwaCurrencyBuilder(
      symbol: symbol,
      directory: directory,
      builder: (context, info) {
        final url = info?.logo?.trim() ?? '';
        if (url.isNotEmpty) {
          return SizedBox(
            key: const ValueKey('corporate_action_company_logo_network'),
            width: size,
            height: size,
            child: MSXJCNetWorkImage(
              url,
              isCircle: true,
              fit: BoxFit.cover,
              // 加载中和加载失败都显示首字母占位，避免空白或红叉
              placeholderWidget: _fallback(context),
            ),
          );
        }
        return _fallback(context);
      },
    );
  }

  /// 没有网络 logo 时的兜底：内置矢量图标，再不行显示灰底首字母
  Widget _fallback(BuildContext context) {
    final asset = MSXCorporateActionItemCard.logoAssetOf(symbol);
    if (asset != null) {
      return SvgPicture.asset(asset, width: size, height: size);
    }
    final colors = context.cvColors();
    return Container(
      key: const ValueKey('corporate_action_company_logo_fallback'),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.bgGray, shape: BoxShape.circle),
      child: Text(
        symbol.isEmpty ? '' : symbol[0].toUpperCase(),
        style: colors.textFirst.s12W500,
      ),
    );
  }
}

/// 描述行：高 18，左侧标签 14px 次要色，右侧值 14px 中粗右对齐。
class _DescriptionRow extends StatelessWidget {
  const _DescriptionRow({
    required this.label,
    required this.value,
    this.spans,
    this.multiline = false,
  });

  final String label;
  final String value;
  final List<_ValueSpan>? spans;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final valueStyle = colors.textFirst.s14W500.copyWith(height: 1.3);
    final Widget valueWidget;
    if (spans != null) {
      // 富文本值：按片段着色，金额用成功色，其余用主文字色；允许 \n 换行
      valueWidget = Text.rich(
        TextSpan(
          children: [
            for (final span in spans!)
              TextSpan(
                text: span.text,
                style: span.success
                    ? colors.textSuccess.s14W500.copyWith(height: 1.3)
                    : valueStyle,
              ),
          ],
        ),
        textAlign: TextAlign.end,
        style: valueStyle,
      );
    } else {
      valueWidget = Text(
        value,
        maxLines: multiline ? null : 1,
        overflow: multiline ? TextOverflow.visible : TextOverflow.ellipsis,
        textAlign: TextAlign.end,
        style: valueStyle,
      );
    }
    // 单行固定高 18；多行时随内容撑开并让标签顶部对齐
    final row = Row(
      crossAxisAlignment:
          multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: colors.textSecond.s14W400.copyWith(height: 1.3)),
        const SizedBox(width: 12),
        Flexible(child: valueWidget),
      ],
    );
    return multiline ? row : SizedBox(height: 18, child: row);
  }
}

/// 底部说明条：圆角 6，内边距 左右 12 上下 8，文案 12px（上下各 2 的行内边距）。
class _NoteBar extends StatelessWidget {
  const _NoteBar({required this.tone, required this.text});

  final MSXCorporateActionNoteTone tone;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final Color background;
    final Color foreground;
    switch (tone) {
      case MSXCorporateActionNoteTone.warning:
        background = colors.bgOrange;
        foreground = colors.textFirst;
        break;
      case MSXCorporateActionNoteTone.neutral:
        background = colors.layerCard;
        foreground = colors.textFirst;
        break;
      case MSXCorporateActionNoteTone.error:
        background = colors.bgRed;
        foreground = colors.textError;
    }
    return Container(
      key: const ValueKey('corporate_action_note_bar'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(text, style: foreground.s12W400.copyWith(height: 1.3)),
      ),
    );
  }
}
