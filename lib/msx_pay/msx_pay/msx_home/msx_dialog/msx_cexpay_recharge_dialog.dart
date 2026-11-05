import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';

import 'package:msx/msx_common/msx_common_export.dart';

Future showTransferConfirmationDialog(
    BuildContext context, ValueChanged<bool>? callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXTransferConfirmation(
            title: context.l10n().msx_pay_recharge_digital_assets,
            callBack: callBack);
      });
}

class MSXTransferConfirmation extends StatefulWidget {
  ValueChanged<bool>? callBack;
  String title;

  MSXTransferConfirmation(
      {super.key, required this.title, required this.callBack});

  @override
  State<MSXTransferConfirmation> createState() => MSX_TransferConfirmationState();
}

class MSX_TransferConfirmationState extends State<MSXTransferConfirmation> {
  dynamic selectModel;

  List<dynamic>? searchFiats;

  bool iAgree = false;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: (16 + 48 + 208 + 48 + 20+20 + kJCScreenUtil.sheetBottomPadding),
        child: Padding(
          padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16),
          child: Column(
            children: [
              SizedBox(
                height: 16.0,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
              Container(
                height: 48,
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.title,
                  style: context.cvColors().textFirst.s18W600,
                ),
              ),
              getFounds(context),
            ],
          ),
        ),
      ),
    );
  }

//资产内容
  Widget getFounds(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 8,
        ),
        Row(
          children: [
            Expanded(
              child: InkWell(
                  onTap: () {
                    String path = MSXRouterManifest.transferMain(
                        MSXTransferAccountTag.Spot.value,
                        MSXTransferAccountTag.JuPay.value,
                        "usdt",
                        "");
                   context.push(path);
                  },
                  child: getTradeWidget(
                      context,
                      context.l10n().wallet_recharge_f,
                      context.l10n().msx_pay_trade_and_future,
                      MsximageAsset.assetSvgMsxWalletsWalletWithdraw)),
            ),
            const SizedBox(
              height: MSXUIConstants.px_16,
            ),
            Expanded(child: Container()),
          ],
        ),
        const SizedBox(
          height: MSXUIConstants.px_24,
        ),
        Text(
          context.l10n().future_digital_assets,
          style: context.cvColors().textFirst.s18W600,
        ),
        const SizedBox(
          height: MSXUIConstants.px_16,
        ),
        Row(
          children: [
            Expanded(
              child: InkWell(
                  onTap: ()  {
                    pushP2pTrading(context);
                  },
                  child: getTradeWidget(context, 'C2C', context.l10n().msx_pay_flexible_options_no_fees,
                      MsximageAsset.assetSvgMsxJupayC2c)),
            ),
            const SizedBox(
              width: MSXUIConstants.commonPageMarginPro,
            ),
            Expanded(
                child: InkWell(
                    onTap: ()  {
                       context.push(MSXPayRouterManifest.MSXPaySavoBuy);
                    },
                    child: getTradeWidget(
                        context,
                        context.l10n().msx_pay_savo_flat_deposit,
                        context.l10n().msx_pay_pay_fast_revice_more,
                        MsximageAsset.assetSvgMsxWalletsWalletBuy))),
          ],
        ),
      ],
    );
  }

//资产操作列表项
  Widget getTradeWidget(
      BuildContext context, String title, String content, String icon) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.0),
        color: context.cvColors().bgSecond,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: MSXUIConstants.commonPageMarginPro,
            vertical: MSXUIConstants.px_12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: MSXUIConstants.px_32,
                height: MSXUIConstants.px_32,
                child: SvgPicture.asset(context.asset(icon))),

            Padding(
              padding: const EdgeInsets.only(top: MSXUIConstants.px_12),
              child: AutoSizeText(
                  maxLines: 1,
                  minFontSize: 8,
                  title, style: context.cvColors().textFirst.s14W500),
            ),
            const SizedBox(
              width: MSXUIConstants.px_4,
            ),
            Padding(
              padding: const EdgeInsets.only(top: MSXUIConstants.px_4),
              child: AutoSizeText(
                  maxLines: 1,
                  minFontSize: 8,
                  content, style: context.cvColors().textSecond.s12W400),
            ),
          ],
        ),
      ),
    );
  }
}
