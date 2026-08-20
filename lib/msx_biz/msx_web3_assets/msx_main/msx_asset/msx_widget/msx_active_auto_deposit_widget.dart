import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_circle_indicator_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_common_animate_dialog_widget.dart';

///激活的dialog
class MSXActiveAutoDepositWidget extends StatelessWidget {
  const MSXActiveAutoDepositWidget({super.key, required this.confirmCallback});

  final Function() confirmCallback;

  @override
  Widget build(BuildContext context) {
    return MSXCommonAnimateDialogWidget(
      widgets: [
        // Center(
        //   child:
        //   // SvgPicture.asset(
        //   //   width: 80,
        //   //   height: 86,
        //   //   context.asset(MsximageAsset.assetSvgMsxSpotActiveAutoDepositDialogIcon,
        //   //       noDark: true),
        //   // ),
        //   //这里ui 要求换成png
        //   Image.asset(
        //     MsximageAsset.assetPngMsxSpotActiveAutoDepositDialogPngIcon,
        //     width: 80,
        //     height: 86,
        //   )
        // ),
        const SizedBox(
          height: 10,
        ),
        Center(
          child: Text(
            context.l10n().safety_wallet_turn_on_auto_title,
            style: context.font18().copyWith(fontWeight: MSXFontWeightXT.w600),
          ),
        ),
        const SizedBox(
          height: 20,
        ),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MSXCircleIndicatorWidget(
              text:
                  context.l10n().safety_wallet_turn_on_auto_content1,
            )),
        const SizedBox(
          height: 12,
        ),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MSXCircleIndicatorWidget(
              text:
                  context.l10n().safety_wallet_turn_on_auto_content2,
            )),
        const SizedBox(
          height: 12,
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: context.cvColors().bgOrange),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SvgPicture.asset(
                width: 16,
                height: 16,
                context.asset(MsximageAsset.assetSvgMsxIconsOrangeWarnIcon, noDark: true),
              ),
              const SizedBox(
                width: 8,
              ),
              Expanded(
                  child: Text(context.l10n().safety_wallet_turn_on_auto_content3,
                style: context
                    .font12()
                    .copyWith(color: context.cvColors().textFirst),
              ))
            ],
          ),
        ),
        const SizedBox(
          height: 20,
        ),
        MSXEditOneButtonWidget(
          btnTxt: context.l10n().safety_wallet_turn_on_now,
          additionalSpace: 16,
          onClickCallback: () {
            confirmCallback.call();
          },
        ),
      ],
    );
  }
}
