import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:flutter/services.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 全球速汇 - 最后一步第一页：转账记录已生成页面
///
/// 严格对齐设计稿 `速汇转账记录已生成.png`：
/// 1. 顶部导航栏展示“全球速汇”标题，下方展示 3 个步骤全部完成（全黑圆圈 + 白色对勾 ✓）的流程指示器
/// 2. 状态头部使用处理中 `ImagesXcardAsset.assetSvgPending` 图标，配“转账记录已生成”主标题与双行副标题
/// 3. 汇款摘要卡片展示：汇款金额、预计到账金额、交易汇率、手续费、状态、免责说明，以及卡片内“查看本次转账详情”胶囊按钮
/// 4. 点击“查看本次转账详情”跳转至第二页 `MSXGlobalTransferDetailPage`（`速汇汇款处理APP.png`）
/// 5. 底部提供“返回全球速汇”与“查看转账记录”双胶囊按钮，点击均重置回全球速汇第一步页面
class MSXGlobalTransferResultPage extends StatefulWidget {
  final String merchantOrderNo;
  final Map<String, dynamic>? initialDetail;
  final MSXGlobalTransferRepository? repository;

  const MSXGlobalTransferResultPage({
    Key? key,
    required this.merchantOrderNo,
    this.initialDetail,
    this.repository,
  }) : super(key: key);

  @override
  State<MSXGlobalTransferResultPage> createState() =>
      _MSXGlobalTransferResultPageState();
}

