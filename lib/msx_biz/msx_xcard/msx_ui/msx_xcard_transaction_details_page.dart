import 'package:flutter/services.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_details_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_auth_transactions_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_records_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_indicator.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_recharge_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_freeze_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

class MSXXCardTransactionDetailsPage extends StatefulWidget {
  final String cardNo;
  final String cardNumber;

  const MSXXCardTransactionDetailsPage({
    super.key,
    required this.cardNo,
    required this.cardNumber,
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
    _controller = Get.put(MSXXCardTransactionDetailsController());
    _controller.cardNo = widget.cardNo;
    _controller.cardNumber = widget.cardNumber;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.fetchCardDetail();
    });
  }

  @override
  void dispose() {
    Get.delete<MSXXCardTransactionDetailsController>();
    super.dispose();
  }

  void _copyToClipboard(String text) {
    if (text.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: text));
      XCMToast.success(context.l10n().copy_success);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: '交易详情',
        backgroundColor: context.cvColors().bgFirst,
      ),
      body: Obx(() {
        if (_controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return DefaultTabController(
          length: 2,
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      _buildTopCard(context),
                      _buildActionButtons(context),
                      _buildBasicInfo(context),
                    ],
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SliverAppBarDelegate(
                    child: Container(
                      decoration: BoxDecoration(
                        color: context.cvColors().bgFirst,
                        border: Border(
                          bottom: BorderSide(
                            color: Get.isDarkMode
                                ? const Color(0xFF2B2E33)
                                : const Color(0xFFEBEDF1),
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
                          color: context.cvColors().textFirst,
                        ),
                        labelColor: context.cvColors().textFirst,
                        unselectedLabelColor: context.cvColors().textSecond,
                        labelStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w500),
                        unselectedLabelStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w500),
                        dividerColor: Colors.transparent,
                        tabAlignment: TabAlignment.start,
                        tabs: [
                          Tab(text: context.l10n().xcard_auth_transactions),
                          Tab(text: context.l10n().xcard_transaction_records),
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
        );
      }),
    );
  }

  Widget _buildTopCard(BuildContext context) {
    final info = _controller.cardInfo;
    final privacyInfo = _controller.cardPrivacyInfo.value;
    final isVisible = privacyInfo != null;

    final cardNumberRaw = isVisible
        ? (privacyInfo['cardNumber']?.toString() ??
            info['cardNumber']?.toString() ??
            '')
        : (info['cardNumber']?.toString() ?? '');

    String formattedCardNumber = cardNumberRaw;
    if (!isVisible) {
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
      formattedCardNumber = digits
          .replaceAllMapped(RegExp(r'.{1,4}'), (match) => '${match.group(0)} ')
          .trim();
    }

    final expireDate = isVisible
        ? (privacyInfo['expireDate'] ?? '**/**')
        : (info['expireDate']?.toString() ?? '**/**');
    final cvv = isVisible ? (privacyInfo['cvv']?.toString() ?? '***') : '***';
    final brand = info['organizationCode']?.toString() ?? 'VISA';

    final isMasterCard = brand.toLowerCase() == 'mastercard';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Image.asset(
                isMasterCard
                    ? 'assets/msxImage/msx_xcard_mastercard.png'
                    : 'assets/msxImage/msx_xcard_visa.png',
                height: 40,
                errorBuilder: (context, error, stackTrace) => Text(
                  brand,
                  style: context.font24().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                ),
              ),
              Image.asset(
                'assets/msxImage/msx_xcard_logo.png',
                height: 20,
                errorBuilder: (context, error, stackTrace) => Text(
                  'MSX',
                  style: context.font18().copyWith(
                        color: context.cvColors().textFirst,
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
          _buildTopRow(context, '有效期', expireDate),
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
                label: '充值',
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
                label: '激活卡片',
                style: MSXGeneralButtonStyle.primary,
                expanded: true,
                onTap: () {
                  XCMToast.message('Not implemented yet');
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
    final info = _controller.cardInfo;
    final Map wsbUserInfo =
        info['wsbUserInfo'] is Map ? info['wsbUserInfo'] : {};

    final firstName = info['firstName']?.toString() ?? '';
    final lastName = info['lastName']?.toString() ?? '';
    final cardHolder = '$firstName $lastName'.trim();

    final address1 = info['address1']?.toString() ?? '';
    final city = info['city']?.toString() ?? '';
    final state = info['state']?.toString() ?? '';
    final zipCode = info['zipCode']?.toString() ?? '';
    final country = info['country']?.toString() ?? '';

    final List<String> addressParts = [];
    if (address1.isNotEmpty) addressParts.add(address1);
    if (city.isNotEmpty) addressParts.add(city);
    if (state.isNotEmpty) addressParts.add(state);
    if (zipCode.isNotEmpty) addressParts.add(zipCode);
    if (country.isNotEmpty) addressParts.add(country);
    final address = addressParts.join(', ');

    final email =
        wsbUserInfo['email']?.toString() ?? info['email']?.toString() ?? '';
    final phone = info['phone']?.toString() ?? '';
    final availableBalance = wsbUserInfo['amount']?.toString() ??
        info['available_balance']?.toString() ??
        '0.00';
    final status = info['status']?.toString() ?? 'normal';
    final limit = info['limit']?.toString() ?? '--';

    // determine status display
    String statusText = '正常';
    Color statusColor = const Color(0xFF4CAF50);
    Color statusBgColor = const Color(0xFFE8F5E9);

    if (status == 'freeze') {
      statusText = '已冻结';
      statusColor = const Color(0xFFF44336);
      statusBgColor = const Color(0xFFFFEBEE);
    } else if (status == 'un_activated') {
      statusText = '未激活';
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
                '基本信息',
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
                      '可用余额',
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
          _buildInfoRow(context, '持卡人', cardHolder, showCopy: true),
          const SizedBox(height: 16),
          _buildInfoRow(context, '地址', address, showCopy: true),
          const SizedBox(height: 16),
          _buildInfoRow(context, '邮箱', email, showCopy: false),
          const SizedBox(height: 16),
          _buildInfoRow(context, '手机号', phone, showCopy: false),
          const SizedBox(height: 16),
          _buildInfoRow(context, '单笔交易额度', limit, showCopy: false),
        ],
      ),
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
              onTap: () {
                if (isVisible) {
                  _controller.togglePrivacyInfo();
                } else {
                  final dialogKey = GlobalKey<MSXXCardVerifyDialogState>();
                  showXCardVerifyDialog(
                    context,
                    dialogKey: dialogKey,
                    title: "查看敏感信息",
                    subtitle: "请输入谷歌验证码以查看卡号和CVV。",
                    onConfirm: (code) async {
                      final errorMsg = await _controller.verifyCardPrivacy(
                        cardNo: _controller.cardNo,
                        cardNumber: _controller.cardNumber,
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
