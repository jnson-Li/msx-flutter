import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXPartnerBeginPatternIntroduce extends StatefulWidget {
  const MSXPartnerBeginPatternIntroduce({super.key});

  @override
  State<StatefulWidget> createState() {
    return MSX_PartnerBeginPatternIntroduce();
  }
}

class MSX_PartnerBeginPatternIntroduce
    extends State<MSXPartnerBeginPatternIntroduce> {
  List<String> titles = [];
  List<String> descs = [];
  List<String> imgs = [];

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              context.l10n().partner_jc_how_run,
              style: context.cvColors().textFirst.s20W700,
            ),
          const SizedBox(
            height: 20,
          ),
          ..._buildPageList(context),
        ],
      ),
    );
  }

  List<Widget> _buildPageList(BuildContext context) {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    titles = [
      context.l10n().partner_jc_how_run_title_one,
      context.l10n().partner_jc_how_run_title_two,
      context.l10n().partner_jc_how_run_title_three,
      context.l10n().partner_jc_how_run_title_four,
    ];

    descs = [
      context.l10n().partner_jc_how_run_desc_one,
      context.l10n().partner_jc_how_run_desc_two,
      context.l10n().partner_jc_how_run_desc_three,
      context.l10n().partner_jc_how_run_desc_four,
    ];
    imgs = [
      MsximageAsset.assetSvgMsxCvUserPartner,
      MsximageAsset.assetSvgMsxInvitationPartnerLoginServer,
      MsximageAsset.assetSvgMsxInvitationPartnerInviteUser,
      MsximageAsset.assetSvgMsxInvitationPartnerGetCommission,
    ];
    List<Widget> list = [];
    for (int i = 0; i <= titles.length - 1; i++) {
      list.add(_buildPageItem(i));
      list.add(const SizedBox(height: 16));
    }
    return list;
  }

  Widget _buildPageItem(int index) {
    // context.asset('')
    String title = titles[index];
    String desc = descs[index];
    String img = imgs[index];

    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(width: 20,),
              Visibility(
                visible: index > 0 ? true : false,
                child: Container(
                    width: 1,
                    height: 20,
                    color: context.cvColors().divideSecondLine,
                  ),
              ),
            ],
          ),
          const SizedBox(height: 10,),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                        color: context.cvColors().borderDefault,
                        width: 1)),
                child: Center(
                  child: SvgPicture.asset(
                    context.asset(img),
                    width: 20,
                    height: 20,
                    colorFilter:
                        ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
                  ),
                ),
              ),
              const SizedBox(
                width: 20,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${index + 1}. $title",
                      style: context.cvColors().textFirst.s16W500,
                    ),
                    const SizedBox(
                      height: 2,
                    ),
                    Text(
                      desc,
                      maxLines: 5,
                      softWrap: true,
                      style: context.cvColors().textSecond.s14W400,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      );
  }
}
