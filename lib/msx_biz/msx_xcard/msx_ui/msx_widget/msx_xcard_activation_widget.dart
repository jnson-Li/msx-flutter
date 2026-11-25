import 'package:msx/msx_common/msx_common_export.dart';
// import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_activation_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_recharge_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
// import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_introduction.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';

class MSXXCardActivationWidget extends StatefulWidget {
  const MSXXCardActivationWidget({
    Key? key,
    this.controller,
    this.onTapVerify,
    this.onTapBind,
  }) : super(key: key);

  final MSXXCardActivationController? controller;
  final VoidCallback? onTapVerify;
  final VoidCallback? onTapBind;

  /// 使用纯 Decimal 格式化卡片充值费率展示文案（禁止使用 double 乘 100 导致 0.58 * 100 或 0.29 * 100 浮点误差）
  static String formatRechargeFeeText(Map<String, dynamic>? ext) {
    if (ext == null) return '--';
    final rateRaw = ext['recharge_card_rate']?.toString().trim();
    if (rateRaw == null || rateRaw.isEmpty) return '--';
    final rate = Decimal.tryParse(rateRaw);
    if (rate == null || rate < Decimal.zero) return '--';

    final fixRateRaw = ext['recharge_card_fix_rate']?.toString().trim() ?? '';
    final fixRate = Decimal.tryParse(fixRateRaw) ?? Decimal.zero;
    final pct = MSXXCardRechargeController.floorTo2Decimals(
      rate * Decimal.fromInt(100),
    );
    final pctText = '${pct.toStringAsFixed(2)}%';
    if (fixRate > Decimal.zero) {
      final fixText = MSXXCardRechargeController.formatCleanDecimal(fixRate);
      return '$fixText + $pctText';
    }
    return pctText;
  }

  @override
  State<MSXXCardActivationWidget> createState() =>
      _MSXXCardActivationWidgetState();
}

class _MSXXCardActivationWidgetState extends State<MSXXCardActivationWidget> {
  late PageController _pageController;
  final _activationContentKey = GlobalKey();
  int _currentIndex = 0;

