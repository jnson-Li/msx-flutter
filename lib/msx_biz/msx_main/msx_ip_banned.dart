import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:intl/intl.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:intl/intl.dart';

class MSXIpBanned extends StatefulWidget {
  const MSXIpBanned({super.key, required this.ip});

  final String ip;

  @override
  State<MSXIpBanned> createState() => MSX_JcIpBannedState();
}

class MSX_JcIpBannedState extends State<MSXIpBanned> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(children: [
        const SizedBox(height: kToolbarHeight),
        const SizedBox(height: 80),
        SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxHomeIpBanned),
          width: 100,
          height: 100,
        ),
        const SizedBox(height: 32),
        Text(context.l10n().current_ip_banned,
            style: context
                .font20()
                .copyWith(color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight700)),
        const SizedBox(height: 16),
        Container(
          alignment: Alignment.centerLeft,
          child: Text(
              context
                  .l10n()
                  .current_ip_banned_description
                  .format([(widget.ip), (DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()))]),
              style: context.font14().copyWith(color: context.cvColors().textFirst, height: 1.5)),
        ),
        const SizedBox(height: 16),
        Container(
          alignment: Alignment.centerLeft,
          child: EasyRichText(
            context.l10n().current_ip_banned_email.format(['support@mxcm.com']),
            patternList: [
              EasyRichTextPattern(
                  targetString: 'support@mxcm.com',
                  recognizer: TapGestureRecognizer()
                    ..onTap = () {
                      Clipboard.setData(const ClipboardData(text: 'support@mxcm.com'));
                      XCMToast.success(context.l10n().copy_success);
                    },
                  style: context.font14().copyWith(color: context.cvColors().main))
            ],
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            ),
            defaultStyle: context.font14().copyWith(color: context.cvColors().textThird),
          ),
        )
      ]),
    );
  }
}

class MSXIpBannedModel {
  bool? black;
  String? ip;

  MSXIpBannedModel.fromJson(Map<String, dynamic> json) {
    black = json['black'];
    ip = json['ip'];
  }
}
