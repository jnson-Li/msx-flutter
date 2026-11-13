import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_pagination_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_indicator.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 全球速汇 - 首页底部 Tab 视图组件
///
/// 严格对齐设计稿 `速汇 · 02 付款人未认证 · APP.png` 与 XCard 列表规范：
/// 1. 顶部 TabBar 使用 FixedUnderlineTabIndicator，保持与 XCard 相同的无分界分割线与下划线指示器样式；
/// 2. 汇款历史列表项：透明容器 + 底部 1px 细线边框，左侧金额加粗，右侧圆角状态彩色胶囊；
/// 3. 详细要素展示：收款人、收款人账号、收款银行、汇款金额、到账金额、交易汇率、交易参考号、汇款用途、交易日期；
/// 4. 合规补充卡片：若存在未提交 RFI，提供内嵌灰底卡片与 "去提交" 按钮；若已提交，展示 "审核中"；
/// 5. 付款人/收款人列表项样式对齐 XCard 统一设计规范。
/// 全球速汇 - 首页底部 TabBar 导航栏组件（严格对齐 MSXXCardTabsWidget 规范）
class MSXGlobalTabsWidget extends StatelessWidget {
  final TabController? controller;

  const MSXGlobalTabsWidget({Key? key, this.controller}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        border: Border(
          bottom: BorderSide(
            color: context.cvColors().borderSubtle,
            width: 1.0,
          ),
        ),
      ),
      child: TabBar(
        controller: controller,
        padding: EdgeInsets.zero,
        isScrollable: true,
        labelPadding: const EdgeInsets.only(right: 24.0),
        indicator: FixedUnderlineTabIndicator(
          width: 16.0,
          height: 3.0,
          color: context.cvColors().textFirst,
        ),
        labelColor: context.cvColors().textFirst,
        unselectedLabelColor: context.cvColors().textSecond,
        labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            const TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
        dividerColor: Colors.transparent,
        tabAlignment: TabAlignment.start,
        tabs: [
          Tab(text: MSXGlobalTransferStrings.tr(context, 'transfer_history')),
          Tab(text: MSXGlobalTransferStrings.tr(context, 'payer_list')),
          Tab(text: MSXGlobalTransferStrings.tr(context, 'payee_list')),
        ],
      ),
    );
  }
}

/// 全球速汇 - 首页底部 Tab 视图内容组件（严格对齐 MSXXCardTabsViewWidget 规范，使用原生 TabBarView）
class MSXGlobalTabsViewWidget extends StatefulWidget {
  final TabController? controller;

  const MSXGlobalTabsViewWidget({Key? key, this.controller}) : super(key: key);

  @override
  State<MSXGlobalTabsViewWidget> createState() =>
      _MSXGlobalTabsViewWidgetState();
}

