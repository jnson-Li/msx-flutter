import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_recharge_dialog.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class MSXXCardActionButtonsWidget extends StatelessWidget {
  const MSXXCardActionButtonsWidget({Key? key}) : super(key: key);

  static const Key bindCardActionKey = Key('xcard_action_bind_card');
  static const Key rechargeCardActionKey = Key('xcard_action_recharge_card');
  static const Key globalTransferActionKey =
      Key('xcard_action_global_transfer');

  /// 解析当前上下文对应的双主题色板（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
  MSXColors _resolveThemeColors(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    final themeBrightness = Theme.of(context).brightness;
    if (inherited != null) {
      return inherited.theme.colors;
    }
    final isDark = themeBrightness == Brightness.dark ||
        MSXAppInfoManager().isDark() ||
        Get.isDarkMode;
    return isDark ? MSXColors.dark() : MSXColors.light();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXXcardController>();
    final colors = _resolveThemeColors(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.bgFirst, // Primary background
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildActionButton(
            buttonKey: bindCardActionKey,
            context: context,
            colors: colors,
            title: context.l10n().xcard_bind_card,
            iconAsset: ImagesIconAsset.assetSvgPaymentCard,
            onTap: () {
              context.push('/xcard/bind-card');
            },
          ),
          _buildActionButton(
            buttonKey: rechargeCardActionKey,
            context: context,
            colors: colors,
            title: context.l10n().xcard_recharge_card,
            iconAsset: MsximageAsset.assetSvgMsxCardJcRecharge,
            onTap: () {
              if (controller.cardList.isEmpty) return;
              final activeCard =
                  controller.cardList[controller.activeCardIndex.value];
              final status = activeCard['status'];
              if (status != 'normal') {
                XCMToast.message(context.l10n().stonks_unable_to_recharge_card);
                return;
              }
              // 兼容后端卡列表返回的 card_no 与 cardNo 字段，避免点击充卡金刚位无响应
              final cardNo = (activeCard['card_no'] ?? activeCard['cardNo'])
                  ?.toString()
                  .trim();
              if (cardNo != null && cardNo.isNotEmpty) {
                showXCardRechargeDialog(
                  context,
                  cardNo,
                  initialCardNumber: activeCard['cardNumber']?.toString(),
                  repository: controller.repository,
                  onSuccess: () {
                    controller.fetchCardList(showLoading: false);
                  },
                );
              }
            },
          ),
          _buildActionButton(
            buttonKey: globalTransferActionKey,
            context: context,
            colors: colors,
            title: context.l10n().xcard_transfer,
            iconAsset: MsximageAsset.assetSvgMsxPayTransfer,
            onTap: () {
              context.push('/global-transfer');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required Key buttonKey,
    required BuildContext context,
    required MSXColors colors,
    required String title,
    required String iconAsset,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: buttonKey,
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.container,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              iconAsset,
              width: 24,
              height: 24,
              colorFilter: ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: context.font12().copyWith(
                  color: colors.textFirst,
                ),
          ),
        ],
      ),
    );
  }
}
