import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_common_share_bottom_action_widget.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:msx/generated/jc_assets.dart';

Future showCommonShareWidget(BuildContext context,
    {required Uint8List imageValue}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    barrierColor: context.cvColors().maskBackground,
    backgroundColor: Colors.transparent,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.only(
            topStart: Radius.circular(16), topEnd: Radius.circular(16))),
    builder: (context) {
      return MSXCommonCaptureShareWidget(imageValue: imageValue);
    },
  );
}

class MSXCommonCaptureShareWidget extends StatefulWidget {
  const MSXCommonCaptureShareWidget({super.key, required this.imageValue});

  final Uint8List imageValue;

  @override
  State<MSXCommonCaptureShareWidget> createState() =>
      MSX_CommonCaptureShareWidgetState();
}

class MSX_CommonCaptureShareWidgetState extends State<MSXCommonCaptureShareWidget> {
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height * 0.9;

    return Container(
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadiusDirectional.only(
              topStart: Radius.circular(16), topEnd: Radius.circular(16))),
      constraints: BoxConstraints(minHeight: height, maxHeight: height),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 33,
              height: 4,
              margin: EdgeInsets.only(top: 6, bottom: 6),
              color: context.cvColors().divideSecondLine,
            ),
          ),
          Container(
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Text(
              context.l10n().app_capture_share_title,
              style: context.cvColors().textFirst.s18W500,
            ),
          ),
          SizedBox(
            height: 12,
          ),
          _mainBody(context),
          _bottomActionWidget(context),
        ],
      ),
    );
  }

  Widget _mainBody(BuildContext context) {
    return Expanded(
      child: Container(
        alignment: Alignment.bottomCenter,
        child: IntrinsicWidth(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              border: Border.all(
                  color: context.cvColors().divideSecondLine, width: 1),
            ),
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              child: Image.memory(
                widget.imageValue,
                fit: BoxFit.fitWidth,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomActionWidget(BuildContext context) {
    return MSXCommonShareBottomActionWidget(onSave: _onSave, onShare: _onShare);
  }

  /// 下载
  void _onSave() {
    MSXHostAppRepository()
        .hostAppInfoApi
        .downloadImg(uint8ListTob64(widget.imageValue)).then((value){
          if(value){
            context.popHybrid();
          }
    });
  }

  /// 分享
  void _onShare() {
    MSXHostAppRepository()
        .hostAppInfoApi
        .shareSocial(2, null, uint8ListTob64(widget.imageValue), 2);
    context.popHybrid();
  }
}

Widget CaptureShareWidget(
    {required BuildContext context, required Uint8List image}) {
  final screenSize = MediaQuery.of(context).size;

  return Container(
    width: screenSize.width,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      border: Border.all(color: Colors.transparent, width: 0.1),
    ),
    child: Stack(
      children: [
        Image.memory(
          image,
          fit: BoxFit.fitWidth,
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            color: context.cvColors().bgThird,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipOval(
                      child: Image.asset(
                        context.asset(
                          MsximageAsset.assetPngMsxUserAppLogo,
                        ),
                        width: 40,
                        height: 40,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MSX',
                          style: context.cvColors().textFirst.s14W600,
                        ),
                        SizedBox(
                          height: 4,
                        ),
                        SizedBox(
                          width: screenSize.width - 150,
                          child: Text(
                            context.l10n().jc_share_slogan,
                            style: context.cvColors().textThird.s12W400,
                          ),
                        )
                      ],
                    )
                  ],
                ),
                QrImageView(
                  padding: const EdgeInsets.all(2),
                  size: 50,
                  data: MSXInvitationUtils.getInvitationUrl(''),
                  backgroundColor: context.cvColors().white,
                )
              ],
            ),
          ),
        )
      ],
    ),
  );
}
