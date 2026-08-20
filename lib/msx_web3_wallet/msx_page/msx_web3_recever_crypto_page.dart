import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_clipboard_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_platform_text.dart';
import 'package:msx/generated/jc_assets.dart';

/**
  * 接收加密货币
  */
class MSXReceverCrypto extends StatefulWidget {
  MSXReceverCrypto({super.key, this.tokenEntity});

  TokenEntity? tokenEntity;

  @override
  State<StatefulWidget> createState() {
    return MSX_ReceverCryptoState();
  }
}

class MSX_ReceverCryptoState
    extends MSXWalletBaseState<MSXReceverCrypto, MSXReceverCryptoContoller> {
  @override
  MSXReceverCryptoContoller createController() {
    return MSXReceverCryptoContoller();
  }

  @override
  void onInit() {
    super.onInit();
    controller.fromTokenDetail.value = widget.tokenEntity;
    controller.getTokenInfo();
  }

  final MSXClipboardService _clipboardHelper = MSXClipboardService();

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return AppBar(
        leading: InkWell(
      onTap: () {
        context.popHybrid();
      },
      child: Padding(
        padding:
            EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20, vertical: 12),
        child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeClose, noDark: true)),
      ),
    ));
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        Obx(() {
          String url = controller.coinLogoPath.value;
          if (!url.startsWith("assets/web3")) {
            return MSXRoundedNetworkImage(
              context: context,
              imageUrl: controller.coinLogoPath.value,
              width: 45,
              height: 45,
            );
          }
          return Image.asset(
            controller.coinLogoPath.value,
            width: 45,
            height: 45,
          );
        }),
        SizedBox(
          height: 18,
        ),
        Obx(() {
          return SizedBox(
            height: 160,
            width: 160,
            child: QrImageView(
              data: controller.senderAddress.value,
              backgroundColor: Colors.white,
            ),
          );
        }),
        SizedBox(height: 12),
        MSXPlatformText(
            platform: controller.chainName.value,
            defaultStyle: context.font12().copyWith(
                color: context.cvColors().textDisable,
                fontWeight: FontWeight.w500),
            platformStyle: context.font12().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w500)),
        SizedBox(
          height: 40,
        ),
        Container(
          padding: EdgeInsets.all(16.0),
          decoration: BoxDecoration(
              border: Border.all(color: context.cvColors().divideSecondLine),
              borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        controller.symbol.value,
                        style: context
                            .font15()
                            .copyWith(fontWeight: MSXFontWeightXT.w500),
                      ),
                      SizedBox(
                        width: 4,
                      ),
                      Container(
                        padding: EdgeInsets.only(
                            left: 6, right: 6, top: 1, bottom: 1),
                        decoration:
                            BoxDecoration(color: context.cvColors().bgThird),
                        child: Text(
                          controller.chainName.value,
                          style: context.font12().copyWith(
                              color: context.cvColors().textSecond),
                        ),
                      )
                    ],
                  ),
                  SizedBox(
                    height: 4,
                  ),
                  Obx(() {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            controller.senderAddress.value,
                            style: context.font12().copyWith(
                                color: context.cvColors().textThird,
                                fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
            SizedBox(
              width: 24,
            ),
            InkWell(
              onTap: () {
                //复制推荐链接
                _clipboardHelper.copyWithAutoClear(
                    context, controller.senderAddress.value);
              },
              child: Container(
                width: 52,
                height: 32,
                decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(20)),
                child: Center(
                  child: SvgPicture.asset(
                    width: 13,
                    height: 13,
                    MsximageAsset.assetSvgMsxWeb3ReceiveAddressCopy,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  ),
                ),
              ),
            )
          ]),
        ),
      ],
    ).intoPadding(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 26),
    );
  }

  @override
  void dispose() {
    super.dispose();
    _clipboardHelper.dispose();
  }
}
