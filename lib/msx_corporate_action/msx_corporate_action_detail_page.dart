import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_detail_controller.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_routers.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_item_card.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// 公司行动详情页（Figma「详情」）：从进行中、已结束列表点击记录进入。
///
/// 结构：标题栏（居中「公司行动详情」+ 右侧规则图标）→ 内容区：
/// 1. 顶部一行（上下内边距 8）：24 公司图标 + 20px 中粗「公司名 代码.M」，右侧状态标签；
/// 2. 下方圆角 8 的次级背景卡片，内边距 16，行间距 16，每行左侧 14px 次要色标签、右侧 14px 中粗值。
///
/// 详情字段按类型和状态决定（拆股、合股、现金派息各一套），缺失的字段不展示。
class MSXCorporateActionDetailPage extends StatefulWidget {
  const MSXCorporateActionDetailPage({
    super.key,
    required this.item,
    this.repository,
  });

  /// 列表传入的记录：先用它展示，再请求详情接口刷新
  final MSXCorporateActionItem item;

  /// 测试可注入仓库；为空时使用真实接口
  final MSXCorporateActionRepository? repository;

  @override
  State<MSXCorporateActionDetailPage> createState() =>
      _MSXCorporateActionDetailPageState();

  /// 按类型和状态生成详情行；每行的值可带强调色或富文本。
  @visibleForTesting
  static List<MSXCorporateActionDetailRow> buildRows(
    BuildContext context,
    MSXCorporateActionItem item,
  ) {
    final l10n = context.l10n();
    // 详情数据为空时只展示「类型」等已知信息，不展示空行
    final d = item.detail ?? const MSXCorporateActionDetail();
    // 没有值时返回 null，由 _row 统一显示占位 -
    String? shares(String? v, {bool spaced = false}) => v == null
        ? null
        : (spaced
            ? '${_groupDigits(v)} ${l10n.corporate_action_shares_unit}'
            : l10n.corporate_action_shares_value(_groupDigits(v)));
    String? usd(String? v) => v == null ? null : '\$$v USD';
    final rows = <MSXCorporateActionDetailRow>[];

    switch (item.type) {
      case MSXCorporateActionType.split:
        rows.addAll([
          _row(l10n.type, l10n.corporate_action_type_split),
          _row(l10n.corporate_action_detail_split_ratio, item.ratio),
          _row(l10n.corporate_action_detail_snapshot_time, d.snapshotTime),
          _row(l10n.corporate_action_detail_shares_before,
              shares(d.sharesBefore)),
          _row(
              l10n.corporate_action_detail_shares_after, shares(d.sharesAfter)),
          _row(l10n.corporate_action_detail_avg_cost_before,
              usd(d.avgCostBefore)),
          _row(
              l10n.corporate_action_detail_avg_cost_after, usd(d.avgCostAfter)),
          _row(l10n.corporate_action_detail_ex_date_et, d.exDate),
          _row(
            l10n.corporate_action_detail_suspend_window_et,
            d.suspendWindow,
          ),
        ]);
        break;
      case MSXCorporateActionType.reverseSplit:
        rows.addAll([
          _row(l10n.type, l10n.corporate_action_type_reverse_split),
          _row(l10n.corporate_action_detail_reverse_split_ratio, item.ratio),
          _row(l10n.corporate_action_detail_snapshot_time, d.snapshotTime),
          _row(l10n.corporate_action_detail_shares_before,
              shares(d.sharesBefore, spaced: true)),
          _row(l10n.corporate_action_detail_whole_shares_after,
              shares(d.wholeSharesAfter)),
          _row(l10n.corporate_action_detail_fractional_shares,
              shares(d.fractionalShares)),
          _row(l10n.corporate_action_detail_fractional_price,
              usd(d.fractionalReferencePrice)),
          _row(
            l10n.corporate_action_detail_fractional_amount,
            // 碎股补偿金额按设计稿使用普通文字色，不带成功色
            _signed(d.fractionalCompensation, d.fractionalCompensationCurrency),
          ),
          _row(l10n.corporate_action_detail_ex_date_et, d.exDate),
        ]);
        break;
      case MSXCorporateActionType.cashDividend:
        rows.addAll([
          _row(l10n.type, l10n.corporate_action_record_cash_dividend),
          _row(l10n.corporate_action_detail_snapshot_shares,
              shares(d.snapshotShares)),
          _row(l10n.corporate_action_field_dividend_per_share,
              usd(d.dividendPerShare)),
          _row(l10n.corporate_action_detail_gross_dividend,
              usd(d.grossDividend)),
          // 预扣税行始终展示：税率缺失时标题不带括号和百分比，税额缺失时值写 -
          _row(
            item.withholdingTaxPercent == null
                ? l10n.corporate_action_detail_withholding_rate_unknown
                : l10n.corporate_action_detail_withholding_rate(
                    item.withholdingTaxPercent!),
            d.withholdingTaxAmount == null
                ? null
                : '-\$${d.withholdingTaxAmount} USD',
            tone: MSXCorporateActionDetailTone.error,
          ),
          _row(
            l10n.corporate_action_detail_expected_payout,
            _signed(d.expectedPayout, d.expectedPayoutCurrency),
            tone: MSXCorporateActionDetailTone.success,
          ),
          _row(l10n.corporate_action_detail_ex_dividend_date_et, d.exDate),
          _row(l10n.corporate_action_detail_pay_date_et, d.payDate),
          // 到账时间：只有已完成的派息有这一行；已完成但接口没有到账时间时显示 -
          if (item.status == MSXCorporateActionStatus.completed)
            _row(l10n.corporate_action_detail_arrival_time, d.arrivedAt),
        ]);
        break;
    }
    return rows;
  }

