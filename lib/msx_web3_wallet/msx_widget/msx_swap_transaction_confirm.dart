import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_home_controller.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_one_button_widget.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXSwapTransactionConfirm extends StatefulWidget {
  final VoidCallback onTap;
  const MSXSwapTransactionConfirm({super.key, required this.onTap});

  @override
  State<MSXSwapTransactionConfirm> createState() => MSX_SwapTransactionConfirmState();
}

class MSX_SwapTransactionConfirmState extends State<MSXSwapTransactionConfirm> {
  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXWeb3SwapHomeController>();
    return Padding(
      padding: EdgeInsetsGeometry.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.paddingOf(context).bottom > 0
              ? MediaQuery.paddingOf(context).bottom
              : 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: SizedBox(
              height: 16.0,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          Text(
            context.l10n().swap_transaction_confirm,
            textAlign: TextAlign.center,
            style: context.font18().copyWith(
                  fontWeight: MSXFontWeightXT.medium,
                ),
          ),
          const SizedBox(
            height: 8,
          ),
          MSX_SwapTransactionConfirmItem(
            title: context.l10n().swap_price,
            info: controller.getExchangeRate(),
          ),
          MSX_SwapTransactionConfirmItem(
            title: context.l10n().swap_pay_amount,
            info: controller.getSellAmountAndPrice(),
          ),
          MSX_SwapTransactionConfirmItem(
            title: context.l10n().swap_esti_receive_amount,
            info: controller.getReceiveAmountAndPrice(),
          ),
          MSX_SwapTransactionConfirmItem(
            title: context.l10n().swap_min_obtain_quantity,
            info: controller.minObtainedAmount(controller.slip.value),
          ),
          MSX_SwapTransactionConfirmItem(
            title: context.l10n().swap_slippage,
            info: '${controller.slip.value}%',
          ),
          const SizedBox(
            height: 16,
          ),
          Obx(
            () => Stack(
              alignment: Alignment.center,
              children: [
                MSXOneButtonWidget(
                    btnEnable: !controller.isSwaping.value,
                    click: widget.onTap,
                    txt: controller.isSwaping.value
                        ? ''
                        : context.l10n().confirm),
                if (controller.isSwaping.value)
                  Center(
                      child: SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.0,
                      color: context.cvColors().main,
                    ),
                  ))
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MSX_SwapTransactionConfirmItem extends StatelessWidget {
  final String title;
  final String info;
  const MSX_SwapTransactionConfirmItem(
      {super.key, required this.title, required this.info});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: context.cvColors().textThird.s14W500,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              info,
              textAlign: TextAlign.right,
              style: context.cvColors().textFirst.s14W500,
            ),
          ),
        ],
      ),
    );
  }
}
