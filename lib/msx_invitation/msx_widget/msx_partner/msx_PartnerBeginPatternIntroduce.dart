import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/generated/jc_assets.dart';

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
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 32, right: 32),
            child: Text(
              context.l10n().partner_jc_how_run,
              style: TextStyle(
                  color: context.cvColors().textFirst,
                  fontSize: 15,
                  fontWeight: FontWeight.w500),
            ),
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
      isDark
          ? MsximageAsset.assetPngMsxInvitationPartnerApplyIconDark
          : MsximageAsset.assetPngMsxInvitationPartnerApplyIcon,
      isDark
          ? MsximageAsset.assetPngMsxInvitationPartnerLoginServerDark
          : MsximageAsset.assetPngMsxInvitationPartnerLoginServer,
      isDark
          ? MsximageAsset.assetPngMsxInvitationPartnerInviteUserDark
          : MsximageAsset.assetPngMsxInvitationPartnerInviteUser,
      isDark
          ? MsximageAsset.assetPngMsxInvitationPartnerGetCommissionDark
          : MsximageAsset.assetPngMsxInvitationPartnerGetCommission,
    ];
    List<Widget> list = [];
    for (int i = 0; i <= titles.length - 1; i++) {
      list.add(_buildPageItem(i));
      list.add(SizedBox(height: 16));
    }
    return list;
  }

  Widget _buildPageItem(int index) {
    // context.asset('')
    String title = titles[index];
    String desc = descs[index];
    String img = imgs[index];

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border:
            Border.all(color: context.cvColors().divideSecondLine, width: 0.5),
      ),
      child: Row(
        children: [
          Image.asset(
            img,
            width: 40,
            height: 40,
          ),
          const SizedBox(
            width: 20,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                      color: context.cvColors().textFirst,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(
                  height: 2,
                ),
                Text(
                  desc,
                  maxLines: 5,
                  softWrap: true,
                  style: TextStyle(
                      color: context.cvColors().textSecond,
                      fontSize: 11,
                      fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
