import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:widgets_to_image/widgets_to_image.dart';
import 'package:msx/generated/jc_assets.dart';

import '../msx_common/msx_wiget_image_download.dart';

// ignore: must_be_immutable
class MSXWalletsSaveAddressQr extends StatefulWidget {
  String coin;
  String name;
  String chain;
  String memo;
  String address;
  String coinUrl;

  MSXWalletsSaveAddressQr(
      {super.key,
      required this.coin,
      required this.name,
      required this.chain,
      required this.memo,
      required this.address,
      required this.coinUrl});

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsSaveAddressQr();
  }
}

class MSX_WalletsSaveAddressQr extends State<MSXWalletsSaveAddressQr> {
  WidgetsToImageController controller = WidgetsToImageController();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      Future.delayed(const Duration(seconds: 1), () {
        MSXLoading.show();
        widgeToImagedownload(context,controller)
            .then((value){
              MSXLoading.dismiss();
              XCMToast.success(value == true ? context.l10n().share_save_success : context.l10n().share_save_fail);
              Navigator.of(context).pop();
            });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 24),
      color: context.cvColors().bgMask,
      child: WidgetsToImage(controller: controller, child: getContent()),
    );
  }

  Widget getContent() {
    return Center(
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            color: context.cvColors().bgSecondTwo),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              height: 9,
            ),
            Text('${context.l10n().wallet_recharge} ${widget.coin.toUpperCase()}',
                style: context.cvColors().textFirst.s18W600),
            const SizedBox(height: 21),
            Container(
              width: 160,
              height: 160,
              padding: EdgeInsets.all(5),
              decoration: BoxDecoration(
                  border: Border.all(color: context.cvColors().borderSubtle, width: 1),
                  borderRadius: BorderRadius.all(Radius.circular(12))),
              child: QrImageView(data: widget.address,
                backgroundColor: Colors.white,
                padding: const EdgeInsets.all(5),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().wallet_network_name,
                  style: context.cvColors().textThird.s14W400,
                ),
                Text(
                  widget.chain,
                  style: context.cvColors().textFirst.s14W400,
                )
              ],
            ),
            SizedBox(
              height: widget.memo.isEmpty ? 0 : 12,
            ),
            widget.memo.isNotEmpty
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n().wallet_upload_memo,
                        style: context.cvColors().textThird.s14W400,
                      ),
                      Text(
                        widget.memo,
                        style: context.cvColors().textFirst.s14W400,
                      )
                    ],
                  )
                : const SizedBox(),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().wallet_network_china_recharge_address.format(['']),
                  style: context.cvColors().textThird.s14W400,
                ),
                const SizedBox(width: 20),
                Expanded(
                    child: Text(
                  widget.address,
                  textAlign: TextAlign.end,
                  style: context.cvColors().textFirst.s14W400,
                  maxLines: 2,
                  softWrap: true,
                ))
              ],
            ),
            const SizedBox(height: 12),
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                    color: context.cvColors().bgSecond),
                child: Text(
                  context.l10n().recharge_tips,
                  style: context.cvColors().textThird.s12W400,
                  maxLines: 2,
                  softWrap: true,
                )),
            const SizedBox(height: 20),
            Image.asset(context.asset(MsximageAsset.assetPngMsxUserAppLogoName), width: 90),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
