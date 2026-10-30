import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_recharge_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_freeze_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

class MSXXCardShowCardsWidget extends StatefulWidget {
  final MSXXcardController controller;

  const MSXXCardShowCardsWidget({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  State<MSXXCardShowCardsWidget> createState() =>
      _MSXXCardShowCardsWidgetState();
}

class _MSXXCardShowCardsWidgetState extends State<MSXXCardShowCardsWidget> {
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _getCardImage(String? level) {
    switch (level) {
      case 'level_gold':
        return ImagesXcardAsset.assetPngShowCardGrade3;
      case 'level_silver':
      case 'level_silver2':
        return ImagesXcardAsset.assetPngShowCardGrade2;
      case 'level_supreme':
        return ImagesXcardAsset.assetPngShowCardGrade4;
      default:
        return ImagesXcardAsset.assetPngShowCardGrade1;
    }
  }

  bool _isSilverLevel(String? level) {
    return level == 'level_silver' || level == 'level_silver2';
  }

  String _getStatusText(
      BuildContext context, String status, int? isValidActivation) {
    final t = context.l10n();

    if (status == 'normal' && isValidActivation == 1) {
      return t.otc_pay_method_used;
    }
    switch (status) {
      case 'pending':
      case 'processing':
        return 'Processing'; // TODO: replace with proper localization key
      case 'un_activated':
        return t.otc_pay_method_unused;
      case 'normal':
        return t.xcard_normal;
      case 'freeze':
        return t.xcard_frozen;
      case 'blocked':
        return t.xcard_blocked;
      case 'freezing':
        return t.xcard_freezing;
      case 'unfreezing':
        return t.xcard_unfreezing;
      case 'canceling':
        return t.xcard_cancelling_account;
      case 'cancel':
        return t.xcard_cancelled_account;
      case 'fail':
        return t.xcard_card_opening_failed;
      case 'activated_pending':
        return t.xcard_activating;
      default:
        return 'Processing';
    }
  }

  /// 获取卡片激活状态标签的文字颜色（已激活为 #22C55E，未激活等非已激活态为 #FDB022）
  Color _getStatusTextColor(String status, int? isValidActivation) {
    final isActivated = status == 'normal' &&
        (isValidActivation == null || isValidActivation == 1);
    return isActivated ? const Color(0xFF22C55E) : const Color(0xFFFDB022);
  }

  /// 获取卡片激活状态标签的背景颜色（已激活 light #F0FDF4 / dark #022B1B；未激活 light #FFFAEB / dark #361B06）
  Color _getStatusBgColor(
      BuildContext context, String status, int? isValidActivation) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    final isActivated = status == 'normal' &&
        (isValidActivation == null || isValidActivation == 1);
    if (isActivated) {
      return isDark ? const Color(0xFF022B1B) : const Color(0xFFF0FDF4);
    }
    return isDark ? const Color(0xFF361B06) : const Color(0xFFFFFAEB);
  }

  String _formatCardNumber(String? input) {
    if (input == null || input.isEmpty) return '****************';

    if (input.contains('*')) {
      int firstStar = input.indexOf('*');
      int lastStar = input.lastIndexOf('*');
      String prefix =
          input.substring(0, firstStar).replaceAll(RegExp(r'\s+'), '');
      String stars = input.substring(firstStar, lastStar + 1);
      String suffix =
          input.substring(lastStar + 1).replaceAll(RegExp(r'\s+'), '');

      String showPrefix = prefix.length > 6 ? prefix.substring(0, 6) : prefix;
      String showSuffix =
          suffix.length > 4 ? suffix.substring(suffix.length - 4) : suffix;

      List<String> parts = [];
      if (showPrefix.isNotEmpty) parts.add(showPrefix);
      if (stars.isNotEmpty) parts.add(stars);
      if (showSuffix.isNotEmpty) parts.add(showSuffix);
      return parts.join(' ');
    }

    String digits = input.replaceAll(RegExp(r'\D+'), '');
    if (digits.isEmpty) return '';
    return digits
        .replaceAllMapped(RegExp(r'.{1,4}'), (match) => '${match.group(0)} ')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final cards = widget.controller.cardList;
      if (cards.isEmpty) return const SizedBox();

      return Column(
        children: [
          AspectRatio(
            aspectRatio: 343 / 216, // Standard credit card aspect ratio
            child: PageView.builder(
              controller: _pageController,
              itemCount: cards.length,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                });
                widget.controller.setActiveCardIndex(index);
              },
              itemBuilder: (context, index) {
                final card = cards[index];
                return _buildCardItem(context, card, index);
              },
            ),
          ),
          const SizedBox(height: 12),
          _buildPagination(context, cards.length),
        ],
      );
    });
  }

  Widget _buildCardItem(BuildContext context, dynamic card, int index) {
    final String level = card['level'] ?? '';
    final String status = card['status'] ?? 'pending';
    final int? isValidActivation = card['isValidActivation'];
    final bool isSilver = _isSilverLevel(level);
    final Color textColor = isSilver ? const Color(0xFF3F3F3F) : Colors.white;
    final Color statusTextColor =
        _getStatusTextColor(status, isValidActivation);
    final Color statusBgColor =
        _getStatusBgColor(context, status, isValidActivation);

    // Use Transform.scale for unselected cards to mimic Swiper effect
    return AnimatedBuilder(
      animation: _pageController,
      builder: (context, child) {
        double value = 1.0;
        if (_pageController.position.haveDimensions) {
          value = _pageController.page! - index;
          value = (1 - (value.abs() * 0.1)).clamp(0.0, 1.0);
        } else {
          // initial state
          value = _currentIndex == index ? 1.0 : 0.9;
        }
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(_getCardImage(level)),
                fit: BoxFit.fill,
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(
                  left: 24.0, right: 24.0, top: 20.0, bottom: 44.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const SizedBox(width: 64),
                          // 卡片顶部激活状态标签：2px 圆角、左右 8px 内边距，根据已激活/未激活切换对应配色
                          Container(
                            key: Key('xcard_status_badge_$index'),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: Text(
                              _getStatusText(
                                  context, status, isValidActivation),
                              style: TextStyle(
                                color: statusTextColor,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (status != 'pending' && status != 'processing')
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          color: context.cvColors().bgFirst,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          offset: const Offset(0, 32),
                          onSelected: (value) {
                            if (value == 'details') {
                              context.push(
                                MSXRouterManifest.xcardTransactionDetailsPath,
                                extra: {
                                  'card_no': card['card_no'],
                                  'cardNumber': card['cardNumber'],
                                },
                              );
                            } else if (value == 'recharge') {
                              showXCardRechargeDialog(
                                context,
                                (card['card_no'] ?? card['cardNo'])
                                        ?.toString() ??
                                    '',
                                initialCardNumber:
                                    card['cardNumber']?.toString(),
                                onSuccess: () {
                                  widget.controller
                                      .fetchCardList(showLoading: false);
                                },
                              );
                            } else if (value == 'freeze') {
                              // 唤起冻卡确认与谷歌 2FA 验证流程，冻结成功后刷新当前卡列表状态
                              showXCardFreezeDialog(
                                context,
                                (card['card_no'] ?? card['cardNo'])
                                        ?.toString() ??
                                    '',
                                cardStatus: status,
                                repository: widget.controller.repository,
                                refreshGlobalCardList: false,
                                onSuccess: () {
                                  widget.controller
                                      .fetchCardList(showLoading: false);
                                },
                              );
                            } else if (value == 'pay_setting') {
                              context.push(
                                MSXRouterManifest.xcardPaySettingPath,
                                extra: {
                                  'card_no': (card['card_no'] ?? card['cardNo'])
                                          ?.toString() ??
                                      '',
                                },
                              );
                            }
                          },
                          itemBuilder: (BuildContext context) => [
                            if (status == 'normal')
                              PopupMenuItem<String>(
                                value: 'recharge',
                                height: 48,
                                child: Text('余额充值',
                                    style: TextStyle(
                                        color: context.cvColors().textFirst,
                                        fontSize: 14)),
                              ),
                            if (status == 'normal')
                              PopupMenuItem<String>(
                                value: 'freeze',
                                height: 48,
                                child: Text('冻结',
                                    style: TextStyle(
                                        color: context.cvColors().textFirst,
                                        fontSize: 14)),
                              ),
                            PopupMenuItem<String>(
                              value: 'details',
                              height: 48,
                              child: Text('交易详情',
                                  style: TextStyle(
                                      color: context.cvColors().textFirst,
                                      fontSize: 14)),
                            ),
                            if (status == 'normal')
                              PopupMenuItem<String>(
                                value: 'pay_setting',
                                height: 48,
                                child: Text(
                                    MSXGlobalTransferStrings.tr(
                                        context, 'stonks_payment_settings'),
                                    style: TextStyle(
                                        color: context.cvColors().textFirst,
                                        fontSize: 14)),
                              ),
                          ],
                          child: SvgPicture.asset(
                            MsximageAsset.assetSvgMsxWeb3IcWeb3More,
                            width: 18,
                            height: 18,
                            colorFilter: ColorFilter.mode(
                              textColor,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    '\$${card['amount'] ?? '0.00'}',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 32,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(() {
                    final privacyInfo =
                        widget.controller.activeCardIndex.value == index
                            ? widget.controller.cardPrivacyInfo.value
                            : null;
                    final isVisible = privacyInfo != null;
                    final cvv =
                        isVisible ? (privacyInfo['cvv'] ?? '***') : '***';
                    final exp = isVisible
                        ? (privacyInfo['expireDate'] ?? '**/**')
                        : '**/**';

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // 卡片底部 CVV 与 EXP 信息区域：标签与数值统一使用卡片默认黑白色文字
                        Row(
                          children: [
                            Text('CVV ',
                                style:
                                    TextStyle(color: textColor, fontSize: 12)),
                            Text(cvv,
                                style:
                                    TextStyle(color: textColor, fontSize: 12)),
                            const SizedBox(width: 16),
                            Text('EXP ',
                                style:
                                    TextStyle(color: textColor, fontSize: 12)),
                            Text(exp,
                                style:
                                    TextStyle(color: textColor, fontSize: 12)),
                          ],
                        ),
                        GestureDetector(
                          onTap: () {
                            if (isVisible) {
                              widget.controller.togglePrivacyInfo();
                            } else {
                              final dialogKey =
                                  GlobalKey<MSXXCardVerifyDialogState>();
                              showXCardVerifyDialog(
                                context,
                                dialogKey: dialogKey,
                                title: "查看敏感信息",
                                subtitle: "请输入谷歌验证码以查看卡号和CVV。",
                                onConfirm: (code) async {
                                  final errorMsg =
                                      await widget.controller.verifyCardPrivacy(
                                    cardNo: card['card_no'] ?? '',
                                    cardNumber: card['cardNumber'],
                                    twoFACode: code,
                                  );
                                  if (errorMsg == null) {
                                    dialogKey.currentState?.closeDialog();
                                  } else {
                                    dialogKey.currentState
                                        ?.showErrorMsg(errorMsg);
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
                            colorFilter:
                                ColorFilter.mode(textColor, BlendMode.srcIn),
                          ),
                        ),
                      ],
                    );
                  }),
                  const SizedBox(height: 12),
                  Text(
                    _formatCardNumber(card['cardNumber'] ?? card['card_no']),
                    style: TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination(BuildContext context, int count) {
    if (count <= 1) return const SizedBox();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          children: [
            Container(
              height: 4,
              width: count * 12.0,
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              left: _currentIndex * 12.0,
              child: Container(
                height: 4,
                width: 12.0,
                decoration: BoxDecoration(
                  color: context.cvColors().textFirst,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