  /// 没有值时的占位符
  static const placeholder = '-';

  /// 一行详情：值为空或只有空白时显示占位 -，并使用主文字色，
  /// 避免空值被染成红色（扣税）或绿色（入账）。
  static MSXCorporateActionDetailRow _row(
    String label,
    String? value, {
    MSXCorporateActionDetailTone tone = MSXCorporateActionDetailTone.normal,
  }) {
    final text = value?.trim() ?? '';
    final empty = text.isEmpty;
    return MSXCorporateActionDetailRow(
      label: label,
      value: empty ? placeholder : text,
      tone: empty ? MSXCorporateActionDetailTone.normal : tone,
    );
  }

  /// 带正号的金额（金额与币种之间一个空格）：非法金额返回 `--`，零值不加符号；
  /// 空值返回 null 让该行不展示。使用 [Decimal] 校验，保留后端原始小数位。
  static String? _signed(String? amount, String? currency) {
    if (amount == null) return null;
    final parsed = Decimal.tryParse(amount.trim());
    if (parsed == null) return '--';
    final prefix = parsed > Decimal.zero ? '+' : '';
    final unit = (currency ?? '').trim().toUpperCase();
    return unit.isEmpty
        ? '$prefix${amount.trim()}'
        : '$prefix${amount.trim()} $unit';
  }

  /// 为整数部分加千分位（设计稿「1,000.0000股」）；非法数字原样返回，不改小数位。
  static String _groupDigits(String value) {
    final raw = value.trim();
    if (Decimal.tryParse(raw) == null) return raw;
    final negative = raw.startsWith('-');
    final body = negative ? raw.substring(1) : raw;
    final parts = body.split('.');
    final integer = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    return '${negative ? '-' : ''}$integer${parts.length > 1 ? '.${parts[1]}' : ''}';
  }
}