  late final MSXXCardActivationController _controller;
  bool _ownsController = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);
    // 初始化或复用激活页控制器，并在复用已有控制器时刷新一次最新的身份认证状态
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else if (Get.isRegistered<MSXXCardActivationController>()) {
      _controller = Get.find<MSXXCardActivationController>();
      _controller.fetchIdentityAuthStatus();
    } else {
      _controller = Get.put(MSXXCardActivationController());
      _ownsController = true;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    if (_ownsController && Get.isRegistered<MSXXCardActivationController>()) {
      Get.delete<MSXXCardActivationController>();
    }
    super.dispose();
  }

  String _getCardAsset(String? level) {
    switch (level) {
      case 'level_gold':
        return ImagesXcardAsset.assetPngCardGrade3;
      case 'level_silver':
      case 'level_silver2':
        return ImagesXcardAsset.assetPngCardGrade2;
      case 'level_supreme':
        return ImagesXcardAsset.assetPngCardGrade4;
      default:
        return ImagesXcardAsset.assetPngCardGrade1;
    }
  }

  // 对齐 Web 端 CardActivation.jsx（第 179-204 行）：顶部 KYC 身份认证提示横幅暂时注释隐藏，前端不拦截任何绑卡操作
  // /// 跳转到用户中心的身份认证页面，并在返回后刷新当前身份认证状态
  // void _handleGoVerify(BuildContext context) {
  //   if (widget.onTapVerify != null) {
  //     widget.onTapVerify!();
  //     return;
  //   }
  //   pushToVerification(context);
  // }
  //
  // /// 顶部 KYC 身份认证状态横幅区域：根据用户中心身份认证状态展示拒绝/未认证/审核中提示及跳转入口
  // Widget _buildKycBanner(BuildContext context) {
  //   final status = _controller.identityAuthStatus.value;
  //   if (status == null || status == MSXUserAuthStatus.approved) {
  //     return const SizedBox.shrink();
  //   }
  //
  //   final colors = context.cvColors();
  //   late final Color bgColor;
  //   late final Color contentColor;
  //   late final String messageText;
  //   String? actionText;
  //
  //   switch (status) {
  //     case MSXUserAuthStatus.unapprovedAndRetry:
  //     case MSXUserAuthStatus.unapprovedAndEnd:
  //       bgColor = colors.bgRed;
  //       contentColor = colors.textError;
  //       messageText = context.l10n().xcard_kyc_rejected;
  //       actionText = context.l10n().xcard_reupload;
  //       break;
  //     case MSXUserAuthStatus.notSubmit:
  //       bgColor = colors.bgOrange;
  //       contentColor = colors.textWarning;
  //       messageText = context.l10n().xcard_kyc_required;
  //       actionText = context.l10n().xcard_go_verify;
  //       break;
  //     case MSXUserAuthStatus.inReview:
  //       bgColor = colors.bgGreen;
  //       contentColor = colors.textSuccess;
  //       messageText = context.l10n().xcard_kyc_reviewing;
  //       actionText = null;
  //       break;
  //     case MSXUserAuthStatus.approved:
  //       return const SizedBox.shrink();
  //   }
  //
  //   return Container(
  //     key: const Key('xcard_kyc_banner'),
  //     width: double.infinity,
  //     color: bgColor,
  //     padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
  //     child: Row(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         Padding(
  //           padding: const EdgeInsets.only(top: 2.0),
  //           child: SvgPicture.asset(
  //             ImagesIconAsset.assetSvgCircleFilledInfo,
  //             width: 16,
  //             height: 16,
  //             colorFilter: ColorFilter.mode(contentColor, BlendMode.srcIn),
  //           ),
  //         ),
  //         const SizedBox(width: 8),
  //         Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             mainAxisSize: MainAxisSize.min,
  //             children: [
  //               Text(
  //                 messageText,
  //                 style: context.font14().copyWith(
  //                       color: contentColor,
  //                       height: 1.4,
  //                     ),
  //               ),
  //               if (actionText != null) ...[
  //                 const SizedBox(height: 8),
  //                 GestureDetector(
  //                   key: const Key('xcard_kyc_action_btn'),
  //                   behavior: HitTestBehavior.opaque,
  //                   onTap: () => _handleGoVerify(context),
  //                   child: Row(
  //                     mainAxisSize: MainAxisSize.min,
  //                     children: [
  //                       Text(
  //                         actionText,
  //                         style: context.font14().copyWith(
  //                               color: colors.textFirst,
  //                               fontWeight: FontWeight.w500,
  //                             ),
  //                       ),
  //                       const SizedBox(width: 2),
  //                       Icon(
  //                         Icons.chevron_right,
  //                         size: 16,
  //                         color: colors.textFirst,
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //               ],
  //             ],
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  /// 解析当前上下文是否为深色模式（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
  bool _isDarkTheme(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    final themeBrightness = Theme.of(context).brightness;
    if (inherited != null) {
      return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
    }
    return themeBrightness == Brightness.dark ||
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
    final isDark = _isDarkTheme(context);
    final colors = _resolveThemeColors(context, isDark: isDark);

    return Obx(() {
      // 仅由外层 MSXXcardMainPage 骨架屏承接首屏加载，不再在骨架屏结束后二次显示 MSXLogoLoadingIndicator
      _controller.isLoading.value;

      // 对齐 Web 端 CardActivation.jsx 与 SwitchCards.jsx：
      // 即使 /api/v1/xcard/card/type 返回的 card_ext_info 或 card_base_info 为空，
      // 依然渲染默认 4 张实体卡轮播、卡片类型与卡组织图标、参数占位符（--）以及底部绑定按钮，不阻断页面展示。
      const displayCards = MSXXCardActivationController.defaultCards;
      final selectedCard =
          displayCards[_currentIndex.clamp(0, displayCards.length - 1)];
      final selectedBin = _controller.getCurrentBinInfo();
      final currentExt = _controller.getCurrentCardExtInfo();
      final cardType =
          (selectedBin?['type'] ?? selectedCard['type'])?.toString() ??
              'Physical';
      final cardOrganization =
          (selectedBin?['organization'] ?? selectedCard['organization'])
                  ?.toString() ??
              'Visa';

      // 宽窄屏共用整套绑卡内容，切换时保留轮播位置和滚动状态。
      Widget buildActivation(bool wide) => KeyedSubtree(
        key: _activationContentKey,
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
              primary: false,
              child: Column(children: [
                SizedBox(height: wide ? 0 : 16),
                _buildCardCarousel(context, displayCards, colors, wide: wide),
                _buildCardDetails(context, cardType, cardOrganization,
                    selectedBin, currentExt, colors, isDark: isDark, wide: wide),
                const SizedBox(height: 24),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            child: _buildActionButtons(context, selectedBin, colors),
          ),
        ]),
      );
      return SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, constraints) {
          final scale =
              MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
          // 在安全区内选择宽屏间距，保留紧凑卡图和首屏参数展示。
          final wide = constraints.maxWidth >=
                  MSXDuoLayout.expandedWidth * scale &&
              constraints.maxHeight + MediaQuery.viewInsetsOf(context).bottom >=
                  360;
          final activation = buildActivation(wide);
          // 暂停未绑卡双列。恢复时启用上方的产品介绍导入与此分支。
          /*
          if (wide) {
            final activationWidth =
                (constraints.maxWidth * .46).clamp(300.0, 420.0);
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: activationWidth, child: activation),
                  const SizedBox(width: 24),
                  Expanded(child: MSXXCardIntroduction(isDark: isDark)),
                ],
              ),
            );
          }
          */
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 400 : 420),
              child: Padding(
                padding: EdgeInsets.only(top: wide ? 16 : 0),
                child: activation,
              ),
            ),
          );
        }),
      );
    });
  }

  // 轮播限宽后完整显示卡图，使用 contain 保留图片比例，指示器继续跟随已选卡种。
  Widget _buildCardCarousel(
    BuildContext context,
    List<Map<String, dynamic>> displayCards,
    MSXColors colors, {
    required bool wide,
  }) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      // SwitchCards：对齐 Web 端 SwitchCards.jsx 的 4 张固定卡片顺序
      AspectRatio(
        // 宽屏将卡面高度缩小约 15%，图片等比缩放，轮播仍占满左栏。
        aspectRatio: (343 / 216) / (wide ? .85 : 1),
        child: PageView.builder(
          controller: _pageController,
          itemCount: displayCards.length,
          onPageChanged: (index) {
            setState(() {
              _currentIndex = index;
              _controller.selectedCardLevel.value =
                  displayCards[index]['card_level'] as String;
            });
          },
          itemBuilder: (context, index) {
            final card = displayCards[index];
            final asset = _getCardAsset(card['card_level'] as String?);

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage(asset),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            );
          },
        ),
      ),
      SizedBox(height: wide ? 8 : 12),
      _buildPagination(context, displayCards.length, colors),
    ]);
  }

  // 同一组实体卡属性在两种布局中复用；原始数值和格式化规则不随布局改变。
  Widget _buildCardDetails(
    BuildContext context,
    String cardType,
    String cardOrganization,
    Map<String, dynamic>? selectedBin,
    Map<String, dynamic>? currentExt,
    MSXColors colors, {
    required bool isDark,
    required bool wide,
  }) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      // 卡片类型标签和组织Logo：对齐 Web 端 CardActivation.jsx，优先结合当前选中卡片默认属性展示实体卡与 Visa/MasterCard 标识
      Padding(
        padding: EdgeInsets.fromLTRB(16, wide ? 8 : 16, 16, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  cardType == 'Physical'
                      ? context.l10n().jccard_entity_card
                      : MSXGlobalTransferStrings.tr(
                          context,
                          cardType == 'Subscribe'
                              ? 'xcard_subscribe_card'
                              : 'xcard_virtual_card',
                        ),
                  style: context.font16().copyWith(
                        fontWeight: FontWeight.w500,
                        color: colors.textFirst,
                      ),
                ),
              ],
            ),
            Row(
              children: [
                if (cardOrganization.contains('Visa'))
                  Image.asset(
                    isDark
                        ? ImagesXcardAsset.assetPngVisaDark
                        : ImagesXcardAsset.assetPngVisa,
                    height: 40,
                  ),
                if (cardOrganization.contains('Visa') &&
                    cardOrganization.contains('MasterCard'))
                  const SizedBox(width: 8),
                if (cardOrganization.contains('MasterCard'))
                  Image.asset(
                    isDark
                        ? ImagesXcardAsset.assetPngMastercardDark
                        : ImagesXcardAsset.assetPngMastercard,
                    height: 40,
                  ),
              ],
            ),
          ],
        ),
      ),

      // 宽屏收紧卡片类型和参数之间的留白，为固定按钮上方的手续费留出空间。
      SizedBox(height: wide ? 16 : 24),

      // Info Section
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          children: [
            _buildInfoRow(context, context.l10n().xcard_country_currency,
                '${selectedBin?['country'] ?? '--'}/${selectedBin?['cardPriceCurrency'] ?? '--'}',
                colors),
            const SizedBox(height: 16),
            _buildInfoRow(context, context.l10n().xcard_recharge_range,
                _buildRechargeRangeStr(currentExt, selectedBin), colors),
            const SizedBox(height: 16),
            _buildInfoRow(context, context.l10n().xcard_recharge_fee,
                _buildRechargeFeeStr(currentExt), colors),
          ],
        ),
      ),
    ]);
  }

  String _buildRechargeRangeStr(Map<String, dynamic>? ext, dynamic bin) {
    if (ext == null) return '--';
    final min = ext['min_recharge_card'];
    final max = ext['max_recharge_card'];
    final currency = bin?['cardPriceCurrency'] ?? '';
    if (min != null && max != null) {
      return '$min - $max$currency';
    } else if (min != null) {
      return '$min$currency';
    } else if (max != null) {
      return '$max$currency';
    }
    return '--';
  }

  String _buildRechargeFeeStr(Map<String, dynamic>? ext) {
    return MSXXCardActivationWidget.formatRechargeFeeText(ext);
  }

  // 参数文字允许按实际宽度换行，避免窄屏/大字号将费率或充值范围挤出屏幕。
  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    MSXColors colors,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
            child: Text(
          label,
          style: context.font14().copyWith(color: colors.textThird),
        )),
        const SizedBox(width: 12),
        Flexible(
            child: Text(
          value,
          textAlign: TextAlign.right,
          style: context.font14().copyWith(color: colors.textFirst),
        )),
      ],
    );
  }

  Widget _buildPagination(BuildContext context, int count, MSXColors colors) {
    if (count <= 1) return const SizedBox();
    return Container(
      width: count * 12.0,
      height: 4.0,
      decoration: BoxDecoration(
        color: colors.borderSubtle,
        borderRadius: BorderRadius.circular(1.0),
      ),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            left: _currentIndex * 12.0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 12.0,
              decoration: BoxDecoration(
                color: colors.textFirst,
                borderRadius: BorderRadius.circular(1.0),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    dynamic selectedBin,
    MSXColors colors,
  ) {
    return SizedBox(
      key: const Key('xcard_bind_bottom_btn'),
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.bgInversePrimary,
          foregroundColor: colors.textInverseMain,
          elevation: 0,
          padding: EdgeInsets.zero,
          shape: const StadiumBorder(),
        ),
        onPressed: () {
          if (widget.onTapBind != null) {
            widget.onTapBind!();
            return;
          }
          context.push('/xcard/simple-bind');
        },
        child: Text(
          context.l10n().xcard_bind,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: colors.textInverseMain,
          ),
        ),
      ),
    );
  }
}
