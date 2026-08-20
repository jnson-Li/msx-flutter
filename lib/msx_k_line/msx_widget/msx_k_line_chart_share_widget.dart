import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:msx/generated/jc_assets.dart';

import '../../main.dart';

Future showKlineShareWidget(BuildContext context,
    {required Uint8List imageValue}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return MSXKlineChartShareWidget(imageValue: imageValue);
    },
  );
}

class MSXKlineChartShareWidget extends StatefulWidget {
  const MSXKlineChartShareWidget({super.key, required this.imageValue});

  final Uint8List imageValue;

  @override
  State<MSXKlineChartShareWidget> createState() => MSX_KlineChartShareWidgetState();
}

class MSX_KlineChartShareWidgetState extends State<MSXKlineChartShareWidget> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _mainBody(context),
        _bottomActionWidget(context),
      ],
    );
  }

  Widget _mainBody(BuildContext context) {
    return Expanded(
      child: Container(
        padding:
            EdgeInsets.fromLTRB(36, kJCScreenUtil.statusBarHeight + 20, 36, 0),
        alignment: Alignment.bottomCenter,
        child: Image.memory(
          widget.imageValue,
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget _bottomActionWidget(BuildContext context) {
    return MSXShareBottomActionWidget(onSave: _onSave, onShare: _onShare);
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

Widget klineChartShareWidget(
    {required BuildContext context, required Image image}) {
  final screenSize = MediaQuery.of(context).size;

  final radio = min((screenSize.height - 180) / screenSize.height, 0.8);

  return Container(
    width: screenSize.width,
    clipBehavior: Clip.antiAlias,
    decoration: const BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(5)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: context.cvColors().bgFirst,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: SvgPicture.asset('assets/invitation/jc_new_icon.svg'),
              ),
              const SizedBox(height: 20),
              Container(
                width: screenSize.width * radio,
                height: screenSize.height * radio,
                decoration: BoxDecoration(
                    color: context.cvColors().bgFirst,
                    boxShadow: [
                      BoxShadow(
                        color: context.cvColors().blackShadow,
                        offset: const Offset(0, -5),
                        blurRadius: 20,
                      )
                    ]),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    image,
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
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
                      context.assetNoDark(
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
                        Global.channelConfigModel?.appName ?? "",
                        style: context
                            .h3()
                            .copyWith(fontWeight: MSXFontWeightXT.medium),
                      ),
                      SizedBox(
                        width: screenSize.width - 150,
                        child: Text(
                          context.l10n().jc_share_slogan,
                          style: context.h4(),
                        ),
                      )
                    ],
                  )
                ],
              ),
              QrImageView(
                padding: const EdgeInsets.all(2),
                size: 64,
                data: MSXInvitationUtils.getInvitationUrl(''),
                backgroundColor: context.cvColors().white,
              )
            ],
          ),
        )
      ],
    ),
  );
}
