import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_recharge_dialog.dart';

class MSXXCardActionButtonsWidget extends StatelessWidget {
  const MSXXCardActionButtonsWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXXcardController>();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst, // Primary background
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildActionButton(
            context: context,
            title: context.l10n().xcard_bind_card,
            iconAsset: ImagesIconAsset.assetSvgPaymentCard,
            onTap: () {
              context.push('/xcard/bind-card');
            },
          ),
          _buildActionButton(
            context: context,
            title: context.l10n().xcard_recharge_card,
            iconAsset: MsximageAsset.assetSvgMsxJucardJcRecharge,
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
                  initialCardNumber:
                      activeCard['cardNumber']?.toString(),
                  repository: controller.repository,
                  onSuccess: () {
                    controller.fetchCardList(showLoading: false);
                  },
                );
              }
            },
          ),
          _buildActionButton(
            context: context,
            title: context.l10n().xcard_transfer,
            iconAsset: MsximageAsset.assetSvgMsxJupayTransfer,
            onTap: () {
              context.push('/global-transfer');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required String title,
    required String iconAsset,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Get.isDarkMode
                  ? const Color(0xFF2B2E33)
                  : const Color(0xFFF2F4F6),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              iconAsset,
              width: 24,
              height: 24,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: context.font12().copyWith(
                  color: context.cvColors().textFirst,
                ),
          ),
        ],
      ),
    );
  }
}
