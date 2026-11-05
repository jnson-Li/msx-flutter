import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';

Future showJuBitPurchaseDialog(BuildContext context,
    {bool enableThirdParty = true}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXPurchaseDialog(enableThirdParty: enableThirdParty);
      });
}

class MSXPurchaseDialog extends StatelessWidget {
  const MSXPurchaseDialog({super.key, this.enableThirdParty = true});

  final bool enableThirdParty;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  MSXUIConstants.commonPageMargin,
                  0,
                  MSXUIConstants.commonPageMargin,
                  kJCScreenUtil.sheetBottomPadding),
              child: Column(
                children: [
                  MSXCommonDialogHeaderWidget(
                      title: context.l10n().increase_available_balance,
                      titleOnLeft: true),
                  const SizedBox(height: 20),
                  _getItem(
                    context,
                    img: MsximageAsset.assetSvgMsxWalletsRechargeThirdParty,
                    title: context.l10n().flutter_outer_trade,
                    details: context.l10n().flutter_home_popup_otc,
                    clickBack: () {
                      pushP2pTrading(context);
                      Navigator.of(context).pop();
                    },
                  ),
                  // Offstage(
                  //     offstage: !enableThirdParty,
                  //     child: const SizedBox(height: 20)),
                  // Offstage(
                  //   offstage: !enableThirdParty,
                  //   child: _getItem(
                  //     context,
                  //     img: MsximageAsset.assetSvgMsxHomeThirdParty,
                  //     title: context.l10n().flutter_credit_card,
                  //     details: context.l10n().flutter_home_popup_three,
                  //     clickBack: () {
                  //       pushThirdParty(context);
                  //       Navigator.of(context).pop();
                  //     },
                  //   ),
                  // ),
                  const SizedBox(height: 20),
                  _getItem(
                    context,
                    img: MsximageAsset.assetSvgMsxWalletsRechargeThirdOrder,
                    title: context.l10n().flutter_home_popup_order_title,
                    details: context.l10n().flutter_home_popup_order,
                    clickBack: () {
                      Navigator.of(context).pop();
                      MSXP2pRouters.goP2pOrderList(context);
                    },
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _getItem(BuildContext context,
      {required String img,
      required String title,
      required String details,
      required VoidCallback clickBack}) {
    return InkWell(
      onTap: () {
        clickBack();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(MSXUIConstants.px_10, MSXUIConstants.px_12,
            MSXUIConstants.px_16, MSXUIConstants.px_12),
        decoration: BoxDecoration(
            border: Border.all(color: context.cvColors().borderSubtle),
            borderRadius: BorderRadius.circular(8)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(img, noDark: true),
              width: 22,
              height: 22,
              colorFilter: ColorFilter.mode(
                  context.cvColors().iconFillColor, BlendMode.srcIn),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: context.cvColors().textFirst.s16W500,
            ),
            const Spacer(),
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowNextRight,
                  noDark: true),
              width: 22,
              height: 22,
              colorFilter: ColorFilter.mode(
                  context.cvColors().iconFillColor, BlendMode.srcIn),
            ),
          ],
        ),
      ),
    );
  }
}
