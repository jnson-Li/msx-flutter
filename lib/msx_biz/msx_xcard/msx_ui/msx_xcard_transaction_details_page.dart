import 'package:flutter/services.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_details_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_auth_transactions_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_records_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_indicator.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_activation_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_recharge_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_freeze_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_set_cardholder_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

class MSXXCardTransactionDetailsPage extends StatefulWidget {
  static const Key tabsContainerKey = Key('xcard_detail_tabs_container');
  static const Key brandLogoKey = Key('xcard_detail_brand_logo');
  static const Key msxLogoKey = Key('xcard_detail_msx_logo');
  static const Color lightBottomBorderColor = Color(0xFFEBEDF1);
  static const Color darkBottomBorderColor = Color(0xFF2B2E33);

  final String cardNo;
  final String cardNumber;
  final MSXXCardRepository? repository;
  final Future<bool> Function(BuildContext)? activationKycCheck;

  const MSXXCardTransactionDetailsPage({
    super.key,
    required this.cardNo,
    required this.cardNumber,
    this.repository,
    this.activationKycCheck,
  });

  @override
  State<MSXXCardTransactionDetailsPage> createState() =>
      _MSXXCardTransactionDetailsPageState();
}

class _MSXXCardTransactionDetailsPageState
    extends State<MSXXCardTransactionDetailsPage> {
  late MSXXCardTransactionDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(
      MSXXCardTransactionDetailsController(repository: widget.repository),
    );
    _controller.cardNo = widget.cardNo;
    _controller.cardNumber = widget.cardNumber;
    _controller.seedInitialCardInfoIfAvailable();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.fetchCardDetail();
      }
    });
  }

  @override
  void dispose() {
    _controller.clearPrivacyInfo();
    if (Get.isRegistered<MSXXCardTransactionDetailsController>()) {
      Get.delete<MSXXCardTransactionDetailsController>();
    }
    super.dispose();
  }

  void _copyToClipboard(String text) {
    if (text.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: text));
      XCMToast.success(context.l10n().copy_success);
    }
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

  /// 解析当前上下文对应的双主题色板
  MSXColors _resolveThemeColors(BuildContext context, {required bool isDark}) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors;
    }
    return isDark ? MSXColors.dark() : MSXColors.light();
  }

  @override
  Widget build(BuildContext context) {
    final outerIsDark = _isDarkTheme(context);
    final outerColors = _resolveThemeColors(context, isDark: outerIsDark);
    return Scaffold(
      backgroundColor: outerColors.bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().xcard_transaction_details,
        backgroundColor: outerColors.bgFirst,
      ),
      body: DefaultTabController(
        length: 2,
        child: NestedScrollView(
            headerSliverBuilder: (headerContext, innerBoxIsScrolled) {
              final isDark = _isDarkTheme(headerContext);
              final colors =
                  _resolveThemeColors(headerContext, isDark: isDark);
              return [
                SliverToBoxAdapter(
                  // NestedScrollView 的 headerSliverBuilder 属于延迟构建回调，不在外层 Obx 的同步依赖收集作用域内；
                  // 此处显式包裹 Obx 订阅 cardPrivacyInfo 与 cardInfo，确保 2FA 验证通过后卡号、有效期、CVV 明文及余额刷新能即时重绘。
                  child: Obx(
                    () => Column(
                      children: [
                        _buildTopCard(headerContext),
                        _buildActionButtons(headerContext),
                        _buildBasicInfo(headerContext),
                      ],
                    ),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SliverAppBarDelegate(
                    child: Container(
                      key: MSXXCardTransactionDetailsPage.tabsContainerKey,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: colors.bgFirst,
                        border: Border(
                          bottom: BorderSide(
                            color: isDark
                                ? MSXXCardTransactionDetailsPage
                                    .darkBottomBorderColor
                                : MSXXCardTransactionDetailsPage
                                    .lightBottomBorderColor,
                            width: 1.0,
                          ),
                        ),
                      ),
                      child: TabBar(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        isScrollable: true,
                        labelPadding:
                            const EdgeInsets.symmetric(horizontal: 8.0),
                        indicator: FixedUnderlineTabIndicator(
                          width: 16.0,
                          height: 3.0,
                          color: colors.textFirst,
                        ),
                        labelColor: colors.textFirst,
                        unselectedLabelColor: colors.textSecond,
                        labelStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                        unselectedLabelStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w500),
                        dividerColor: Colors.transparent,
                        tabAlignment: TabAlignment.start,
                        tabs: [
                          Tab(text: headerContext.l10n().xcard_auth_transactions),
                          Tab(
                              text: headerContext
                                  .l10n()
                                  .xcard_transaction_records),
                        ],
                      ),
                    ),
                  ),
                ),
              ];
            },
            body: TabBarView(
              children: [
                MSXXCardAuthTransactionsWidget(
                  cardNo: _controller.cardNo,
                ),
                MSXXCardTransactionRecordsWidget(
                  cardNo: _controller.cardNo,
                ),
              ],
            ),
          ),
        ),
    );
  }

  Widget _buildTopCard(BuildContext context) {
    final info = _controller.cardInfo;
    final privacyInfo = _controller.cardPrivacyInfo.value;
    final isVisible = privacyInfo != null;

    // 卡片敏感信息解析：当 2FA 校验通过（privacyInfo 非空）时展示接口返回的完整卡号、有效期与 CVV 明文；
    // 关闭眼睛或未验证时回退展示掩码卡号（前 6 后 4）、**/** 与 ***，避免明文残留。
    final privacyCardNumber = privacyInfo?['cardNumber']?.toString().trim() ?? '';
    final infoCardNumber = info['cardNumber']?.toString().trim() ?? '';
    final baseCardNumber =
        infoCardNumber.isNotEmpty ? infoCardNumber : _controller.cardNumber;
    final cardNumberRaw =
        (isVisible && privacyCardNumber.isNotEmpty) ? privacyCardNumber : baseCardNumber;

    String formattedCardNumber = cardNumberRaw;
    if (!isVisible || cardNumberRaw.contains('*')) {
      String cleanNum = cardNumberRaw.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
      if (cleanNum.length >= 10) {
        int lastLen = cleanNum.length - 6 > 4 ? 4 : cleanNum.length - 6;
        if (lastLen > 0) {
          formattedCardNumber =
              '${cleanNum.substring(0, 6)} ****** ${cleanNum.substring(cleanNum.length - lastLen)}';
        }
      }
    } else {
      String digits = cardNumberRaw.replaceAll(RegExp(r'\D+'), '');
      if (digits.isNotEmpty) {
        formattedCardNumber = digits
            .replaceAllMapped(
                RegExp(r'.{1,4}'), (match) => '${match.group(0)} ')
            .trim();
      }
    }

    final privacyExpire = privacyInfo?['expireDate']?.toString().trim() ?? '';
    final expireDate =
        (isVisible && privacyExpire.isNotEmpty) ? privacyExpire : '**/**';
    final privacyCvv = privacyInfo?['cvv']?.toString().trim() ?? '';
    final cvv = (isVisible && privacyCvv.isNotEmpty) ? privacyCvv : '***';
    final brand = info['organizationCode']?.toString() ?? 'VISA';

    final isMasterCard = brand.toLowerCase() == 'mastercard';
    final isDark = _isDarkTheme(context);
    final colors = _resolveThemeColors(context, isDark: isDark);
    // 对齐 Web `bankcard-detailtrading.jsx`：顶部左侧卡组织图标与右侧 MSX Logo 按浅色/深色主题切换对应资源
    final brandAsset = isMasterCard
        ? (isDark
            ? MsximageAsset.assetPngMsxXcardMastercardDark
            : MsximageAsset.assetPngMsxXcardMastercard)
        : (isDark
            ? MsximageAsset.assetPngMsxXcardVisaDark
            : MsximageAsset.assetPngMsxXcardVisa);
    final msxLogoAsset = isDark
        ? MsximageAsset.assetPngMsxXcardLogoDark
        : MsximageAsset.assetPngMsxXcardLogo;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Image.asset(
                brandAsset,
                key: MSXXCardTransactionDetailsPage.brandLogoKey,
                height: 40,
                errorBuilder: (context, error, stackTrace) => Text(
                  brand,
                  style: context.font24().copyWith(
                        color: colors.textFirst,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                ),
              ),
              Image.asset(
                msxLogoAsset,
                key: MSXXCardTransactionDetailsPage.msxLogoKey,
                height: 22,
                errorBuilder: (context, error, stackTrace) => Text(
                  'MSX',
                  style: context.font18().copyWith(
                        color: colors.textFirst,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            formattedCardNumber,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.font20().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 24),
          _buildTopRow(
            context,
            MSXGlobalTransferStrings.tr(context, 'xcard_validity_period'),
            expireDate,
          ),
          const SizedBox(height: 12),
          _buildCvvRow(context, 'CVV', cvv),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final status = _controller.cardInfo['status']?.toString();

    if (status == 'normal') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          children: [
            Expanded(
              child: MSXGeneralButton(
                label:
                    MSXGlobalTransferStrings.tr(context, 'xcard_recharge_btn'),
                style: MSXGeneralButtonStyle.primary,
                expanded: true,
                onTap: () {
                  final cardNo = (_controller.cardInfo['card_no'] ??
                          _controller.cardInfo['cardNo'] ??
                          widget.cardNo)
                      .toString();
                  showXCardRechargeDialog(
                    context,
                    cardNo,
                    initialCardNumber: (_controller.cardInfo['cardNumber'] ??
                            widget.cardNumber)
                        .toString(),
                    onSuccess: () {
                      _controller.fetchCardDetail();
                    },
                  );
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: MSXGeneralButton(
                label: context.l10n().jc_freeze,
                style: MSXGeneralButtonStyle.secondary,
                expanded: true,
                onTap: () {
                  // 唤起冻卡流程，冻结成功后同步刷新详情页与全局卡列表状态
                  final targetCardNo = (_controller.cardInfo['card_no'] ??
                          _controller.cardInfo['cardNo'] ??
                          widget.cardNo)
                      .toString();
                  showXCardFreezeDialog(
                    context,
                    targetCardNo,
                    cardStatus: status ?? 'normal',
                    onSuccess: () {
                      _controller.fetchCardDetail();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
    } else if (status == 'freeze') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          children: [
            Expanded(
              child: MSXGeneralButton(
                label: MSXGlobalTransferStrings.tr(
                  context,
                  'xcard_contact_support_unfreeze',
                ),
                style: MSXGeneralButtonStyle.primary,
                expanded: true,
                onTap: () {
                  showXCardFreezeDialog(
                    context,
                    widget.cardNo,
                    cardStatus: 'freeze',
                  );
                },
              ),
            ),
          ],
        ),
      );
    } else if (status == 'un_activated') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          children: [
            Expanded(
              child: MSXGeneralButton(
                label: MSXGlobalTransferStrings.tr(
                  context,
                  'xcard_activate_card_btn',
                ),
                style: MSXGeneralButtonStyle.primary,
                expanded: true,
                onTap: () {
                  final targetCardNo = [
                    _controller.cardInfo['card_no'],
                    _controller.cardInfo['cardNo'],
                    widget.cardNo,
                  ].map((e) => e?.toString().trim() ?? '').firstWhere(
                        (e) => e.isNotEmpty,
                        orElse: () => '',
                      );
                  final targetCardNumber = [
                    _controller.cardInfo['cardNumber'],
                    _controller.cardInfo['card_number'],
                    targetCardNo,
                    widget.cardNumber,
                  ].map((e) => e?.toString().trim() ?? '').firstWhere(
                        (e) => e.isNotEmpty,
                        orElse: () => '',
                      );
                  showXCardActivationBottomSheet(
                    context,
                    cardNumber: targetCardNumber,
                    cardNo: targetCardNo,
                    repository: widget.repository,
                    kycBenefitCheck: widget.activationKycCheck,
                    onSuccess: () {
                      _controller.fetchCardDetail();
                      if (Get.isRegistered<MSXXcardController>()) {
                        Get.find<MSXXcardController>()
                            .fetchCardList(showLoading: false);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildBasicInfo(BuildContext context) {
    final rawInfo = _controller.cardInfo;
    final Map info = rawInfo['data'] is Map ? rawInfo['data'] as Map : rawInfo;
    final Map wsbUserInfo =
        info['wsbUserInfo'] is Map ? info['wsbUserInfo'] as Map : {};

    final firstName = info['firstName']?.toString() ?? '';
    final lastName = info['lastName']?.toString() ?? '';
    final cardHolder = MSXXCardHolderNameHelper.formatCardholderName(
      firstName,
      lastName,
    );

    final wsbEmail = wsbUserInfo['email']?.toString().trim() ?? '';
    final infoEmail = info['email']?.toString().trim() ?? '';
    final holderEmail =
        _controller.holderDetail?['email']?.toString().trim() ?? '';
    final email = wsbEmail.isNotEmpty
        ? wsbEmail
        : (infoEmail.isNotEmpty ? infoEmail : holderEmail);

    final wsbAmount = wsbUserInfo['amount']?.toString().trim() ?? '';
    final infoBalance = info['available_balance']?.toString().trim() ?? '';
    final availableBalance = wsbAmount.isNotEmpty
        ? wsbAmount
        : (infoBalance.isNotEmpty ? infoBalance : '0.00');
    final status = info['status']?.toString() ?? 'normal';

    // 对齐 Web `bankcard-detailtrading.jsx`：单笔交易额度优先读取 `preTransactionAmount` 并拼接 USD，兼容 `limit`
    final preTxAmt = (info['preTransactionAmount'] ??
            wsbUserInfo['preTransactionAmount'])
        ?.toString()
        .trim() ??
        '';
    final rawLimit = info['limit']?.toString().trim() ?? '';
    final String limit;
    if (preTxAmt.isNotEmpty) {
      limit = preTxAmt.toUpperCase().contains('USD')
          ? preTxAmt
          : '${preTxAmt}USD';
    } else if (rawLimit.isNotEmpty) {
      limit = rawLimit;
    } else {
      limit = '--';
    }

    // determine status display
    String statusText =
        MSXGlobalTransferStrings.tr(context, 'xcard_status_normal_label');
    Color statusColor = const Color(0xFF4CAF50);
    Color statusBgColor = const Color(0xFFE8F5E9);

    if (status == 'freeze') {
      statusText = context.l10n().xcard_frozen;
      statusColor = const Color(0xFFF44336);
      statusBgColor = const Color(0xFFFFEBEE);
    } else if (status == 'blocked') {
      statusText = MSXGlobalTransferStrings.tr(context, 'xcard_blocked');
      statusColor = const Color(0xFFF44336);
      statusBgColor = const Color(0xFFFFEBEE);
    } else if (status == 'un_activated') {
      statusText = MSXGlobalTransferStrings.tr(
        context,
        'xcard_status_unactivated_label',
      );
      statusColor = const Color(0xFFFF9800);
      statusBgColor = const Color(0xFFFFF3E0);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().xcard_kyc_basic_info,
                style: context.font16().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.bold,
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
                        color: statusColor,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      MSXGlobalTransferStrings.tr(
                        context,
                        'xcard_available_balance',
                      ),
                      style: context.font14().copyWith(
                            color: context.cvColors().textThird,
                          ),
                    ),
                    GestureDetector(
                      onTap: () => _controller.fetchCardDetail(isRefresh: true),
                      child: SvgPicture.asset(
                        'assets/msxImage/msx_xcard_reload.svg',
                        width: 16,
                        height: 16,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '\$ $availableBalance',
                  style: context.font24().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildCardholderInfoRow(context, cardHolder),
          const SizedBox(height: 16),
          _buildInfoRow(
            context,
            context.l10n().xcard_label_email,
            email,
            showCopy: false,
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            context,
            MSXGlobalTransferStrings.tr(
              context,
              'xcard_single_transaction_limit',
            ),
            limit,
            showCopy: false,
          ),
        ],
      ),
    );
  }

  /// 唤起设置/编辑持卡人弹窗（对齐 Web `openSetHolderSheet` + `handleHolderNameConfirm`）
  void _openSetHolderSheet(BuildContext pageContext) {
    final status = _controller.cardInfo['status']?.toString();
    if (status == 'blocked') {
      XCMToast.message(
        MSXGlobalTransferStrings.tr(pageContext, 'xcard_blocked'),
      );
      return;
    }

    final initialFirstName =
        _controller.cardInfo['firstName']?.toString().trim() ?? '';
    final initialLastName =
        _controller.cardInfo['lastName']?.toString().trim() ?? '';
    final fetchFailedMsg = MSXGlobalTransferStrings.tr(
      pageContext,
      'xcard_cardholder_detail_fetch_failed',
    );
    final successMsg = MSXGlobalTransferStrings.tr(
      pageContext,
      'xcard_operation_success',
    );
    final fallbackFailedMsg = MSXGlobalTransferStrings.tr(
      pageContext,
      'xcard_operation_failed_retry',
    );
    final verifyTitle = pageContext.l10n().xcard_view_sensitive_info_title;
    final verifySubtitle =
        pageContext.l10n().xcard_view_sensitive_info_google_desc;

    showXCardSetCardholderSheet(
      pageContext,
      initialFirstName: initialFirstName,
      initialLastName: initialLastName,
      onConfirm: (firstName, lastName) async {
        final merchantOrderNo = await _controller.ensureMerchantOrderNo();
        if (!mounted) return;
        if (merchantOrderNo == null || merchantOrderNo.isEmpty) {
          XCMToast.message(fetchFailedMsg);
          return;
        }

        Navigator.of(context).pop();
        if (!mounted) return;

        final dialogKey = GlobalKey<MSXXCardVerifyDialogState>();
        showXCardVerifyDialog(
          context,
          dialogKey: dialogKey,
          title: verifyTitle,
          subtitle: verifySubtitle,
          repository: _controller.repository,
          onConfirm: (code) async {
            final res = await _controller.submitUpdateHolder(
              firstName: firstName,
              lastName: lastName,
              twoFACode: code,
            );
            if (res.isSuccess) {
              dialogKey.currentState?.closeDialog();
              if (mounted) {
                XCMToast.success(successMsg);
              }
            } else {
              final errMsg = res.errorMessage ?? fallbackFailedMsg;
              dialogKey.currentState?.showErrorMsg(errMsg);
            }
          },
        );
      },
    );
  }

  Widget _buildCardholderInfoRow(BuildContext context, String cardHolder) {
    final displayValue = cardHolder.isNotEmpty
        ? cardHolder
        : MSXGlobalTransferStrings.tr(context, 'xcard_set_btn');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            MSXGlobalTransferStrings.tr(context, 'xcard_cardholder'),
            style: context.font14().copyWith(
                  color: context.cvColors().textThird,
                ),
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: GestureDetector(
                  key: const Key('xcard_detail_edit_holder_btn'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openSetHolderSheet(context),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          displayValue,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.font14().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: context.cvColors().textThird,
                      ),
                    ],
                  ),
                ),
              ),
              if (cardHolder.isNotEmpty) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  key: const Key('xcard_detail_copy_holder_btn'),
                  onTap: () => _copyToClipboard(cardHolder),
                  child: SvgPicture.asset(
                    'assets/msxImage/msx_xcard_copy.svg',
                    width: 16,
                    height: 16,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTopRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.font14().copyWith(
                color: context.cvColors().textThird,
              ),
        ),
        Text(
          value.isNotEmpty ? value : '--',
          style: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }

  Widget _buildCvvRow(BuildContext context, String label, String value) {
    final isVisible = _controller.cardPrivacyInfo.value != null;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.font14().copyWith(
                color: context.cvColors().textThird,
              ),
        ),
        Row(
          children: [
            Text(
              value,
              style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              key: const Key('xcard_detail_cvv_eye_btn'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (isVisible) {
                  _controller.togglePrivacyInfo();
                } else {
                  final dialogKey = GlobalKey<MSXXCardVerifyDialogState>();
                  final targetCardNo = _controller.cardNo.isNotEmpty
                      ? _controller.cardNo
                      : (_controller.cardInfo['card_no'] ??
                              _controller.cardInfo['cardNo'] ??
                              '')
                          .toString();
                  final targetCardNumber = _controller.cardNumber.isNotEmpty
                      ? _controller.cardNumber
                      : _controller.cardInfo['cardNumber']?.toString();
                  showXCardVerifyDialog(
                    context,
                    dialogKey: dialogKey,
                    title: context.l10n().xcard_view_sensitive_info_title,
                    subtitle:
                        context.l10n().xcard_view_sensitive_info_google_desc,
                    repository: _controller.repository,
                    onConfirm: (code) async {
                      final errorMsg = await _controller.verifyCardPrivacy(
                        cardNo: targetCardNo,
                        cardNumber: targetCardNumber,
                        twoFACode: code,
                      );
                      if (errorMsg == null) {
                        dialogKey.currentState?.closeDialog();
                      } else {
                        dialogKey.currentState?.showErrorMsg(errorMsg);
                      }
                    },
                  );
                }
              },
              child: SvgPicture.asset(
                isVisible
                    ? MsximageAsset.assetSvgMsxSecurityEyeOpen
                    : MsximageAsset.assetSvgMsxSecurityEyeClose,
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                  context
                      .cvColors()
                      .textFirst, // User said black/white, this maps to theme textFirst (black in light, white in dark)
                  BlendMode.srcIn,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value,
      {required bool showCopy}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: context.font14().copyWith(
                  color: context.cvColors().textThird,
                ),
          ),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value.isNotEmpty ? value : '--',
                  textAlign: TextAlign.right,
                  style: context.font14().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              if (showCopy && value.isNotEmpty) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _copyToClipboard(value),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2.0),
                    child: SvgPicture.asset(
                      'assets/msxImage/msx_xcard_copy.svg',
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ]
            ],
          ),
        ),
      ],
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate({required this.child});
  final Widget child;

  @override
  double get minExtent => 48.0;
  @override
  double get maxExtent => 48.0;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return child != oldDelegate.child;
  }
}