class _MSXCorporateActionDetailPageState
    extends State<MSXCorporateActionDetailPage> {
  /// 页面级状态：随页面创建、销毁时释放，不注册到全局依赖。
  /// 同一个页面被换成另一条记录时重新创建，避免继续显示上一条记录。
  late MSXCorporateActionDetailController _controller = _createController();

  MSXCorporateActionDetailController _createController() =>
      MSXCorporateActionDetailController(
        recordId: widget.item.id,
        initial: widget.item,
        repository: widget.repository,
      );

  @override
  void didUpdateWidget(covariant MSXCorporateActionDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.repository != widget.repository) {
      _controller.dispose();
      _controller = _createController();
      _controller.load();
    }
  }

  @override
  void initState() {
    super.initState();
    // 进入页面后请求详情；列表传入了记录时是静默刷新，不影响已展示的内容
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.load();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      // 标题栏：返回箭头 + 居中标题 + 右侧 20px 规则图标（与列表页一致，点击进入规则说明）
      appBar: MSXJCAppBar(
        title: l10n.corporate_action_detail_title,
        actions: [
          GestureDetector(
            key: const ValueKey('corporate_action_detail_rule_button'),
            behavior: HitTestBehavior.opaque,
            onTap: () => MSXCorporateActionRouters.openRules(context),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: SvgPicture.asset(
                ImagesIconAsset.assetSvgQuestion,
                width: 20,
                height: 20,
                colorFilter:
                    ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
      // 内容区：只监听详情状态，加载中、失败、记录不存在时展示对应状态，其余沿用原结构
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final item = _controller.item;
    if (item != null) {
      final rows = MSXCorporateActionDetailPage.buildRows(context, item);
      // 详情请求在途且还没有详情字段：卡片值位置显示骨架，不显示一排「-」
      final skeleton = _controller.showDetailSkeleton;
      // 内容区：字段较多或多语言文案变长时可滚动
      return SingleChildScrollView(
        key: const ValueKey('corporate_action_detail_scroll'),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailHeader(item: item),
            const SizedBox(height: 12),
            skeleton
                ? _DetailCardSkeleton(rows: rows)
                : _DetailCard(rows: rows),
          ],
        ),
      );
    }
    final l10n = context.l10n();
    switch (_controller.kind) {
      case MSXCorporateActionDetailLoadKind.notFound:
        // 记录不存在或不属于当前用户：统一提示，不提供重试
        return Padding(
          key: const ValueKey('corporate_action_detail_not_found'),
          padding: const EdgeInsets.only(top: 80),
          child: MSXEmpty(
            type: MSXEmptyType.search,
            size: MSXEmptySize.small,
            // 复用已有的「暂无数据」词条，不新增本地化文案
            title: l10n.no_data,
            showDescription: false,
            showButton: false,
          ),
        );
      case MSXCorporateActionDetailLoadKind.failed:
        return Padding(
          key: const ValueKey('corporate_action_detail_failed'),
          padding: const EdgeInsets.only(top: 80),
          child: MSXEmpty(
            type: MSXEmptyType.network,
            size: MSXEmptySize.small,
            title: l10n.wallet_new_funding_load_failed,
            showDescription: false,
            buttonLabel: l10n.reload_again,
            onButtonTap: _controller.load,
          ),
        );
      case MSXCorporateActionDetailLoadKind.loading:
      case MSXCorporateActionDetailLoadKind.ready:
        // 加载中：没有任何记录可展示，头部和卡片都用骨架（样式同行情页列表骨架）
        return const SingleChildScrollView(
          key: ValueKey('corporate_action_detail_loading'),
          physics: NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(16),
          child: _DetailLoadingSkeleton(),
        );
    }
  }
}

/// 详情行的值颜色语义。
enum MSXCorporateActionDetailTone {
  /// 主文字色
  normal,

  /// 成功色（绿色，入账金额）
  success,

  /// 错误色（红色，扣税金额）
  error,
}

/// 详情页的一行数据：左侧标签与右侧值。
class MSXCorporateActionDetailRow {
  const MSXCorporateActionDetailRow({
    required this.label,
    required this.value,
    this.tone = MSXCorporateActionDetailTone.normal,
  });

  final String label;
  final String value;
  final MSXCorporateActionDetailTone tone;
}

/// 顶部一行：24 公司图标 + 20px 中粗标题，右侧状态标签；上下内边距 8。
class _DetailHeader extends StatelessWidget {
  const _DetailHeader({required this.item});

  final MSXCorporateActionItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          MSXCorporateActionCompanyLogo(symbol: item.symbol),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              // 公司名为空（接口列表不返回）时只展示代码
              item.companyName.trim().isEmpty
                  ? '${item.symbol}.M'
                  : '${item.companyName} ${item.symbol}.M',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: colors.textFirst.s20W500.copyWith(height: 1.3),
            ),
          ),
          const SizedBox(width: 8),
          MSXCorporateActionStatusTag(
            key: const ValueKey('corporate_action_detail_status_tag'),
            status: item.status,
          ),
        ],
      ),
    );
  }
}