class _MSXGlobalTabsViewWidgetState extends State<MSXGlobalTabsViewWidget> {
  TabController? _tabController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabController =
        widget.controller ?? DefaultTabController.maybeOf(context);
    if (tabController != _tabController) {
      _tabController?.removeListener(_onTabChanged);
      _tabController = tabController;
      _tabController?.addListener(_onTabChanged);
    }
  }

  void _onTabChanged() {
    if (_tabController != null && !_tabController!.indexIsChanging) {
      final controller = Get.find<MSXGlobalTransferController>();
      controller.activeTabIndex.value = _tabController!.index;
      // 切换 Tab 时主动刷新对应列表（付款人和收款人展示全部历史数据，不按币种做强筛选）
      if (_tabController!.index == 0) {
        controller.fetchHistory(refresh: true);
      } else if (_tabController!.index == 1) {
        controller.fetchPayers(refresh: true, filterByCurrency: false);
      } else if (_tabController!.index == 2) {
        controller.fetchPayees(refresh: true, filterByCurrency: false);
      }
    }
  }

  @override
  void dispose() {
    _tabController?.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXGlobalTransferController>();

    return TabBarView(
      controller: widget.controller,
      children: [
        _buildHistoryTab(context, controller),
        _buildPayerListTab(context, controller),
        _buildPayeeListTab(context, controller),
      ],
    );
  }

  /// 1. 转账历史列表 Tab
  Widget _buildHistoryTab(
    BuildContext context,
    MSXGlobalTransferController controller,
  ) {
    return Obx(() {
      final list = controller.historyList;
      if (controller.isHistoryLoading.value && list.isEmpty) {
        return Container(
          height: 150,
          alignment: Alignment.center,
          child: const MSXLogoLoadingIndicator(),
        );
      }
      if (list.isEmpty) {
        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Container(
            height: 220,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/images/empty/order.svg',
                  width: 56,
                  height: 56,
                ),
                const SizedBox(height: 10),
                Text(
                  MSXGlobalTransferStrings.tr(context, 'no_records'),
                  style: context.font14().copyWith(
                        color: context.cvColors().textDisable,
                      ),
                ),
              ],
            ),
          ),
        );
      }

      // 转账历史列表与底部分页器区域：将 MSXPaginationWidget 作为 ListView 末尾项渲染，
      // 既保持 NestedScrollView 内外滚动联动，又避免初始未吸顶时剩余可视高度小于 80px 导致 Column 底部溢出
      final currentPage = controller.historyCurrentPage.value;
      final totalPages = controller.historyTotalPages.value;
      return ListView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        itemCount: list.length + 1,
        itemBuilder: (ctx, idx) {
          if (idx == list.length) {
            return MSXPaginationWidget(
              currentPage: currentPage,
              totalPages: totalPages,
              onPageChanged: (page) {
                controller.loadHistoryPage(page);
              },
            );
          }
          final item = list[idx];
          return _buildHistoryItem(context, item);
        },
      );
    });
  }

  /// 构建单条转账历史卡片，严格对齐 Web 端 `TransferHistory.jsx` 状态映射、合规横幅展示条件与明细字段（含底部失败错误信息行）
  Widget _buildHistoryItem(BuildContext context, dynamic item) {
    final isDark = Get.isDarkMode;

    final sendCurrency = item['sendCurrency']?.toString() ?? 'USD';
    final payoutCurrency = item['payoutCurrency']?.toString() ?? 'CAD';
    final sendAmountVal = _toThousands(item['sendAmount']);
    final receiveAmountVal = _toThousands(item['transferAmount']);

    final status = (item['status']?.toString() ?? 'processing').toLowerCase();

    // 状态文案与彩色背景胶囊映射（对齐 Web TransferHistory.statusPresets：区分处理中、银行支付中、交易失败、已拒绝、交易成功）
    String statusText;
    Color statusBgColor;
    Color statusTextColor;

    if (status == 'completed' ||
        status == 'success' ||
        status == 'paid' ||
        status == 'transaction_success') {
      statusText = MSXGlobalTransferStrings.tr(context, 'transaction_success');
      statusBgColor =
          isDark ? const Color(0xFF022B1B) : const Color(0xFFF0FDF4);
      statusTextColor = const Color(0xFF22C55E);
    } else if (status == 'fail' ||
        status == 'failed' ||
        status == 'transaction_failed') {
      statusText = MSXGlobalTransferStrings.tr(context, 'transaction_failed');
      statusBgColor =
          isDark ? const Color(0xFF381015) : const Color(0xFFFEF2F2);
      statusTextColor = const Color(0xFFEF4444);
    } else if (status == 'rejected' || status == 'transaction_rejected') {
      statusText = MSXGlobalTransferStrings.tr(context, 'transaction_rejected');
      statusBgColor =
          isDark ? const Color(0xFF381015) : const Color(0xFFFEF2F2);
      statusTextColor = const Color(0xFFEF4444);
    } else if (status == 'partner_processing') {
      statusText = MSXGlobalTransferStrings.tr(context, 'bank_paying');
      statusBgColor =
          isDark ? const Color(0xFF332900) : const Color(0xFFFFFBEB);
      statusTextColor = const Color(0xFFF59E0B);
    } else {
      statusText = MSXGlobalTransferStrings.tr(context, 'processing');
      statusBgColor =
          isDark ? const Color(0xFF332900) : const Color(0xFFFFFBEB);
      statusTextColor = const Color(0xFFF59E0B);
    }

    // 收款人与银行要素提取
    final receiverDetail =
        item['receiverDetail'] is Map ? item['receiverDetail'] : {};
    final enFirstName = receiverDetail['receiverFirstName']?.toString();
    final enLastName = receiverDetail['receiverLastName']?.toString();
    final nativeFirstName =
        receiverDetail['receiverNativeFirstName']?.toString();
    final nativeLastName = receiverDetail['receiverNativeLastName']?.toString();

    String recipient = '--';
    if (enFirstName != null && enLastName != null) {
      recipient = '$enFirstName $enLastName'.trim();
    } else if (nativeFirstName != null && nativeLastName != null) {
      recipient = '$nativeFirstName $nativeLastName'.trim();
    } else if (item['payeeName'] != null) {
      recipient = item['payeeName'].toString();
    }

    final accountNumber = _groupByFourWithHyphen(
        receiverDetail['receiverBankAccountNumber']?.toString() ??
            item['accountNumber']?.toString() ??
            '');
    final bankName = receiverDetail['receiverBankName']?.toString() ??
        item['bankName']?.toString() ??
        '--';

    final remittanceAmount = '$sendAmountVal $sendCurrency';
    final receiveAmount = '$receiveAmountVal $payoutCurrency';

    // 复用公共汇率格式化函数（契约定义：1 sendCurrency = exchangeRate payoutCurrency），与结果页及详情页保持一致
    final exchangeRate = MSXGlobalTransferController.formatExchangeRate(
      rawRate: item['exchangeRate'],
      sendCurrency: sendCurrency,
      payoutCurrency: payoutCurrency,
    );

    final rawFee = item['fee']?.toString().trim() ?? '';
    final fee =
        rawFee.isNotEmpty ? '${_toThousands(rawFee)} $sendCurrency' : '--';

    final referenceNo = item['merchantOrderNo']?.toString() ??
        item['orderNo']?.toString() ??
        '--';

    final rawPurposeMap = item['purposeOfRemittance'] is Map
        ? item['purposeOfRemittance'] as Map
        : null;
    final rawPurpose = rawPurposeMap != null
        ? rawPurposeMap['value']?.toString().trim()
        : item['purpose']?.toString().trim();
    final purpose = (rawPurpose != null && rawPurpose.isNotEmpty)
        ? MSXPurposeFieldL10n.resolveOptionLabel(
            context: context,
            fieldName: 'purposeOfRemittance',
            opt: rawPurposeMap ?? <String, dynamic>{'value': rawPurpose},
          )
        : '--';

    final tradeDate = _formatDateTime(item['createTime'] ?? item['tradeTime']);

    // 提取后端下发的交易失败原因（对齐 Web：typeof item?.error === 'string' && item.error.trim() !== ''）
    final errorMsg =
        item['error'] is String ? (item['error'] as String).trim() : '';

    // 合规材料 RFI 处理（严格对齐 Web TransferHistory.renderComplianceContent）：
    // 仅当订单状态为 processing 或 partner_processing 且 rfiInfos 非空时才判断：
    // 1. complianceStatus == 'submit' 时优先展示浅绿底“正在审核合规资料 / 审核中”
    // 2. 否则当 rfiInfos 任一子项 status 为 pending_check 或 rejected 时展示浅橙底“补充合规资料 / 去提交 >”
    // 转账失败/拒绝/成功状态均不展示顶部补充合规资料横幅
    final rfiInfos = item['rfiInfos'];
    final bool isProcessingStatus =
        status == 'processing' || status == 'partner_processing';
    final bool isRfiReviewing = item['complianceStatus'] == 'submit';
    final bool hasActionableRfiItem = rfiInfos is List &&
        rfiInfos.any((i) {
          if (i is! Map) return false;
          final s = i['status']?.toString().trim();
          return s == 'pending_check' || s == 'rejected';
        });
    final bool showRfiBanner = isProcessingStatus &&
        rfiInfos is List &&
        rfiInfos.isNotEmpty &&
        (isRfiReviewing || hasActionableRfiItem);
    final colors = context.cvColors();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border(
          bottom: BorderSide(
            color: colors.borderSubtle,
            width: 1.0,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部补充合规资料提示条（位于金额上方，未提交为浅橙底+补充合规资料+去提交>，已提交为浅绿底+正在审核合规资料+审核中）
          if (showRfiBanner) ...[
            GestureDetector(
              key: Key('history_rfi_banner_$referenceNo'),
              onTap: isRfiReviewing
                  ? null
                  : () {
                      context.push(
                        '/global-transfer/compliance-documents',
                        extra: {
                          'payoutCurrency': payoutCurrency,
                          'merchantOrderNo':
                              item['merchantOrderNo']?.toString() ??
                                  referenceNo,
                          'orderNo': item['orderNo']?.toString() ?? referenceNo,
                          'rfiInfos': rfiInfos,
                        },
                      );
                    },
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isRfiReviewing ? colors.bgGreen : colors.bgOrange,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          ImagesIconAsset.assetSvgCircleFilledInfo,
                          width: 14,
                          height: 14,
                          colorFilter: ColorFilter.mode(
                            colors.textSecond,
                            BlendMode.srcIn,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          MSXGlobalTransferStrings.tr(
                            context,
                            isRfiReviewing
                                ? 'under_review_compliance_info'
                                : 'supplement_compliance_info',
                          ),
                          style: context.font14().copyWith(
                                color: colors.textFirst,
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                        ),
                      ],
                    ),
                    if (isRfiReviewing)
                      Text(
                        MSXGlobalTransferStrings.tr(context, 'under_review'),
                        style: context.font14().copyWith(
                              color: colors.textSecond,
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            MSXGlobalTransferStrings.tr(context, 'submit'),
                            style: context.font14().copyWith(
                                  color: colors.textFirst,
                                  fontWeight: MSXFontWeightXT.medium,
                                ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: colors.textFirst,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 顶部金额与状态胶囊
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '- $sendAmountVal $sendCurrency',
                style: context.font18().copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textFirst,
                    ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(4.0),
                ),
                child: Text(
                  statusText,
                  style: context.font12().copyWith(
                        color: statusTextColor,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 详细要素展示行（对齐 Web 顺序：收款人、账号、银行、汇款金额、到账金额、交易汇率、手续费、交易参考号、汇款用途、交易日期、错误信息）
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'payee'),
            recipient,
          ),
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'payee_account'),
            accountNumber,
          ),
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'payee_bank'),
            bankName,
          ),
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'remittance_amount'),
            remittanceAmount,
          ),
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'received_amount'),
            receiveAmount,
          ),
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'transaction_exchange_rate'),
            exchangeRate,
          ),
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'fee'),
            fee,
          ),
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'transaction_reference'),
            referenceNo,
            showCopy: referenceNo.isNotEmpty && referenceNo != '--',
            copyButtonKey: Key('history_copy_ref_$referenceNo'),
            onCopy: () {
              Clipboard.setData(ClipboardData(text: referenceNo));
              XCMToast.message(
                MSXGlobalTransferStrings.tr(context, 'copy_success'),
              );
            },
          ),
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'remittance_purpose'),
            purpose,
          ),
          _buildDetailRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'transaction_date'),
            tradeDate,
          ),
          // 底部转账失败/拒绝错误信息行：当 item.error 为非空字符串时以红色高亮展示标题与可折行错误原因
          if (errorMsg.isNotEmpty)
            _buildDetailRow(
              context,
              MSXGlobalTransferStrings.tr(context, 'error_message'),
              errorMsg,
              labelColor: const Color(0xFFEF4444),
              valueColor: const Color(0xFFEF4444),
            ),
        ],
      ),
    );
  }

  /// 2. 付款人列表 Tab
  Widget _buildPayerListTab(
    BuildContext context,
    MSXGlobalTransferController controller,
  ) {
    return Obx(() {
      final list = controller.allPayerList;
      if (controller.isPayerTabLoading.value && list.isEmpty) {
        return Container(
          height: 150,
          alignment: Alignment.center,
          child: const MSXLogoLoadingIndicator(),
        );
      }
      if (list.isEmpty) {
        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Container(
            height: 220,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/images/empty/order.svg',
                  width: 56,
                  height: 56,
                ),
                const SizedBox(height: 10),
                Text(
                  MSXGlobalTransferStrings.tr(context, 'no_records'),
                  style: context.font13().copyWith(
                        color: context.cvColors().textDisable,
                      ),
                ),
              ],
            ),
          ),
        );
      }

      // 付款人列表与底部分页器区域：将 MSXPaginationWidget 作为 ListView 末尾项渲染，
      // 避免 NestedScrollView 未吸顶时剩余高度不足 80px 导致 Column 溢出及列表高度被挤压为 0
      final currentPage = controller.payerCurrentPage.value;
      final totalPages = controller.payerTotalPages.value;
      return ListView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        itemCount: list.length + 1,
        itemBuilder: (ctx, idx) {
          if (idx == list.length) {
            return MSXPaginationWidget(
              currentPage: currentPage,
              totalPages: totalPages,
              onPageChanged: (page) {
                controller.loadPayerPage(page);
              },
            );
          }
          final payer = list[idx];
          // 兼容解析动态表单 KYC 嵌套 extData 字典中的姓名、币种和手机号等字段
          final extData =
              payer['extData'] is Map ? payer['extData'] as Map : {};
          final firstName = (extData['senderFirstName'] ??
                  payer['senderFirstName'] ??
                  extData['firstName'] ??
                  payer['firstName'] ??
                  '')
              .toString();
          final lastName = (extData['senderLastName'] ??
                  payer['senderLastName'] ??
                  extData['lastName'] ??
                  payer['lastName'] ??
                  '')
              .toString();
          String fullName = '$firstName $lastName'.trim();
          if (fullName.isEmpty) {
            fullName =
                (payer['senderName'] ?? payer['name'] ?? '--').toString();
          }

          // 解析手机号：优先使用 extData 中的区号和手机号，与 Web 端 PayerList 保持一致
          final areaCode = (extData['senderMobileAreaCode'] ??
                  extData['areaCode'] ??
                  payer['areaCode'] ??
                  payer['mobileAreaCode'] ??
                  '')
              .toString();
          final mobile = (extData['senderMobileNumber'] ??
                  extData['mobileNumber'] ??
                  payer['mobileNumber'] ??
                  payer['mobile'] ??
                  '')
              .toString();
          final phone = (areaCode.isNotEmpty || mobile.isNotEmpty)
              ? '$areaCode $mobile'.trim()
              : '--';

          // 解析币种与银行账号（多币种/特定付款方式场景）
          final currency = (extData['payoutCurrency'] ??
                  extData['senderCurrency'] ??
                  payer['senderCurrency'] ??
                  payer['payoutCurrency'] ??
                  '')
              .toString();
          final bankAccount = (extData['senderBankAccountNumber'] ??
                  extData['bankAccountNumber'] ??
                  payer['senderBankAccountNumber'] ??
                  payer['bankAccountNumber'] ??
                  '')
              .toString();
          final bankName = (extData['senderBankName'] ??
                  extData['senderBankId'] ??
                  payer['senderBankName'] ??
                  payer['bankName'] ??
                  '')
              .toString();
          final nationality =
              (extData['nationality'] ?? payer['nationality'] ?? '').toString();
          final idType =
              (extData['idType'] ?? payer['idType'] ?? '').toString();
          final status = payer['status']?.toString() ?? 'pending';

          final isDark = Get.isDarkMode;
          String statusLabel;
          Color statusColor;

          if (status == 'pass_audit') {
            statusLabel = MSXGlobalTransferStrings.tr(context, 'approved');
            statusColor = const Color(0xFF22C55E);
          } else if (status == 'rejected') {
            statusLabel = MSXGlobalTransferStrings.tr(context, 'rejected');
            statusColor = const Color(0xFFEF4444);
          } else {
            statusLabel = '--';
            statusColor = context.cvColors().textSecond;
          }

          final reasons = _extractReasons(payer);

          // 付款人卡片布局：顶部为付款人姓名与“更多”按钮，下方补全币种、手机号、状态及未通过原因
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: context.cvColors().borderSubtle,
                  width: 1.0,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        fullName.isNotEmpty ? fullName : '--',
                        overflow: TextOverflow.ellipsis,
                        style: context.font16().copyWith(
                              fontWeight: FontWeight.w600,
                              color: context.cvColors().textFirst,
                            ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // “更多”普通按钮：高24、全圆角、左右padding 20、背景色#F2F4F6、12px黑白字体
                    GestureDetector(
                      onTap: () => _showPayerDetailBottomSheet(context, payer),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2B2E33)
                              : const Color(0xFFF2F4F6),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          MSXGlobalTransferStrings.tr(context, 'more'),
                          style: context.font12().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildDetailRow(
                    context,
                    MSXGlobalTransferStrings.tr(context, 'currency'),
                    currency.isNotEmpty ? currency : '--'),
                _buildDetailRow(
                    context,
                    MSXGlobalTransferStrings.tr(context, 'phone_number'),
                    phone),
                _buildStatusDetailRow(
                    context,
                    MSXGlobalTransferStrings.tr(context, 'status'),
                    statusLabel,
                    statusColor),
                if (bankName.isNotEmpty && bankName != '--')
                  _buildDetailRow(
                      context,
                      MSXGlobalTransferStrings.tr(context, 'bank_full_name'),
                      bankName),
                if (bankAccount.isNotEmpty && bankAccount != '--')
                  _buildDetailRow(
                      context,
                      MSXGlobalTransferStrings.tr(context, 'bank_account'),
                      _maskBankAccount(bankAccount)),
                if (nationality.isNotEmpty && nationality != '--')
                  _buildDetailRow(
                      context,
                      MSXGlobalTransferStrings.tr(context, 'nationality'),
                      nationality),
                if (idType.isNotEmpty && idType != '--')
                  _buildDetailRow(
                      context,
                      MSXGlobalTransferStrings.tr(context, 'id_type'),
                      _formatIdType(context, idType)),
                // 状态为未通过且包含原因时，展示红色未通过原因列表
                if (status == 'rejected' && reasons.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF381015)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          MSXGlobalTransferStrings.tr(
                              context, 'rejected_reasons_colon'),
                          style: context.font12().copyWith(
                                color: const Color(0xFFEF4444),
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                        ),
                        const SizedBox(height: 4),
                        ...reasons.asMap().entries.map(
                              (entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 2.0),
                                child: Text(
                                  '${entry.key + 1}. ${entry.value}',
                                  style: context.font12().copyWith(
                                        color: const Color(0xFFEF4444),
                                      ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
    });
  }

  /// 3. 收款人列表 Tab
  Widget _buildPayeeListTab(
    BuildContext context,
    MSXGlobalTransferController controller,
  ) {
    return Obx(() {
      final list = controller.allPayeeList;
      if (controller.isPayeeTabLoading.value && list.isEmpty) {
        return Container(
          height: 150,
          alignment: Alignment.center,
          child: const MSXLogoLoadingIndicator(),
        );
      }
      if (list.isEmpty) {
        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Container(
            height: 220,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/images/empty/order.svg',
                  width: 56,
                  height: 56,
                ),
                const SizedBox(height: 10),
                Text(
                  MSXGlobalTransferStrings.tr(context, 'no_records'),
                  style: context.font13().copyWith(
                        color: context.cvColors().textDisable,
                      ),
                ),
              ],
            ),
          ),
        );
      }

      // 收款人列表与底部分页器区域：将 MSXPaginationWidget 作为 ListView 末尾项渲染，
      // 避免 NestedScrollView 未吸顶时剩余高度不足 80px 导致 Column 溢出及列表高度被挤压为 0
      final currentPage = controller.payeeCurrentPage.value;
      final totalPages = controller.payeeTotalPages.value;
      return ListView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        itemCount: list.length + 1,
        itemBuilder: (ctx, idx) {
          if (idx == list.length) {
            return MSXPaginationWidget(
              currentPage: currentPage,
              totalPages: totalPages,
              onPageChanged: (page) {
                controller.loadPayeePage(page);
              },
            );
          }
          final payee = list[idx];
          // 兼容解析动态表单 KYC 嵌套 extData 字典中的收款人英文名/母语名、银行与币种等信息
          final extData =
              payee['extData'] is Map ? payee['extData'] as Map : {};
          final fName = (extData['receiverFirstName'] ??
                  payee['receiverFirstName'] ??
                  extData['firstName'] ??
                  payee['firstName'] ??
                  '')
              .toString();
          final lName = (extData['receiverLastName'] ??
                  payee['receiverLastName'] ??
                  extData['lastName'] ??
                  payee['lastName'] ??
                  '')
              .toString();
          final nativeFName = (extData['receiverNativeFirstName'] ??
                  payee['receiverNativeFirstName'] ??
                  '')
              .toString();
          final nativeLName = (extData['receiverNativeLastName'] ??
                  payee['receiverNativeLastName'] ??
                  '')
              .toString();

          String receiverName = '$fName $lName'.trim();
          if (receiverName.isEmpty) {
            receiverName = '$nativeFName $nativeLName'.trim();
          }
          if (receiverName.isEmpty) {
            receiverName = (payee['receiverName'] ??
                    payee['accountName'] ??
                    payee['name'] ??
                    '--')
                .toString();
          }

          final bankName = (extData['receiverBankName'] ??
                  extData['receiverBankId'] ??
                  payee['bankName'] ??
                  extData['bankName'] ??
                  '--')
              .toString();
          final rawAccountNo = (extData['receiverBankAccountNumber'] ??
                  extData['bankAccountNumber'] ??
                  payee['accountNumber'] ??
                  payee['cardNumber'] ??
                  '')
              .toString();
          final payeeCurrency = (extData['payoutCurrency'] ??
                  extData['receiverCurrency'] ??
                  payee['receiverCurrency'] ??
                  payee['payoutCurrency'] ??
                  '')
              .toString();

          // 解析手机号：支持 extData 中的手机号与区号
          final areaCode = (extData['receiverMobileAreaCode'] ??
                  extData['areaCode'] ??
                  payee['areaCode'] ??
                  payee['mobileAreaCode'] ??
                  '')
              .toString();
          final mobile = (extData['receiverMobileNumber'] ??
                  extData['mobileNumber'] ??
                  payee['mobileNumber'] ??
                  payee['mobile'] ??
                  '')
              .toString();
          final phone = (areaCode.isNotEmpty || mobile.isNotEmpty)
              ? '$areaCode $mobile'.trim()
              : '';

          final swiftCode =
              (extData['swiftCode'] ?? payee['swiftCode'] ?? '').toString();
          final status = payee['status']?.toString() ?? 'pending';

          final isDark = Get.isDarkMode;
          String statusLabel;
          Color statusColor;

          if (status == 'pass_audit') {
            statusLabel = MSXGlobalTransferStrings.tr(context, 'approved');
            statusColor = const Color(0xFF22C55E);
          } else if (status == 'rejected') {
            statusLabel = MSXGlobalTransferStrings.tr(context, 'rejected');
            statusColor = const Color(0xFFEF4444);
          } else {
            statusLabel = '--';
            statusColor = context.cvColors().textSecond;
          }

          final reasons = _extractReasons(payee);
          final maskedAccount = _maskBankAccount(rawAccountNo);

          // 收款人卡片布局：顶部为收款人姓名与“更多”按钮，下方补全银行账号、银行、币种、手机号、状态及未通过原因
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: context.cvColors().borderSubtle,
                  width: 1.0,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        receiverName,
                        overflow: TextOverflow.ellipsis,
                        style: context.font16().copyWith(
                              fontWeight: FontWeight.w600,
                              color: context.cvColors().textFirst,
                            ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // “更多”普通按钮：高24、全圆角、左右padding 20、背景色#F2F4F6、12px黑白字体
                    GestureDetector(
                      onTap: () => _showPayeeDetailBottomSheet(context, payee),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2B2E33)
                              : const Color(0xFFF2F4F6),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          MSXGlobalTransferStrings.tr(context, 'more'),
                          style: context.font12().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildDetailRow(
                    context,
                    MSXGlobalTransferStrings.tr(context, 'bank_account'),
                    maskedAccount),
                _buildDetailRow(context,
                    MSXGlobalTransferStrings.tr(context, 'bank_name'), bankName),
                _buildDetailRow(
                    context,
                    MSXGlobalTransferStrings.tr(context, 'currency'),
                    payeeCurrency.isNotEmpty ? payeeCurrency : '--'),
                _buildDetailRow(
                    context,
                    MSXGlobalTransferStrings.tr(context, 'phone_number'),
                    phone.isNotEmpty ? phone : '--'),
                _buildStatusDetailRow(
                    context,
                    MSXGlobalTransferStrings.tr(context, 'status'),
                    statusLabel,
                    statusColor),
                if (swiftCode.isNotEmpty && swiftCode != '--')
                  _buildDetailRow(context, 'SWIFT', swiftCode),
                // 状态为未通过且包含原因时，展示红色未通过原因列表
                if (status == 'rejected' && reasons.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF381015)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          MSXGlobalTransferStrings.tr(
                              context, 'rejected_reasons_colon'),
                          style: context.font12().copyWith(
                                color: const Color(0xFFEF4444),
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                        ),
                        const SizedBox(height: 4),
                        ...reasons.asMap().entries.map(
                              (entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 2.0),
                                child: Text(
                                  '${entry.key + 1}. ${entry.value}',
                                  style: context.font12().copyWith(
                                        color: const Color(0xFFEF4444),
                                      ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
    });
  }

  /// 构建单行键值明细（支持可选复制按钮、多行折行与自定义标签/数值颜色）
  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value, {
    bool showCopy = false,
    VoidCallback? onCopy,
    Key? copyButtonKey,
    Color? labelColor,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: context.font13().copyWith(
                  color: labelColor ?? context.cvColors().textSecond,
                  fontWeight: MSXFontWeightXT.regular,
                ),
          ),
          const SizedBox(width: 16),
          // 右侧数值与可选复制图标区域：支持长文本折行与右对齐展示
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    value.isNotEmpty ? value : '--',
                    textAlign: TextAlign.right,
                    style: context.font13().copyWith(
                          color: valueColor ?? context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium,
                        ),
                  ),
                ),
                if (showCopy && value.isNotEmpty && value != '--') ...[
                  const SizedBox(width: 4),
                  GestureDetector(
                    key: copyButtonKey,
                    onTap: onCopy,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: SvgPicture.asset(
                        'assets/msxImage/msx_xcard_copy.svg',
                        width: 14,
                        height: 14,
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

  /// 构建状态专有明细行（支持红/绿/灰文字高亮）
  Widget _buildStatusDetailRow(BuildContext context, String label,
      String statusText, Color statusColor) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: context.font13().copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: MSXFontWeightXT.regular,
                ),
          ),
          const SizedBox(width: 16),
          Text(
            statusText,
            style: context.font13().copyWith(
                  color: statusColor,
                  fontWeight: MSXFontWeightXT.medium,
                ),
          ),
        ],
      ),
    );
  }

  /// 银行账号脱敏：复用控制器按长度比例脱敏工具，仅暴露末尾必要位数，短账号亦执行掩码
  String _maskBankAccount(String rawAccount) =>
      MSXGlobalTransferController.maskBankAccount(rawAccount);

  /// 证件号码脱敏：复用控制器按长度比例脱敏工具，避免详情弹窗暴露过多身份号码字符
  String _maskIdNumber(String rawId) =>
      MSXGlobalTransferController.maskIdNumber(rawId);

  /// 提取拒绝原因列表（兼容数组 reasons 与单字符串 reason）
  List<String> _extractReasons(dynamic item) {
    if (item is! Map) return [];
    final extData = item['extData'] is Map ? item['extData'] as Map : {};
    final rawReasons = item['reasons'] ??
        extData['reasons'] ??
        item['kycReasons'] ??
        extData['kycReasons'];
    if (rawReasons is List) {
      return rawReasons
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    final singleReason = item['reason'] ?? extData['reason'];
    if (singleReason != null && singleReason.toString().trim().isNotEmpty) {
      return [singleReason.toString().trim()];
    }
    return [];
  }

  /// 呼出付款人详情弹窗（严格对齐 Web 端 PayerDetail 模块及 APP 截图视觉规范）
  void _showPayerDetailBottomSheet(BuildContext context, dynamic payer) {
    final extData =
        payer is Map && payer['extData'] is Map ? payer['extData'] as Map : {};

    // 1. 基础信息
    final id = (payer['id'] ??
            extData['id'] ??
            payer['senderId'] ??
            extData['senderId'] ??
            '--')
        .toString();
    final currency = (extData['payoutCurrency'] ??
            payer['senderCurrency'] ??
            payer['payoutCurrency'] ??
            extData['currency'] ??
            payer['currency'] ??
            '--')
        .toString();
    final transferType =
        (extData['transferType'] ?? payer['transferType'] ?? 'C2C')
            .toString()
            .toUpperCase();
    final paymentMethod =
        MSXGlobalTransferStrings.tr(context, 'bank_transfer');

    // 2. 合规信息
    final status =
        (payer['status'] ?? extData['auditStatus'] ?? '--').toString();
    final reasons = _extractReasons(payer);

    // 3. 银行信息
    final bankId = (extData['senderBankId'] ??
            payer['bankId'] ??
            extData['bankId'] ??
            payer['senderBankId'] ??
            '--')
        .toString();
    final bankName = (extData['senderBankName'] ??
            payer['bankName'] ??
            extData['bankName'] ??
            payer['senderBankName'] ??
            '--')
        .toString();
    final bankCode = (extData['senderBankCode'] ??
            payer['bankCode'] ??
            payer['senderBankCode'] ??
            '--')
        .toString();
    final branchName = (extData['senderBankBranchName'] ??
            extData['senderBranchName'] ??
            payer['senderBankBranchName'] ??
            payer['senderBranchName'] ??
            payer['branchName'] ??
            '--')
        .toString();
    final branchCode = (extData['senderBankBranchCode'] ??
            payer['branchCode'] ??
            payer['senderBankBranchCode'] ??
            '--')
        .toString();
    final bankProvince = (extData['senderBankState'] ??
            extData['senderBankProvince'] ??
            payer['bankProvince'] ??
            payer['senderBankProvince'] ??
            payer['state'] ??
            '--')
        .toString();
    final bankCity = (extData['senderBankCity'] ??
            payer['bankCity'] ??
            payer['senderBankCity'] ??
            '--')
        .toString();
    final rawAccount = (extData['senderBankAccountNumber'] ??
            extData['bankAccountNumber'] ??
            payer['bankAccountNumber'] ??
            payer['senderBankAccountNumber'] ??
            '')
        .toString();
    final bankAccount = _maskBankAccount(rawAccount);
    final accountType = (extData['senderBankAccountType'] ??
            extData['senderAccountType'] ??
            payer['senderAccountType'] ??
            payer['accountType'] ??
            '--')
        .toString();
    final accountHolder = (extData['senderAccountHolderName'] ??
            extData['senderAccountHolder'] ??
            payer['accountHolder'] ??
            payer['senderAccountHolderName'] ??
            '--')
        .toString();
    final swiftCode =
        (extData['swiftCode'] ?? payer['swiftCode'] ?? '').toString();

    // 4. 身份信息
    final firstName = (extData['senderFirstName'] ??
            payer['senderFirstName'] ??
            payer['firstName'] ??
            '')
        .toString();
    final lastName = (extData['senderLastName'] ??
            payer['senderLastName'] ??
            payer['lastName'] ??
            '')
        .toString();
    final fullName = '$firstName $lastName'.trim().isNotEmpty
        ? '$firstName $lastName'.trim()
        : (payer['senderName'] ?? payer['name'] ?? '--').toString();

    final nativeFirst = (extData['senderNativeFirstName'] ??
            payer['senderNativeFirstName'] ??
            payer['nativeFirstName'] ??
            '')
        .toString();
    final nativeLast = (extData['senderNativeLastName'] ??
            payer['senderNativeLastName'] ??
            payer['nativeLastName'] ??
            '')
        .toString();
    final nativeName = '$nativeFirst $nativeLast'.trim().isNotEmpty
        ? '$nativeFirst $nativeLast'.trim()
        : '--';

    final rawGender =
        (extData['senderGender'] ?? extData['gender'] ?? payer['gender'] ?? '')
            .toString();
    final gender = _formatGender(context, rawGender);

    final rawIdType =
        (extData['senderIdType'] ?? extData['idType'] ?? payer['idType'] ?? '')
            .toString();
    final idType = _formatIdType(context, rawIdType);

    final rawIdNumber = (extData['senderIdNumber'] ??
            extData['idNumber'] ??
            payer['idNumber'] ??
            '')
        .toString();
    final idNumber = _maskIdNumber(rawIdNumber);
    final birthDate = (extData['senderDateOfBirth'] ??
            extData['dateOfBirth'] ??
            payer['dateOfBirth'] ??
            '--')
        .toString();
    final nationality = (extData['senderNationality'] ??
            extData['nationality'] ??
            payer['nationality'] ??
            '--')
        .toString();
    final occupation = (extData['senderOccupation'] ??
            extData['occupation'] ??
            payer['occupation'] ??
            '--')
        .toString();

    // 5. 联系方式
    final email =
        (extData['senderEmail'] ?? extData['email'] ?? payer['email'] ?? '--')
            .toString();
    final areaCode = (extData['senderMobileAreaCode'] ??
            extData['areaCode'] ??
            payer['areaCode'] ??
            payer['mobileAreaCode'] ??
            '')
        .toString();
    final mobile = (extData['senderMobileNumber'] ??
            extData['mobileNumber'] ??
            payer['mobileNumber'] ??
            payer['mobile'] ??
            '')
        .toString();
    final phone = (areaCode.isNotEmpty || mobile.isNotEmpty)
        ? '$areaCode $mobile'.trim()
        : '--';

    // 6. 地址信息
    final country = (extData['senderCountry'] ??
            extData['country'] ??
            payer['country'] ??
            '--')
        .toString();
    final region = (extData['senderRegion'] ??
            extData['region'] ??
            payer['region'] ??
            '--')
        .toString();
    final state =
        (extData['senderState'] ?? extData['state'] ?? payer['state'] ?? '--')
            .toString();
    final city =
        (extData['senderCity'] ?? extData['city'] ?? payer['city'] ?? '--')
            .toString();
    final address = (extData['senderAddress'] ??
            extData['address'] ??
            payer['address'] ??
            '--')
        .toString();
    final postalCode = (extData['senderZipCode'] ??
            extData['postalCode'] ??
            extData['zipCode'] ??
            payer['postalCode'] ??
            payer['zipCode'] ??
            '--')
        .toString();
    final nativeAddress = (extData['senderNativeAddress'] ??
            extData['nativeAddress'] ??
            payer['nativeAddress'] ??
            '--')
        .toString();

    // 7. 证件照片
    final cardFrontUrl =
        (extData['cardFrontUrl'] ?? payer['cardFrontUrl'] ?? '').toString();
    final cardBackUrl =
        (extData['cardBackUrl'] ?? payer['cardBackUrl'] ?? '').toString();
    final cardPersonUrl =
        (extData['cardPersonUrl'] ?? payer['cardPersonUrl'] ?? '').toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        String tr(String key) => MSXGlobalTransferStrings.tr(ctx, key);
        return _buildDetailBottomSheetWrapper(
          context: ctx,
          title: tr('payer_detail'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 基础信息：包含付款人ID、币种、转账类型、支付方式等
              _buildSectionHeader(ctx, tr('basic_info')),
              _buildModalRow(ctx, tr('payer_id'), id),
              _buildModalRow(ctx, tr('currency'), currency),
              _buildModalRow(ctx, tr('transfer_type'), transferType),
              _buildModalRow(ctx, tr('payment_method'), paymentMethod),

              // 合规信息：展示带背景色的 KYC 状态标签及被拒绝原因
              _buildSectionHeader(ctx, tr('compliance_info')),
              _buildModalKycStatusRow(ctx, tr('kyc_status'), status, reasons),

              // 银行信息：完整银行详情
              _buildSectionHeader(ctx, tr('bank_info')),
              _buildModalRow(ctx, tr('bank_id'), bankId),
              _buildModalRow(ctx, tr('bank_name'), bankName),
              _buildModalRow(ctx, tr('bank_code'), bankCode),
              _buildModalRow(ctx, tr('branch_name'), branchName),
              _buildModalRow(ctx, tr('branch_code'), branchCode),
              _buildModalRow(ctx, tr('bank_province'), bankProvince),
              _buildModalRow(ctx, tr('bank_city'), bankCity),
              _buildModalRow(ctx, tr('bank_account'), bankAccount),
              _buildModalRow(ctx, tr('account_type'), accountType),
              _buildModalRow(ctx, tr('account_holder'), accountHolder),
              if (swiftCode.isNotEmpty && swiftCode != '--')
                _buildModalRow(ctx, 'SWIFT', swiftCode),

              // 身份信息：姓名、性别、证件类型、证件号码、出生日期、国籍等
              _buildSectionHeader(ctx, tr('identity_info')),
              _buildModalRow(ctx, tr('name'), fullName),
              _buildModalRow(ctx, tr('local_name'), nativeName),
              _buildModalRow(ctx, tr('gender'), gender),
              _buildModalRow(ctx, tr('id_type'), idType),
              _buildModalRow(ctx, tr('id_number'), idNumber),
              _buildModalRow(ctx, tr('birth_date'), birthDate),
              _buildModalRow(ctx, tr('nationality'), nationality),
              _buildModalRow(ctx, tr('occupation'), occupation),

              // 联系方式：邮箱与手机号
              _buildSectionHeader(ctx, tr('contact_info')),
              _buildModalRow(ctx, tr('email'), email),
              _buildModalRow(ctx, tr('phone_number'), phone),

              // 地址信息：国家/地区、省市区、详细地址及邮编
              _buildSectionHeader(ctx, tr('address_info')),
              _buildModalRow(ctx, tr('country_region'), country),
              _buildModalRow(ctx, tr('region'), region),
              _buildModalRow(ctx, tr('province_state'), state),
              _buildModalRow(ctx, tr('city'), city),
              _buildModalRow(ctx, tr('detailed_address'), address),
              _buildModalRow(ctx, tr('postal_code'), postalCode),
              _buildModalRow(ctx, tr('local_language_address'), nativeAddress),

              // 证件照片：按需展示正面、背面与人像
              if (cardFrontUrl.isNotEmpty ||
                  cardBackUrl.isNotEmpty ||
                  cardPersonUrl.isNotEmpty) ...[
                _buildSectionHeader(ctx, tr('id_photo')),
                if (cardFrontUrl.isNotEmpty)
                  _buildPhotoRow(ctx, tr('id_photo_front'), cardFrontUrl),
                if (cardBackUrl.isNotEmpty)
                  _buildPhotoRow(ctx, tr('id_photo_back'), cardBackUrl),
                if (cardPersonUrl.isNotEmpty)
                  _buildPhotoRow(ctx, tr('portrait_photo'), cardPersonUrl),
              ],
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  /// 呼出收款人详情弹窗（严格对齐 Web 端 PayeeDetail 模块及 APP 截图视觉规范）
  void _showPayeeDetailBottomSheet(BuildContext context, dynamic payee) {
    final extData =
        payee is Map && payee['extData'] is Map ? payee['extData'] as Map : {};

    // 1. 基础信息
    final id = (payee['id'] ??
            extData['id'] ??
            payee['receiverId'] ??
            extData['receiverId'] ??
            '--')
        .toString();
    final currency = (extData['payoutCurrency'] ??
            extData['receiverCurrency'] ??
            payee['receiverCurrency'] ??
            payee['payoutCurrency'] ??
            '--')
        .toString();
    final transferType =
        (extData['transferType'] ?? payee['transferType'] ?? 'C2C')
            .toString()
            .toUpperCase();
    final paymentMethod =
        MSXGlobalTransferStrings.tr(context, 'bank_transfer');

    // 2. 合规信息
    final status =
        (payee['status'] ?? extData['auditStatus'] ?? '--').toString();
    final reasons = _extractReasons(payee);

    // 3. 银行信息
    final bankId = (extData['receiverBankId'] ??
            payee['bankId'] ??
            extData['bankId'] ??
            payee['receiverBankId'] ??
            '--')
        .toString();
    final bankName = (extData['receiverBankName'] ??
            payee['bankName'] ??
            extData['bankName'] ??
            '--')
        .toString();
    final bankCode = (extData['receiverBankCode'] ??
            payee['bankCode'] ??
            payee['receiverBankCode'] ??
            '--')
        .toString();
    final branchName = (extData['receiverBankBranchName'] ??
            extData['receiverBranchName'] ??
            payee['branchName'] ??
            payee['receiverBankBranchName'] ??
            '--')
        .toString();
    final branchCode = (extData['receiverBankBranchCode'] ??
            payee['branchCode'] ??
            payee['receiverBankBranchCode'] ??
            '--')
        .toString();
    final bankProvince = (extData['receiverBankState'] ??
            extData['receiverBankProvince'] ??
            payee['bankProvince'] ??
            payee['receiverBankState'] ??
            payee['state'] ??
            '--')
        .toString();
    final bankCity = (extData['receiverBankCity'] ??
            payee['bankCity'] ??
            payee['receiverBankCity'] ??
            '--')
        .toString();
    final rawAccount = (extData['receiverBankAccountNumber'] ??
            extData['bankAccountNumber'] ??
            payee['accountNumber'] ??
            payee['cardNumber'] ??
            '')
        .toString();
    final bankAccount = _maskBankAccount(rawAccount);
    final accountType = (extData['receiverBankAccountType'] ??
            extData['accountType'] ??
            payee['accountType'] ??
            '--')
        .toString();
    final accountHolder = (extData['receiverAccountHolderName'] ??
            extData['receiverAccountHolder'] ??
            payee['accountHolder'] ??
            '--')
        .toString();
    final swiftCode =
        (extData['swiftCode'] ?? payee['swiftCode'] ?? '').toString();

    // 4. 身份信息
    final firstName = (extData['receiverFirstName'] ??
            payee['receiverFirstName'] ??
            payee['firstName'] ??
            '')
        .toString();
    final lastName = (extData['receiverLastName'] ??
            payee['receiverLastName'] ??
            payee['lastName'] ??
            '')
        .toString();
    final fullName = '$firstName $lastName'.trim().isNotEmpty
        ? '$firstName $lastName'.trim()
        : (payee['receiverName'] ?? payee['name'] ?? '--').toString();

    final nativeFirst = (extData['receiverNativeFirstName'] ??
            payee['receiverNativeFirstName'] ??
            payee['nativeFirstName'] ??
            '')
        .toString();
    final nativeLast = (extData['receiverNativeLastName'] ??
            payee['receiverNativeLastName'] ??
            payee['nativeLastName'] ??
            '')
        .toString();
    final nativeName = '$nativeFirst $nativeLast'.trim().isNotEmpty
        ? '$nativeFirst $nativeLast'.trim()
        : '--';

    final rawGender = (extData['receiverGender'] ??
            extData['gender'] ??
            payee['gender'] ??
            '')
        .toString();
    final gender = _formatGender(context, rawGender);

    final rawIdType = (extData['receiverIdType'] ??
            extData['idType'] ??
            payee['idType'] ??
            '')
        .toString();
    final idType = _formatIdType(context, rawIdType);

    final rawIdNumber = (extData['receiverIdNumber'] ??
            extData['idNumber'] ??
            payee['idNumber'] ??
            '')
        .toString();
    final idNumber = _maskIdNumber(rawIdNumber);
    final birthDate = (extData['receiverDateOfBirth'] ??
            extData['dateOfBirth'] ??
            payee['dateOfBirth'] ??
            '--')
        .toString();
    final nationality = (extData['receiverNationality'] ??
            extData['nationality'] ??
            payee['nationality'] ??
            '--')
        .toString();
    final occupation = (extData['receiverOccupation'] ??
            extData['occupation'] ??
            payee['occupation'] ??
            '--')
        .toString();

    // 5. 联系方式
    final email =
        (extData['receiverEmail'] ?? extData['email'] ?? payee['email'] ?? '--')
            .toString();
    final areaCode = (extData['receiverMobileAreaCode'] ??
            extData['areaCode'] ??
            payee['areaCode'] ??
            payee['mobileAreaCode'] ??
            '')
        .toString();
    final mobile = (extData['receiverMobileNumber'] ??
            extData['mobileNumber'] ??
            payee['mobileNumber'] ??
            payee['mobile'] ??
            '')
        .toString();
    final phone = (areaCode.isNotEmpty || mobile.isNotEmpty)
        ? '$areaCode $mobile'.trim()
        : '--';

    // 6. 地址信息
    final country = (extData['receiverCountry'] ??
            extData['country'] ??
            payee['country'] ??
            '--')
        .toString();
    final region = (extData['receiverRegion'] ??
            extData['region'] ??
            payee['region'] ??
            '--')
        .toString();
    final state =
        (extData['receiverState'] ?? extData['state'] ?? payee['state'] ?? '--')
            .toString();
    final city =
        (extData['receiverCity'] ?? extData['city'] ?? payee['city'] ?? '--')
            .toString();
    final address = (extData['receiverAddress'] ??
            extData['address'] ??
            payee['address'] ??
            '--')
        .toString();
    final postalCode = (extData['receiverZipCode'] ??
            extData['postalCode'] ??
            extData['zipCode'] ??
            payee['postalCode'] ??
            payee['zipCode'] ??
            '--')
        .toString();
    final nativeAddress = (extData['receiverNativeAddress'] ??
            extData['nativeAddress'] ??
            payee['nativeAddress'] ??
            '--')
        .toString();

    // 7. 证件照片
    final cardFrontUrl =
        (extData['cardFrontUrl'] ?? payee['cardFrontUrl'] ?? '').toString();
    final cardBackUrl =
        (extData['cardBackUrl'] ?? payee['cardBackUrl'] ?? '').toString();
    final cardPersonUrl =
        (extData['cardPersonUrl'] ?? payee['cardPersonUrl'] ?? '').toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        String tr(String key) => MSXGlobalTransferStrings.tr(ctx, key);
        return _buildDetailBottomSheetWrapper(
          context: ctx,
          title: tr('payee_detail'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 基础信息：包含收款人ID、币种、转账类型、支付方式等
              _buildSectionHeader(ctx, tr('basic_info')),
              _buildModalRow(ctx, tr('payee_id'), id),
              _buildModalRow(ctx, tr('currency'), currency),
              _buildModalRow(ctx, tr('transfer_type'), transferType),
              _buildModalRow(ctx, tr('payment_method'), paymentMethod),

              // 合规信息：展示带背景色的 KYC 状态标签及被拒绝原因
              _buildSectionHeader(ctx, tr('compliance_info')),
              _buildModalKycStatusRow(ctx, tr('kyc_status'), status, reasons),

              // 银行信息：完整银行详情
              _buildSectionHeader(ctx, tr('bank_info')),
              _buildModalRow(ctx, tr('bank_id'), bankId),
              _buildModalRow(ctx, tr('bank_name'), bankName),
              _buildModalRow(ctx, tr('bank_code'), bankCode),
              _buildModalRow(ctx, tr('branch_name'), branchName),
              _buildModalRow(ctx, tr('branch_code'), branchCode),
              _buildModalRow(ctx, tr('bank_province'), bankProvince),
              _buildModalRow(ctx, tr('bank_city'), bankCity),
              _buildModalRow(ctx, tr('bank_account'), bankAccount),
              _buildModalRow(ctx, tr('account_type'), accountType),
              _buildModalRow(ctx, tr('account_holder'), accountHolder),
              if (swiftCode.isNotEmpty && swiftCode != '--')
                _buildModalRow(ctx, 'SWIFT', swiftCode),

              // 身份信息：姓名、性别、证件类型、证件号码、出生日期、国籍等
              _buildSectionHeader(ctx, tr('identity_info')),
              _buildModalRow(ctx, tr('name'), fullName),
              _buildModalRow(ctx, tr('local_name'), nativeName),
              _buildModalRow(ctx, tr('gender'), gender),
              _buildModalRow(ctx, tr('id_type'), idType),
              _buildModalRow(ctx, tr('id_number'), idNumber),
              _buildModalRow(ctx, tr('birth_date'), birthDate),
              _buildModalRow(ctx, tr('nationality'), nationality),
              _buildModalRow(ctx, tr('occupation'), occupation),

              // 联系方式：邮箱与手机号
              _buildSectionHeader(ctx, tr('contact_info')),
              _buildModalRow(ctx, tr('email'), email),
              _buildModalRow(ctx, tr('phone_number'), phone),

              // 地址信息：国家/地区、省市区、详细地址及邮编
              _buildSectionHeader(ctx, tr('address_info')),
              _buildModalRow(ctx, tr('country_region'), country),
              _buildModalRow(ctx, tr('region'), region),
              _buildModalRow(ctx, tr('province_state'), state),
              _buildModalRow(ctx, tr('city'), city),
              _buildModalRow(ctx, tr('detailed_address'), address),
              _buildModalRow(ctx, tr('postal_code'), postalCode),
              _buildModalRow(ctx, tr('local_language_address'), nativeAddress),

              // 证件照片：按需展示正面、背面与人像
              if (cardFrontUrl.isNotEmpty ||
                  cardBackUrl.isNotEmpty ||
                  cardPersonUrl.isNotEmpty) ...[
                _buildSectionHeader(ctx, tr('id_photo')),
                if (cardFrontUrl.isNotEmpty)
                  _buildPhotoRow(ctx, tr('id_photo_front'), cardFrontUrl),
                if (cardBackUrl.isNotEmpty)
                  _buildPhotoRow(ctx, tr('id_photo_back'), cardBackUrl),
                if (cardPersonUrl.isNotEmpty)
                  _buildPhotoRow(ctx, tr('portrait_photo'), cardPersonUrl),
              ],
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  /// 详情弹窗统一包裹容器：严格按照设计稿规范去除顶部横线，左对齐标题，内容滚动展示
  Widget _buildDetailBottomSheetWrapper({
    required BuildContext context,
    required String title,
    required Widget content,
  }) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 顶部手势拖动条：居中胶囊形指示条
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 8, bottom: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.cvColors().borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // 顶部标题：左对齐大标题，严格对齐设计稿规范
          Padding(
            padding:
                const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 8),
            child: Text(
              title,
              style: context.font18().copyWith(
                    fontWeight: FontWeight.bold,
                    color: context.cvColors().textFirst,
                  ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: content,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 12),
        ],
      ),
    );
  }

  /// 分组标题：字号 16px、加粗
  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: Text(
        title,
        style: context.font16().copyWith(
              fontWeight: FontWeight.w600,
              color: context.cvColors().textFirst,
            ),
      ),
    );
  }

  /// 键和值分成两行展示（按照设计稿规范：上面为键12px次要文字，下面为值14px常规文字）
  Widget _buildModalRow(
    BuildContext context,
    String label,
    String value, {
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.font12().copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: FontWeight.w400,
                  height: 1.2,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            value.isNotEmpty ? value : '--',
            style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w400,
                  height: 1.4,
                ),
          ),
        ],
      ),
    );
  }

  /// KYC状态标签项（按照设计稿规范：带背景颜色的标签文字，状态拒绝时附带错误原因）
  Widget _buildModalKycStatusRow(
    BuildContext context,
    String label,
    String status,
    List<String> reasons, {
    bool isLast = false,
  }) {
    final isDark = Get.isDarkMode;
    String statusText;
    Color textColor;
    Color bgColor;

    if (status == 'pass_audit') {
      statusText = MSXGlobalTransferStrings.tr(context, 'approved');
      textColor = const Color(0xFF22C55E);
      bgColor = isDark ? const Color(0xFF143826) : const Color(0xFFE8F9EE);
    } else if (status == 'rejected') {
      statusText = MSXGlobalTransferStrings.tr(context, 'rejected');
      textColor = const Color(0xFFEF4444);
      bgColor = isDark ? const Color(0xFF381015) : const Color(0xFFFEF2F2);
    } else if (status == 'wait_audit') {
      statusText = MSXGlobalTransferStrings.tr(context, 'pending');
      textColor = const Color(0xFFF59E0B);
      bgColor = isDark ? const Color(0xFF382D10) : const Color(0xFFFEF3C7);
    } else {
      statusText = status.isNotEmpty && status != '--' ? status : '--';
      textColor = context.cvColors().textSecond;
      bgColor = isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6);
    }

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.font12().copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: FontWeight.w400,
                  height: 1.2,
                ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              statusText,
              style: context.font12().copyWith(
                    color: textColor,
                    fontWeight: MSXFontWeightXT.medium,
                  ),
            ),
          ),
          if (status == 'rejected' && reasons.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...reasons.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Text(
                      '${entry.key + 1}. ${entry.value}',
                      style: context.font12().copyWith(
                            color: const Color(0xFFEF4444),
                            height: 1.4,
                          ),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  /// 证件照片展示项（键和图片分成两行展示）
  Widget _buildPhotoRow(BuildContext context, String label, String url) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.font12().copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: FontWeight.w400,
                  height: 1.2,
                ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 160,
              width: double.infinity,
              color: Get.isDarkMode
                  ? const Color(0xFF2B2E33)
                  : const Color(0xFFF2F4F6),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: context.cvColors().textSecond,
                    size: 32,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 性别枚举多语言展示映射（兼容 M/F、1/2 与英文枚举）
  String _formatGender(BuildContext context, String raw) {
    final normalized = raw.trim().toUpperCase();
    if (normalized == 'M' || normalized == '1' || normalized == 'MALE') {
      return MSXGlobalTransferStrings.tr(context, 'male');
    }
    if (normalized == 'F' || normalized == '2' || normalized == 'FEMALE') {
      return MSXGlobalTransferStrings.tr(context, 'female');
    }
    return raw.isNotEmpty ? raw : '--';
  }

  /// 证件类型枚举多语言展示映射（兼容数值枚举与标准英文标识）
  String _formatIdType(BuildContext context, String raw) {
    final normalized = raw.trim().toUpperCase();
    if (normalized == '1' ||
        normalized == 'ID_CARD' ||
        normalized == 'IDENTIFICATION') {
      return MSXGlobalTransferStrings.tr(context, 'id_card');
    }
    if (normalized == '2' || normalized == 'PASSPORT') {
      return MSXGlobalTransferStrings.tr(context, 'passport');
    }
    if (normalized == 'WORK_PERMIT') {
      return MSXGlobalTransferStrings.tr(context, 'work_permit');
    }
    if (normalized == 'OTHERS' || normalized == 'OTHER') {
      return MSXGlobalTransferStrings.tr(context, 'other');
    }
    return raw.isNotEmpty ? raw : '--';
  }

  /// 账号每 4 位添加横杠
  String _groupByFourWithHyphen(String str) {
    if (str.isEmpty) return '--';
    final cleaned = str.replaceAll('-', '').replaceAll(' ', '');
    final buffer = StringBuffer();
    for (int i = 0; i < cleaned.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write('-');
      buffer.write(cleaned[i]);
    }
    return buffer.toString();
  }

  /// 格式化时间戳为 YYYY-MM-DD HH:mm
  String _formatDateTime(dynamic ts) {
    if (ts == null) return '--';
    try {
      final int ms = ts is int ? ts : int.tryParse(ts.toString()) ?? 0;
      if (ms == 0) return ts.toString();
      final d = DateTime.fromMillisecondsSinceEpoch(ms);
      final y = d.year;
      final m = d.month.toString().padLeft(2, '0');
      final day = d.day.toString().padLeft(2, '0');
      final hh = d.hour.toString().padLeft(2, '0');
      final mm = d.minute.toString().padLeft(2, '0');
      return '$y-$m-$day $hh:$mm';
    } catch (e) {
      debugPrint(
        '[MSXGlobalTabsWidget] _formatDateTime fallback: ${e.runtimeType}',
      );
      return ts.toString();
    }
  }

  /// 格式化千分位数值
  String _toThousands(dynamic num) {
    if (num == null) return '--';
    final parts = num.toString().split('.');
    final integerPart = parts[0];
    final decimalPart = parts.length > 1 ? '.${parts[1]}' : '';
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final formattedInt =
        integerPart.replaceAllMapped(reg, (Match m) => '${m[1]},');
    return '$formattedInt$decimalPart';
  }
}
