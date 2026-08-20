import 'dart:io';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/generated/jc_assets.dart';
class MSXWalletTitleBarWidget extends StatelessWidget {
  const MSXWalletTitleBarWidget({super.key, this.walletImg, this.walletName, this.actionSetting, this.chainWidget, this.changeWalletCallback, this.actionCopy});

  final String? walletImg;
  final String? walletName;
  final VoidCallback? actionSetting;
  final Widget? chainWidget;
  final VoidCallback? changeWalletCallback;
  final VoidCallback? actionCopy;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        ),
        SizedBox(
            height: Platform.isAndroid ? 50.0 : 44.0,
            child: Padding(
                padding: const EdgeInsets.only(left: 0, right: 0),
                child: Row(
                  children: [
                    Visibility(
                        visible: false,
                        child: MSXRoundedNetworkImage(
                          context: context,
                          imageUrl: walletImg ?? "",
                          width: 32,
                          height: 32,
                        )),

                    // const SizedBox(
                    //   width: 8,
                    // ),
                    InkWell(
                      onTap: changeWalletCallback,
                      child: Row(
                      children: [
                        Text(
                          walletName ?? "",
                          style: context.font16().copyWith(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(
                          width: 8,
                        ),
                        SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxWeb3SolidArrowDownImg,
                              noDark: true),
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcIn,
                          ),
                          width: 5,
                          height: 5,
                        ),
                      ],
                      )
                    ),

                    const SizedBox(width: 28,),

                    InkWell(
                      onTap: actionCopy,
                      child: SvgPicture.asset(
                        width: 18,
                        height: 18,
                        context.asset(MsximageAsset.assetSvgMsxWeb3Copy, noDark: true),
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),

                    const Spacer(),
                    chainWidget != null ? chainWidget! : const SizedBox(),
                    // const SizedBox(
                    //   width: 16,
                    // ),
                    // InkWell(
                    //   onTap: actionSetting,
                    //   child: SvgPicture.asset(
                    //     MsximageAsset.assetSvgMsxWalletsWeb3Setting,
                    //     width: 20,
                    //     height: 20,
                    //   ),
                    // ),
                  ],
                )))
      ],
    );
  }
}
