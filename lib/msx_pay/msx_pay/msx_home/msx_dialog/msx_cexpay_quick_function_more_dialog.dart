import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_feature_item.dart';

void showQuickFunctionMoreDialog(BuildContext context,
    {required void Function(MSXPayFeatureId id) onFeatureTap}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    useSafeArea: false,
    builder: (context) => MSXPayDepositWithdrawBottomSheet(onFeatureTap: onFeatureTap),
  );
}

class MSXPayDepositWithdrawBottomSheet extends StatelessWidget {
  final void Function(MSXPayFeatureId id) onFeatureTap;

  const MSXPayDepositWithdrawBottomSheet({
    super.key,
    required this.onFeatureTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        bottom: Platform.isAndroid,
        child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min, //
                children: [
                  const SizedBox(
                    height: 6.0,
                  ),
                  SizedBox(
                    height: 3.0,
                    width: 31,
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                    ),
                  ),
                  const SizedBox(
                    height: 3.0,
                  ),
                  const SizedBox(
                    height: 14,
                  ),
                  Align(
                      child: Text(context.l10n().msx_pay_order_buy_sell,
                          style: context.cvColors().textFirst.s18W600),
                      alignment: AlignmentDirectional.centerStart),
                  const SizedBox(
                    height: 12,
                  ),
                  // 第一行
                  Row(
                    children: [
                      Expanded(
                        child: _buildMenuItem(
                          context: context,
                          iconPath: MsximageAsset.assetSvgMsxJupayRecevie,
                          label: context.l10n().msx_pay_receipt,
                          onTap: () {
                            Navigator.pop(context);
                            onFeatureTap.call(MSXPayFeatureId.receive);
                          },
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _buildMenuItem(
                          context: context,
                          iconPath: MsximageAsset.assetSvgMsxJupayGlobalRedemption,
                          label: context.l10n().msx_pay_remiitance,
                          onTap: () {
                            Navigator.pop(context);
                            onFeatureTap.call(MSXPayFeatureId.remittance);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),

                  // 第二行
                  Row(
                    children: [
                      Expanded(
                        child: _buildMenuItem(
                          context: context,
                          iconPath: MsximageAsset.assetSvgMsxJupayC2c,
                          label: context.l10n().c2c,
                          onTap: () {
                            Navigator.pop(context);
                            onFeatureTap.call(MSXPayFeatureId.c2c);
                          },
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _buildMenuItem(
                          context: context,
                          iconPath: MsximageAsset.assetSvgMsxJupayQuickBuy,
                          label: context.l10n().quick_buy_coin,
                          onTap: () {
                            Navigator.pop(context);
                            onFeatureTap.call(MSXPayFeatureId.quickBuyCoin);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // 其他标题
                  Align(
                      child: Text(context.l10n().jc_other,
                          style: context.cvColors().textFirst.s18W600),
                      alignment: AlignmentDirectional.centerStart),
                  const SizedBox(
                    height: 16,
                  ),
                  // 第三行
                  Row(
                    children: [
                      Expanded(
                        child: _buildMenuItem(
                          context: context,
                          iconPath: MsximageAsset.assetSvgMsxJupayRedPacket,
                          label: context.l10n().msx_pay_red_packet,
                          badge: context.l10n().msx_card_coming_soon_message,
                          onTap: () {
                            Navigator.pop(context);
                            onFeatureTap.call(MSXPayFeatureId.redPacket);
                          },
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _buildMenuItem(
                          context: context,
                          iconPath: MsximageAsset.assetSvgMsxJupayFinancial,
                          label: context.l10n().msx_pay_usercenter_earn,
                          onTap: () {
                            Navigator.pop(context);
                            onFeatureTap.call(MSXPayFeatureId.financial);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Platform.isIOS ? const SizedBox(height: 22) : const SizedBox(height: 0),
                ],
              ),
            )));
  }

  Widget _buildMenuItem({
    required BuildContext context,
    required String iconPath,
    required String label,
    String? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
          height: 96,
          decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: SvgPicture.asset(context.asset(iconPath)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AutoSizeText(
                      label,
                      style: context.cvColors().textFirst.s14W500,
                      maxLines: 1,
                      minFontSize: 10,
                      // 最小缩到多小
                      stepGranularity: 0.5,
                      // 缩小步长，越小越平滑
                      overflow: TextOverflow.ellipsis,
                    )
                  ],
                ),
              ),
              if (badge != null)
                Positioned(
                    right: 8,
                    top: 8,
                    child: SizedBox(
                      width: MediaQuery.of(context).size.width * 0.5 - 64,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFBCFF2F),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            badge,
                            maxLines: 1,
                            style: context.cvColors().black.s10W500,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    )),
            ],
          )),
    );
  }
}