class _MSXGlobalTransferResultPageState
    extends State<MSXGlobalTransferResultPage> {
  late final MSXGlobalTransferRepository _repository;
  Map<String, dynamic> detail = {};
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MSXGlobalTransferRepository();
    // 先从当前控制器快照及传入初始数据构建保底详情，确保页面即时完整呈现
    detail = _buildFallbackDetail(
      merchantOrderNo: widget.merchantOrderNo,
      initial: widget.initialDetail,
    );
    _fetchDetail();
  }

  /// 拉取汇款订单详情并与本地快照合并
  Future<void> _fetchDetail() async {
    if (widget.merchantOrderNo.isEmpty) {
      return;
    }
    try {
      final res = await _repository.getTransactionDetail({
        'merchantOrderNo': widget.merchantOrderNo,
      });
      if (!mounted) return;
      if (res != null && res is Map) {
        setState(() {
          final fetched = Map<String, dynamic>.from(res);
          fetched.forEach((key, value) {
            if (value != null && value.toString().isNotEmpty) {
              detail[key] = value;
            }
          });
        });
      }
    } catch (e) {
      // 网络或接口异常时记录上下文日志并保留控制器快照数据，保障结果页与详情页正常展示与流转
      debugPrint(
        '[MSXGlobalTransferResultPage] _fetchDetail error: ${e.runtimeType}',
      );
    }
  }

  /// 重置控制器至步骤一并返回全球速汇第一步页面
  void _backToGlobalTransferStepOne(BuildContext context) {
    _resetGlobalTransferControllerToStepOne();
    if (!mounted) return;

    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
      return;
    }

    // 若当前结果页作为根页面或通过替换路由进入，则通过 GoRouter.maybeOf 探测并跳转回全球速汇主页
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/global-transfer');
    } else {
      nav.pushReplacement(
        MSXPerformancePageRoute(
          builder: (_) => const MSXGlobalTransferPage(),
        ),
      );
    }
  }

  /// 点击“查看本次转账详情”跳转至第二个页面（转账详情页）
  Future<void> _openTransferDetailPage(BuildContext context) async {
    final shouldReturnHome = await Navigator.of(context).push<bool>(
      MSXPerformancePageRoute(
        builder: (_) => MSXGlobalTransferDetailPage(
          merchantOrderNo: widget.merchantOrderNo,
          initialDetail: Map<String, dynamic>.from(detail),
          repository: _repository,
        ),
      ),
    );
    // 若在第二个页面点击了“我知道了”，则同步退回全球速汇第一步页面
    if (shouldReturnHome == true && context.mounted) {
      _backToGlobalTransferStepOne(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _isDarkTheme(context);
    final colors = _resolveColors(context);
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: AppBar(
        title: Text(
          MSXGlobalTransferStrings.tr(context, 'global_transfer'),
          style: context.font18().copyWith(
                fontWeight: MSXFontWeightXT.bold,
                color: colors.textFirst,
              ),
        ),
        centerTitle: true,
        backgroundColor: colors.bgFirst,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: colors.textFirst,
          ),
          onPressed: () => _backToGlobalTransferStepOne(context),
        ),
      ),
      // 主体区域：顶部三步全完成进度条 + 居中成功图标与标题 + 汇款摘要卡片（内嵌查看本次转账详情按钮）
      body: Column(
        children: [
          _buildCompletedStepsHeader(context),
          Expanded(
            child: isLoading
                ? const Center(child: MSXLogoLoadingIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 24),
                    child: Column(
                      children: [
                        _buildStatusHeader(context),
                        const SizedBox(height: 28),
                        _buildRemittanceSummaryCard(context),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
          ),
        ],
      ),
      // 底部固定双胶囊操作栏：左侧“返回全球速汇”，右侧“查看转账记录”，点击均回到全球速汇第一步页面
      bottomNavigationBar: Container(
        color: colors.bgFirst,
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 8,
          bottom: bottomPadding > 0 ? bottomPadding : 16,
        ),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  key: const Key('back_to_global_transfer_btn'),
                  onPressed: () => _backToGlobalTransferStepOne(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark
                        ? const Color(0xFF2B2E33)
                        : const Color(0xFFF2F4F6),
                    foregroundColor: colors.textFirst,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    MSXGlobalTransferStrings.tr(
                        context, 'back_to_global_transfer'),
                    style: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.medium,
                          color: colors.textFirst,
                        ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  key: const Key('view_transfer_history_btn'),
                  onPressed: () => _backToGlobalTransferStepOne(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.textFirst,
                    foregroundColor: colors.bgFirst,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    MSXGlobalTransferStrings.tr(
                        context, 'view_transfer_history'),
                    style: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.bold,
                          color: colors.bgFirst,
                        ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 解析当前上下文是否为深色模式（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
  bool _isDarkTheme(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
    }
    return Theme.of(context).brightness == Brightness.dark ||
        MSXAppInfoManager().isDark() ||
        Get.isDarkMode;
  }

  MSXColors _resolveColors(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors;
    }
    return _isDarkTheme(context) ? MSXColors.dark() : MSXColors.light();
  }

  /// 构建顶部 3 步全完成流程指示器（对齐双主题模式：3 个圆圈为激活色实心圆 + 反色对勾 ✓，第 3 步文字高亮加粗）
  Widget _buildCompletedStepsHeader(BuildContext context) {
    final stepTitles = [
      MSXGlobalTransferStrings.tr(context, 'step_currency_and_rate'),
      MSXGlobalTransferStrings.tr(context, 'step_remittance_info'),
      MSXGlobalTransferStrings.tr(context, 'step_generate_records'),
    ];
    final isDark = _isDarkTheme(context);
    final colors = _resolveColors(context);
    final activeColor = colors.textFirst;
    final checkIconColor =
        isDark ? const Color(0xFF0D0E0F) : const Color(0xFFF2F4F6);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(stepTitles.length, (index) {
          final isLastStep = index == stepTitles.length - 1;

          return Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 2,
                        color: index == 0 ? Colors.transparent : activeColor,
                      ),
                    ),
                    Container(
                      key: Key('global_transfer_result_step_circle_$index'),
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: activeColor,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check,
                        size: 14,
                        color: checkIconColor,
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 2,
                        color: isLastStep ? Colors.transparent : activeColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  stepTitles[index],
                  textAlign: TextAlign.center,
                  style: context.font13().copyWith(
                        fontWeight:
                            isLastStep ? FontWeight.w600 : FontWeight.normal,
                        color: isLastStep
                            ? colors.textFirst
                            : colors.textThird,
                      ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  /// 构建第一页状态头部：使用处理中 `ImagesXcardAsset.assetSvgPending` 图标
  Widget _buildStatusHeader(BuildContext context) {
    final colors = _resolveColors(context);
    return Column(
      children: [
        SvgPicture.asset(
          ImagesXcardAsset.assetSvgPending,
          width: 72,
          height: 72,
        ),
        const SizedBox(height: 20),
        Text(
          MSXGlobalTransferStrings.tr(context, 'transfer_record_generated'),
          style: context.font20().copyWith(
                fontWeight: MSXFontWeightXT.bold,
                color: colors.textFirst,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          MSXGlobalTransferStrings.tr(
              context, 'transfer_record_generated_subtitle'),
          style: context.font14().copyWith(
                color: const Color(0xFF86909C),
                height: 1.5,
              ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// 构建汇款摘要卡片及卡片内“查看本次转账详情”跳转按钮（严格对齐 `速汇转账记录已生成.png`）
  Widget _buildRemittanceSummaryCard(BuildContext context) {
    final isDark = _isDarkTheme(context);
    final colors = _resolveColors(context);
    // 字段缺失时安全回退为 '--'，禁止使用写死的演示币种、金额或汇率误导用户
    final sendCurrency = _nonEmpty(detail['sendCurrency'], fallback: '');
    final payoutCurrency = _nonEmpty(detail['payoutCurrency'], fallback: '');
    final remittanceAmountText =
        _formatAmountWithCurrency(detail['sendAmount'], sendCurrency);
    final receivedAmountText =
        _formatAmountWithCurrency(detail['transferAmount'], payoutCurrency);
    final exchangeRateText = MSXGlobalTransferController.formatExchangeRate(
      rawRate: detail['exchangeRate'],
      sendCurrency: sendCurrency,
      payoutCurrency: payoutCurrency,
    );
    final feeText = _formatAmountWithCurrency(detail['fee'], sendCurrency);
    final statusLabel = _resolveStatusText(context, detail['status']);

    return Container(
      key: const Key('global_transfer_remittance_summary_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2026) : const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            MSXGlobalTransferStrings.tr(context, 'remittance_summary'),
            style: context.font16().copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.textFirst,
                ),
          ),
          const SizedBox(height: 16),
          _buildSummaryRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'remittance_amount'),
            remittanceAmountText,
          ),
          const SizedBox(height: 12),
          _buildSummaryRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'estimated_received_amount'),
            receivedAmountText,
          ),
          const SizedBox(height: 12),
          _buildSummaryRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'transaction_exchange_rate'),
            exchangeRateText,
          ),
          const SizedBox(height: 12),
          _buildSummaryRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'fee'),
            feeText,
          ),
          const SizedBox(height: 12),
          _buildSummaryRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'status'),
            statusLabel,
          ),
          const SizedBox(height: 12),
          Text(
            MSXGlobalTransferStrings.tr(context, 'summary_disclaimer'),
            style: context.font13().copyWith(
                  color: const Color(0xFF86909C),
                  fontWeight: MSXFontWeightXT.regular,
                ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              key: const Key('view_this_transfer_detail_btn'),
              onPressed: () => _openTransferDetailPage(context),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isDark ? const Color(0xFF2B2E33) : const Color(0xFFEDEFF2),
                foregroundColor: colors.textFirst,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                elevation: 0,
              ),
              child: Text(
                MSXGlobalTransferStrings.tr(
                    context, 'view_this_transfer_detail'),
                style: context.font14().copyWith(
                      fontWeight: FontWeight.w500,
                      color: colors.textFirst,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建摘要卡片内的单行键值项
  Widget _buildSummaryRow(BuildContext context, String label, String value) {
    final colors = _resolveColors(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.font14().copyWith(
                color: const Color(0xFF86909C),
                fontWeight: MSXFontWeightXT.regular,
              ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: context.font14().copyWith(
                  fontWeight: FontWeight.w500,
                  color: colors.textFirst,
                ),
          ),
        ),
      ],
    );
  }
}

/// 全球速汇 - 最后一步第二页：转账详情页面
///
/// 严格对齐设计稿 `速汇汇款处理APP.png`：
/// 1. 顶部导航栏展示“转账详情”标题与左侧返回箭头
/// 2. 状态头部使用处理中 `ImagesXcardAsset.assetSvgPending` 图标，配“处理中”与“汇款处理中，请耐心等待”
/// 3. 平铺展示 11 项交易要素明细：付款人、收款人、收款人账号（4位横杠分组）、收款银行、汇款金额、预计到账金额、交易汇率、手续费、交易参考号（带复制图标）、汇款用途、交易日期
/// 4. 底部提供全宽黑色胶囊按钮“我知道了”，点击回到全球速汇第一步页面
class MSXGlobalTransferDetailPage extends StatefulWidget {
  final String merchantOrderNo;
  final Map<String, dynamic>? initialDetail;
  final MSXGlobalTransferRepository? repository;

  const MSXGlobalTransferDetailPage({
    Key? key,
    required this.merchantOrderNo,
    this.initialDetail,
    this.repository,
  }) : super(key: key);

  @override
  State<MSXGlobalTransferDetailPage> createState() =>
      _MSXGlobalTransferDetailPageState();
}

class _MSXGlobalTransferDetailPageState
    extends State<MSXGlobalTransferDetailPage> {
  late final MSXGlobalTransferRepository _repository;
  Map<String, dynamic> detail = {};

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MSXGlobalTransferRepository();
    detail = _buildFallbackDetail(
      merchantOrderNo: widget.merchantOrderNo,
      initial: widget.initialDetail,
    );
    _fetchDetail();
  }

  /// 拉取最新订单详情以更新状态与字段
  Future<void> _fetchDetail() async {
    if (widget.merchantOrderNo.isEmpty) return;
    try {
      final res = await _repository.getTransactionDetail({
        'merchantOrderNo': widget.merchantOrderNo,
      });
      if (!mounted) return;
      if (res != null && res is Map) {
        setState(() {
          final fetched = Map<String, dynamic>.from(res);
          fetched.forEach((key, value) {
            if (value != null && value.toString().isNotEmpty) {
              detail[key] = value;
            }
          });
        });
      }
    } catch (e) {
      // 记录非敏感上下文并保留初始快照详情
      debugPrint(
        '[MSXGlobalTransferDetailPage] _fetchDetail error: ${e.runtimeType}',
      );
    }
  }

  /// 复制交易参考号至系统剪贴板并提示复制成功
  void _copyReferenceNo(BuildContext context, String text) {
    if (text.isEmpty || text == '--') return;
    Clipboard.setData(ClipboardData(text: text));
    XCMToast.message(MSXGlobalTransferStrings.tr(context, 'copy_success'));
  }

  /// 点击“我知道了”按钮：重置全球速汇控制器至第一步并返回全球速汇第一步页面
  void _handleKnowItTap(BuildContext context) {
    _resetGlobalTransferControllerToStepOne();
    if (!mounted) return;

    final nav = Navigator.of(context);
    if (nav.canPop()) {
      // 返回 true 通知上一页（转账记录已生成页）同步退回全球速汇第一步页面
      nav.pop(true);
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/global-transfer');
    } else {
      nav.pushReplacement(
        MSXPerformancePageRoute(
          builder: (_) => const MSXGlobalTransferPage(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    // 字段缺失时安全展示 '--'，避免资金详情页出现硬编码的示例数值
    final sendCurrency = _nonEmpty(detail['sendCurrency'], fallback: '');
    final payoutCurrency = _nonEmpty(detail['payoutCurrency'], fallback: '');
    final remittanceAmountText =
        _formatAmountWithCurrency(detail['sendAmount'], sendCurrency);
    final receivedAmountText =
        _formatAmountWithCurrency(detail['transferAmount'], payoutCurrency);
    final feeText = _formatAmountWithCurrency(detail['fee'], sendCurrency);
    final payerName = _extractPayerName(detail);
    final payeeName = _extractPayeeName(detail);
    final payeeAccount = _formatAccountWithHyphen(_extractPayeeAccount(detail));
    final bankName = _extractBankName(detail);
    final exchangeRateText = MSXGlobalTransferController.formatExchangeRate(
      rawRate: detail['exchangeRate'],
      sendCurrency: sendCurrency,
      payoutCurrency: payoutCurrency,
    );
    final referenceNo = _nonEmpty(
      detail['merchantOrderNo'] ?? detail['orderNo'] ?? widget.merchantOrderNo,
      fallback: '--',
    );
    final purposeText = _extractPurposeText(context, detail);
    final tradeDate =
        _formatDateTime(detail['createTime'] ?? detail['tradeTime']);

    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: AppBar(
        title: Text(
          MSXGlobalTransferStrings.tr(context, 'transfer_detail_title'),
          style: context.font18().copyWith(
                fontWeight: MSXFontWeightXT.bold,
                color: context.cvColors().textFirst,
              ),
        ),
        centerTitle: true,
        backgroundColor: context.cvColors().bgFirst,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: context.cvColors().textFirst,
          ),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      // 详情主体区域：顶部注册成功同款图标 + 状态标题与副标题 + 11 项平铺交易要素明细
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          children: [
            _buildDetailStatusHeader(context),
            const SizedBox(height: 32),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'payer'),
              payerName,
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'payee'),
              payeeName,
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'payee_account'),
              payeeAccount,
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'payee_bank'),
              bankName,
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'remittance_amount'),
              remittanceAmountText,
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'estimated_received_amount'),
              receivedAmountText,
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'transaction_exchange_rate'),
              exchangeRateText,
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'fee'),
              feeText,
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'transaction_reference'),
              referenceNo,
              showCopy: true,
              onCopy: () => _copyReferenceNo(context, referenceNo),
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'remittance_purpose'),
              purposeText,
            ),
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'transaction_date'),
              tradeDate,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
      // 底部固定主操作栏：全宽黑色胶囊按钮“我知道了”，点击返回全球速汇第一步页面
      bottomNavigationBar: Container(
        color: context.cvColors().bgFirst,
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 8,
          bottom: bottomPadding > 0 ? bottomPadding : 16,
        ),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            key: const Key('detail_know_it_btn'),
            onPressed: () => _handleKnowItTap(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.cvColors().textFirst,
              foregroundColor: context.cvColors().bgFirst,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              elevation: 0,
            ),
            child: Text(
              MSXGlobalTransferStrings.tr(context, 'know_it'),
              style: context.font16().copyWith(
                    fontWeight: MSXFontWeightXT.bold,
                    color: context.cvColors().bgFirst,
                  ),
            ),
          ),
        ),
      ),
    );
  }

  /// 构建第二页状态头部：使用处理中 `ImagesXcardAsset.assetSvgPending` 图标
  Widget _buildDetailStatusHeader(BuildContext context) {
    final title = _resolveStatusText(context, detail['status']);
    final subtitle = _resolveStatusSubtitle(context, detail['status']);

    return Column(
      children: [
        SvgPicture.asset(
          ImagesXcardAsset.assetSvgPending,
          width: 72,
          height: 72,
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: context.font20().copyWith(
                fontWeight: MSXFontWeightXT.bold,
                color: context.cvColors().textFirst,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: context.font14().copyWith(
                color: const Color(0xFF86909C),
              ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// 构建详情页平铺单行要素（支持右侧附带复制按钮）
  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value, {
    bool showCopy = false,
    VoidCallback? onCopy,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: context.font14().copyWith(
                  color: const Color(0xFF86909C),
                  fontWeight: MSXFontWeightXT.regular,
                ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: context.font14().copyWith(
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst,
                        ),
                  ),
                ),
                if (showCopy && value.isNotEmpty && value != '--') ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    key: const Key('copy_reference_no_btn'),
                    onTap: onCopy,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: SvgPicture.asset(
                        'assets/msxImage/msx_xcard_copy.svg',
                        width: 15,
                        height: 15,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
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

/// 将全球速汇控制器重置回第一步页面
void _resetGlobalTransferControllerToStepOne() {
  if (Get.isRegistered<MSXGlobalTransferController>()) {
    Get.find<MSXGlobalTransferController>().resetToStepOne();
  }
}

/// 从控制器当前录入快照与传入参数组装保底订单详情数据
Map<String, dynamic> _buildFallbackDetail({
  required String merchantOrderNo,
  Map<String, dynamic>? initial,
}) {
  final Map<String, dynamic> map = {};
  if (Get.isRegistered<MSXGlobalTransferController>()) {
    final ctrl = Get.find<MSXGlobalTransferController>();
    final currency = ctrl.selectedCurrency.value;
    final payer = ctrl.selectedPayer.value;
    final payee = ctrl.selectedPayee.value;

    // 仅在用户实际录入了汇款金额时回填快照金额与手续费，避免未录入时误填默认 '0.00' 手续费
    final hasEnteredAmount = ctrl.sendNumber.value.trim().isNotEmpty;
    if (hasEnteredAmount) {
      map['sendAmount'] = ctrl.sendNumber.value.trim();
      map['sendCurrency'] = (currency is Map && currency['sendCurrency'] != null)
          ? currency['sendCurrency'].toString()
          : 'USD';
      if (ctrl.feeAmount.value.trim().isNotEmpty) {
        map['fee'] = ctrl.feeAmount.value.trim();
      }
    }
    if (ctrl.receiveNumber.value.trim().isNotEmpty) {
      map['transferAmount'] = ctrl.receiveNumber.value.trim();
    }
    if (currency is Map) {
      if (currency['sendCurrency'] != null) {
        map['sendCurrency'] = currency['sendCurrency'].toString();
      }
      if (currency['payoutCurrency'] != null) {
        map['payoutCurrency'] = currency['payoutCurrency'].toString();
      }
      if (currency['exchangeRate'] != null) {
        map['exchangeRate'] = currency['exchangeRate'].toString();
      }
    }
    if (payer is Map) {
      map['senderDetail'] = payer;
    }
    if (payee is Map) {
      map['receiverDetail'] = payee;
    }
    if (ctrl.purposeFormValues['purposeOfRemittance'] != null) {
      map['purposeOfRemittance'] =
          ctrl.purposeFormValues['purposeOfRemittance'];
    }
  }

  if (merchantOrderNo.isNotEmpty) {
    map['merchantOrderNo'] = merchantOrderNo;
  }
  if (initial != null) {
    initial.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        map[key] = value;
      }
    });
  }
  return map;
}

String _nonEmpty(dynamic val, {required String fallback}) {
  final str = val?.toString().trim() ?? '';
  return str.isNotEmpty ? str : fallback;
}

/// 解析订单状态对应的展示主文案
String _resolveStatusText(BuildContext context, dynamic rawStatus) {
  final status = (rawStatus?.toString() ?? 'processing').toLowerCase();
  if (status == 'completed' ||
      status == 'success' ||
      status == 'paid' ||
      status == 'transaction_success') {
    return MSXGlobalTransferStrings.tr(context, 'completed');
  }
  if (status == 'transaction_failed' ||
      status == 'transaction_rejected' ||
      status == 'failed' ||
      status == 'fail' ||
      status == 'rejected') {
    return MSXGlobalTransferStrings.tr(context, 'transaction_failed');
  }
  return MSXGlobalTransferStrings.tr(context, 'processing');
}

/// 解析订单状态对应的展示副标题文案
String _resolveStatusSubtitle(BuildContext context, dynamic rawStatus) {
  final status = (rawStatus?.toString() ?? 'processing').toLowerCase();
  if (status == 'completed' ||
      status == 'success' ||
      status == 'paid' ||
      status == 'transaction_success') {
    return MSXGlobalTransferStrings.tr(context, 'completed_subtitle');
  }
  if (status == 'transaction_failed' ||
      status == 'transaction_rejected' ||
      status == 'failed' ||
      status == 'fail' ||
      status == 'rejected') {
    return MSXGlobalTransferStrings.tr(context, 'failed_subtitle');
  }
  return MSXGlobalTransferStrings.tr(context, 'processing_subtitle');
}

/// 提取付款人姓名
String _extractPayerName(Map<String, dynamic> detail) {
  final direct = detail['senderName'] ?? detail['senderFullName'];
  if (direct != null && direct.toString().trim().isNotEmpty) {
    return direct.toString().trim();
  }
  final senderDetail =
      detail['senderDetail'] is Map ? detail['senderDetail'] as Map : {};
  final extData =
      senderDetail['extData'] is Map ? senderDetail['extData'] as Map : {};
  final first = (extData['senderFirstName'] ??
          senderDetail['senderFirstName'] ??
          extData['firstName'] ??
          senderDetail['firstName'] ??
          '')
      .toString()
      .trim();
  final last = (extData['senderLastName'] ??
          senderDetail['senderLastName'] ??
          extData['lastName'] ??
          senderDetail['lastName'] ??
          '')
      .toString()
      .trim();
  final combined = '$first $last'.trim();
  if (combined.isNotEmpty) return combined;
  final fallbackName = senderDetail['senderName']?.toString().trim() ?? '';
  return fallbackName.isNotEmpty ? fallbackName : '--';
}

/// 提取收款人姓名
String _extractPayeeName(Map<String, dynamic> detail) {
  final direct = detail['receiverName'] ??
      detail['receiverFullName'] ??
      detail['payeeName'];
  if (direct != null && direct.toString().trim().isNotEmpty) {
    return direct.toString().trim();
  }
  final receiverDetail =
      detail['receiverDetail'] is Map ? detail['receiverDetail'] as Map : {};
  final extData =
      receiverDetail['extData'] is Map ? receiverDetail['extData'] as Map : {};
  final first = (extData['receiverFirstName'] ??
          receiverDetail['receiverFirstName'] ??
          extData['firstName'] ??
          receiverDetail['firstName'] ??
          '')
      .toString()
      .trim();
  final last = (extData['receiverLastName'] ??
          receiverDetail['receiverLastName'] ??
          extData['lastName'] ??
          receiverDetail['lastName'] ??
          '')
      .toString()
      .trim();
  final combined = '$first $last'.trim();
  if (combined.isNotEmpty) return combined;
  final fallbackName = receiverDetail['receiverName']?.toString().trim() ?? '';
  return fallbackName.isNotEmpty ? fallbackName : '--';
}

/// 提取收款人银行账号原始值
String _extractPayeeAccount(Map<String, dynamic> detail) {
  final receiverDetail =
      detail['receiverDetail'] is Map ? detail['receiverDetail'] as Map : {};
  final extData =
      receiverDetail['extData'] is Map ? receiverDetail['extData'] as Map : {};
  final raw = detail['receiverBankAccountNumber'] ??
      detail['accountNumber'] ??
      detail['bankAccount'] ??
      extData['receiverBankAccountNumber'] ??
      receiverDetail['receiverBankAccountNumber'] ??
      receiverDetail['bankAccount'] ??
      receiverDetail['accountNumber'] ??
      '';
  return raw.toString().trim();
}

/// 将银行账号按每 4 位添加横杠 `-` 分隔（对齐设计图 `5392-1876-4523-9017`）
String _formatAccountWithHyphen(String raw) {
  if (raw.isEmpty) return '--';
  final cleaned = raw.replaceAll('-', '').replaceAll(' ', '');
  final buffer = StringBuffer();
  for (int i = 0; i < cleaned.length; i++) {
    if (i > 0 && i % 4 == 0) {
      buffer.write('-');
    }
    buffer.write(cleaned[i]);
  }
  return buffer.toString();
}

/// 提取收款银行名称
String _extractBankName(Map<String, dynamic> detail) {
  final receiverDetail =
      detail['receiverDetail'] is Map ? detail['receiverDetail'] as Map : {};
  final extData =
      receiverDetail['extData'] is Map ? receiverDetail['extData'] as Map : {};
  final raw = detail['receiverBankName'] ??
      detail['bankName'] ??
      extData['receiverBankName'] ??
      receiverDetail['receiverBankName'] ??
      receiverDetail['bankName'] ??
      '';
  final str = raw.toString().trim();
  return str.isNotEmpty ? str : '--';
}

/// 格式化金额与币种组合，金额缺失时返回 '--'，避免拼接空金额与伪造单位
String _formatAmountWithCurrency(dynamic rawAmount, String currency) {
  final amt = _nonEmpty(rawAmount, fallback: '');
  if (amt.isEmpty) return '--';
  return currency.isNotEmpty ? '$amt $currency' : amt;
}

/// 提取并国际化映射汇款用途文案
String _extractPurposeText(BuildContext context, Map<String, dynamic> detail) {
  final rawPurpose = detail['purposeOfRemittance'] ?? detail['purpose'];
  String valStr = '';
  if (rawPurpose is Map) {
    valStr = (rawPurpose['value'] ?? rawPurpose['valueId'] ?? '').toString();
  } else if (rawPurpose != null) {
    valStr = rawPurpose.toString().trim();
  }
  final lower = valStr.toLowerCase();
  if (valStr == '1' || valStr == '家庭支持' || lower == 'family support') {
    return MSXGlobalTransferStrings.tr(context, 'purpose_family_support');
  } else if (valStr == '2' ||
      valStr == '生活费用' ||
      lower == 'living expenses' ||
      valStr.isEmpty) {
    return MSXGlobalTransferStrings.tr(context, 'purpose_living_expenses');
  } else if (valStr == '3' || valStr == '商业服务' || lower.contains('business')) {
    return MSXGlobalTransferStrings.tr(context, 'purpose_business');
  } else if (valStr == '4' || valStr == '旅行费用' || lower.contains('travel')) {
    return MSXGlobalTransferStrings.tr(context, 'purpose_travel');
  } else if (valStr == '5' || valStr == '教育培训' || lower.contains('education')) {
    return MSXGlobalTransferStrings.tr(context, 'purpose_education');
  } else if (valStr == '6' ||
      valStr == '投资/资产配置' ||
      lower.contains('investment')) {
    return MSXGlobalTransferStrings.tr(context, 'purpose_investment');
  }
  return valStr;
}

/// 格式化交易日期为 `YYYY-MM-DD HH:mm:ss`（对齐设计图 `2025-07-04 16:08:52`）
String _formatDateTime(dynamic ts) {
  if (ts == null || ts.toString().trim().isEmpty) return '--';
  final str = ts.toString().trim();
  final int? ms = ts is int ? ts : int.tryParse(str);
  if (ms != null && ms > 0) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final y = d.year;
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    final ss = d.second.toString().padLeft(2, '0');
    return '$y-$m-$day $hh:$mm:$ss';
  }
  return str;
}