/// 详情卡片：次级背景、圆角 8、内边距 16，行与行之间 16。
class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.rows});

  final List<MSXCorporateActionDetailRow> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Container(
      key: const ValueKey('corporate_action_detail_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgSecond,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _DetailRow(row: rows[i]),
          ],
        ],
      ),
    );
  }
}

/// 一行：左侧 14px 次要色标签，右侧 14px 中粗值（可带强调色），两端对齐。
class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.row});

  final MSXCorporateActionDetailRow row;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final Color valueColor;
    switch (row.tone) {
      case MSXCorporateActionDetailTone.success:
        valueColor = colors.textSuccess;
        break;
      case MSXCorporateActionDetailTone.error:
        valueColor = colors.textError;
        break;
      case MSXCorporateActionDetailTone.normal:
        valueColor = colors.textFirst;
        break;
    }
    // 两侧都允许收缩换行：长语言（如西班牙语）的标签在小屏上会很长，
    // 标签不收缩会把值挤出屏幕。值占剩余空间，标签优先显示完整。
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          flex: 3,
          child: Text(
            row.label,
            style: colors.textSecond.s14W400.copyWith(height: 1.3),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          flex: 4,
          child: Text(
            row.value,
            textAlign: TextAlign.end,
            style: valueColor.s14W500.copyWith(height: 1.3),
          ),
        ),
      ],
    );
  }
}

/// 骨架闪烁效果，与行情页列表骨架一致：分割线色 0.3 到 0.1 透明度，周期 1200ms。
ShimmerEffect _skeletonEffect(BuildContext context) => ShimmerEffect(
      baseColor: context.cvColors().divideSecondLine.withValues(alpha: 0.3),
      highlightColor:
          context.cvColors().divideSecondLine.withValues(alpha: 0.1),
      duration: const Duration(milliseconds: 1200),
    );

/// 骨架占位块，颜色与行情页列表骨架一致。
Widget _skeletonBlock(
  BuildContext context, {
  required double width,
  required double height,
  double radius = 4,
}) =>
    Skeleton.leaf(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: context.cvColors().divideSecondLine,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );

/// 详情字段骨架：保留真实的行标签，只把右侧的值替换成闪烁占位块。
/// 字段个数和标签与加载完成后的卡片一致，避免加载完成时整体跳动。
class _DetailCardSkeleton extends StatelessWidget {
  const _DetailCardSkeleton({required this.rows});

  final List<MSXCorporateActionDetailRow> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Skeletonizer(
      enabled: true,
      effect: _skeletonEffect(context),
      child: Container(
        key: const ValueKey('corporate_action_detail_card_skeleton'),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.bgSecond,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    // 行标题保持真实文字，只有右侧数值走骨架。
                    child: Skeleton.keep(
                      child: Text(
                        rows[i].label,
                        style: colors.textSecond.s14W400.copyWith(height: 1.3),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _skeletonBlock(context, width: 80, height: 16),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 没有任何记录可展示时的整页骨架：头部（图标、名称、状态）加 8 行字段。
class _DetailLoadingSkeleton extends StatelessWidget {
  const _DetailLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Skeletonizer(
      enabled: true,
      effect: _skeletonEffect(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头部：24 图标 + 名称 + 状态标签
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                _skeletonBlock(context, width: 24, height: 24, radius: 12),
                const SizedBox(width: 8),
                _skeletonBlock(context, width: 140, height: 20),
                const Spacer(),
                _skeletonBlock(context, width: 48, height: 20),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 字段卡片：标签和值都是占位块
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.bgSecond,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                for (var i = 0; i < 8; i++) ...[
                  if (i > 0) const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _skeletonBlock(context, width: 96, height: 16),
                      _skeletonBlock(context, width: 80, height: 16),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
