import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_recharge_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_freeze_dialog.dart';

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

  /// 解析顶部卡片徽章的多语言状态文案：全量对齐 Web 端 ShowCards.jsx 状态映射，
  /// pending / processing / wait_process 及未知兜底态统一使用「绑定中 / Binding」多语言词条。
  String _getStatusText(
      BuildContext context, String status, int? isValidActivation) {
    final t = context.l10n();

    if (status == 'normal' && isValidActivation == 1) {
      return t.xcard_valid_activation;
    }
    switch (status) {
      case 'pending':
      case 'processing':
      case 'wait_process':
        return t.xcard_bind_status_processing;
      case 'un_activated':
        return t.xcard_to_be_activated;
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
        return t.xcard_bind_status_processing;
    }
  }

  /// 获取卡片状态标签的文字颜色，四档分类严格对齐 Web 端 ShowCards.jsx getBgColor：
  /// - green（normal）：#22C55E
  /// - red（un_activated / freeze / blocked / fail）：#EF4444
  /// - grey（cancel）：#87909F
  /// - warning（pending / processing / freezing / unfreezing / canceling / activated_pending 及默认态）：#FDB022
  Color _getStatusTextColor(String status) {
    switch (status) {
      case 'normal':
        return const Color(0xFF22C55E);
      case 'un_activated':
      case 'freeze':
      case 'blocked':
      case 'fail':
        return const Color(0xFFEF4444);
      case 'cancel':
        return const Color(0xFF87909F);
      default:
        return const Color(0xFFFDB022);
    }
  }

  /// 获取卡片状态标签的背景颜色，四档分类对齐 Web 端并适配 App 浅色/深色主题：
  /// - green（normal）：light #F0FDF4 / dark #022B1B
  /// - red（un_activated / freeze / blocked / fail）：light #FEF2F2 / dark #381015
  /// - grey（cancel）：light #F2F4F6 / dark #33373D
  /// - warning（其余处理中及默认态）：light #FFFAEB / dark #361B06
  Color _getStatusBgColor(BuildContext context, String status) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    switch (status) {
      case 'normal':
        return isDark ? const Color(0xFF022B1B) : const Color(0xFFF0FDF4);
      case 'un_activated':
      case 'freeze':
      case 'blocked':
      case 'fail':
        return isDark ? const Color(0xFF381015) : const Color(0xFFFEF2F2);
      case 'cancel':
        return isDark ? const Color(0xFF33373D) : const Color(0xFFF2F4F6);
      default:
        return isDark ? const Color(0xFF361B06) : const Color(0xFFFFFAEB);
    }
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
    // 显式建立对 Localizations 的依赖，确保运行期切换系统或应用语言时 PageView 子项同步重建并刷新多语言状态文案
    context.l10n();
    return Obx(() {
      final cards = widget.controller.cardList;
      final activeIndex = widget.controller.activeCardIndex.value;
      if (cards.isEmpty) return const SizedBox();

      final targetIndex = activeIndex.clamp(0, cards.length - 1);
      if (_currentIndex != targetIndex) {
        _currentIndex = targetIndex;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pageController.hasClients) {
            _pageController.jumpToPage(targetIndex);
          }
        });
      }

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
    final Color statusTextColor = _getStatusTextColor(status);
    final Color statusBgColor = _getStatusBgColor(context, status);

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
                                  'card_no': card['card_no'] ?? card['cardNo'],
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
                          // 卡片右上角更多操作菜单：normal 态展示充值、冻结、交易详情与支付设置，其它非绑定中状态仅展示交易详情
                          itemBuilder: (BuildContext context) {
                            final l10n = context.l10n();
                            final itemTextStyle = TextStyle(
                              color: context.cvColors().textFirst,
                              fontSize: 14,
                            );
                            return [
                              if (status == 'normal')
                                PopupMenuItem<String>(
                                  value: 'recharge',
                                  height: 48,
                                  child: Text(
                                    l10n.xcard_balance_recharge,
                                    style: itemTextStyle,
                                  ),
                                ),
                              if (status == 'normal')
                                PopupMenuItem<String>(
                                  value: 'freeze',
                                  height: 48,
                                  child: Text(
                                    l10n.xcard_freeze,
                                    style: itemTextStyle,
                                  ),
                                ),
                              PopupMenuItem<String>(
                                value: 'details',
                                height: 48,
                                child: Text(
                                  l10n.xcard_transaction_details,
                                  style: itemTextStyle,
                                ),
                              ),
                              if (status == 'normal')
                                PopupMenuItem<String>(
                                  value: 'pay_setting',
                                  height: 48,
                                  child: Text(
                                    l10n.xcard_payment_settings,
                                    style: itemTextStyle,
                                  ),
                                ),
                            ];
                          },
                          child: SvgPicture.asset(
                            MsximageAsset.assetSvgMsxWeb3More,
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
                    final privacyCvv =
                        privacyInfo?['cvv']?.toString().trim() ?? '';
                    final cvv =
                        (isVisible && privacyCvv.isNotEmpty) ? privacyCvv : '***';
                    final privacyExp =
                        privacyInfo?['expireDate']?.toString().trim() ?? '';
                    final exp = (isVisible && privacyExp.isNotEmpty)
                        ? privacyExp
                        : '**/**';
                    final privacyCardNumber =
                        privacyInfo?['cardNumber']?.toString().trim() ?? '';
                    final displayCardNumber =
                        (isVisible && privacyCardNumber.isNotEmpty)
                            ? privacyCardNumber
                            : (card['cardNumber'] ?? card['card_no'])?.toString();

                    // 卡片底部隐私信息区域：将 CVV、EXP 与卡号置于同一 Obx 内响应 cardPrivacyInfo 更新，
                    // 确保谷歌 2FA 验证通过后三项信息同步切换为明文，点击眼睛关闭后同步恢复掩码。
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // 卡片底部 CVV 与 EXP 信息区域：标签与数值统一使用卡片默认黑白色文字
                            Row(
                              children: [
                                Text('CVV ',
                                    style: TextStyle(
                                        color: textColor, fontSize: 12)),
                                Text(cvv,
                                    style: TextStyle(
                                        color: textColor, fontSize: 12)),
                                const SizedBox(width: 16),
                                Text('EXP ',
                                    style: TextStyle(
                                        color: textColor, fontSize: 12)),
                                Text(exp,
                                    style: TextStyle(
                                        color: textColor, fontSize: 12)),
                              ],
                            ),
                            GestureDetector(
                              key: Key('xcard_show_card_eye_btn_$index'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (isVisible) {
                                  widget.controller.togglePrivacyInfo();
                                } else {
                                  final dialogKey =
                                      GlobalKey<MSXXCardVerifyDialogState>();
                                  showXCardVerifyDialog(
                                    context,
                                    dialogKey: dialogKey,
                                    title: context
                                        .l10n()
                                        .xcard_view_sensitive_info_title,
                                    subtitle: context
                                        .l10n()
                                        .xcard_view_sensitive_info_google_desc,
                                    repository: widget.controller.repository,
                                    onConfirm: (code) async {
                                      final errorMsg = await widget.controller
                                          .verifyCardPrivacy(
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
                                colorFilter: ColorFilter.mode(
                                    textColor, BlendMode.srcIn),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _formatCardNumber(displayCardNumber),
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    );
                  }),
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
