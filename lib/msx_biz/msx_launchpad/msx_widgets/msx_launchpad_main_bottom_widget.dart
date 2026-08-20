import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXLaunchpadMainBottomWidget extends StatelessWidget {
  const MSXLaunchpadMainBottomWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
      const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical:34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().what_jc_starter,
            style: context.h1().copyWith(fontWeight: MSXFontWeightXT.medium2),
          ),
          const SizedBox(height: 15),
          Text(
            context.l10n().explain_what_jc_starter,
            style: context
                .h3()
                .copyWith(color: context.cvColors().textSecond,height: 1.5),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 20,
                        children: [
                          InkWell(
                            onTap: () {
                              // twitter
                              _launch('https://twitter.com/jclaunchpad');
                            },
                            child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxLaunchpadNewTwitterIcon),
                          ),
                          InkWell(
                            onTap: () {
                              // telegram
                              _launch('https://t.me/JCsupport_EN');
                            },
                            child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxLaunchpadNewTelegramIcon),
                          ),
                          InkWell(
                            onTap: () {
                              // email
                              final emailUri = Uri(
                                  scheme: 'mailto', path: 'launchpad@jc.com');
                              _launch(emailUri.toString());
                            },
                            child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxLaunchpadNewEmailIcon),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ],
              ),
              PositionedDirectional(
                top: -15,
                end: 0,
                child:
                SvgPicture.asset('assets/launchpad/launchpad_ad_logo.svg'),
              ),
            ],
          ),

          MSXRoundedButton(
            context.l10n().contact_us,
            borderRadius: 1000,
            height: 48,
            textColor: context.cvColors().white,
            onPressed: (){
              pushToWebView(title:context.l10n().contact_us ,url: "https://forms.gle/U6UXtq2tgAYahYKXA");
            },
          ),
          const SizedBox(height: 40,),
          Text(
            context.l10n().why_choose_us,
            style: context.h1().copyWith(fontWeight: MSXFontWeightXT.medium2),
          ),
          const SizedBox(height: 20),
          Wrap(
            runSpacing: 16,
            children: [
              _itemWidget(context, type: MSX_Item.quick),
              _itemWidget(context, type: MSX_Item.safe),
              _itemWidget(context, type: MSX_Item.exclusive),
            ],
          ),
        ],
      ),
    );
  }

  Widget _itemWidget(BuildContext context, {required MSX_Item type}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().buttonBorder,
            width: 0.5, // 边框宽度
          ),
          borderRadius: BorderRadius.circular(8.0)
      ),
      child: Row(
        children: [
          // SvgPicture.asset(type.assetPath),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type.title(context),
                  style: context.font16().copyWith(fontWeight: MSXFontWeightXT.medium),
                ),
                const SizedBox(height: 5),
                Text(
                  type.desc(context),
                  style: context.font14().copyWith(color:context.cvColors().textSecond, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 链接跳转
  void _launch(String urlString) async {
    if (await canLaunch(urlString)) {
      await launch(urlString);
    }
  }
}

enum MSX_Item {
  quick,
  safe,
  exclusive;

  // String get assetPath {
  //   switch (this) {
  //     case MSX_Item.quick:
  //       return MsximageAsset.assetSvgMsxLaunchpadNewLaunchpadQuickIcon;
  //     case MSX_Item.safe:
  //       return MsximageAsset.assetSvgMsxLaunchpadNewLaunchpadSafeIcon;
  //     case MSX_Item.exclusive:
  //       return MsximageAsset.assetSvgMsxLaunchpadNewLaunchpadExclusiveIcon;
  //   }
  // }

  String title(BuildContext context) {
    switch (this) {
      case MSX_Item.quick:
        return context.l10n().launchpad_info_quick;
      case MSX_Item.safe:
        return context.l10n().launchpad_info_safe;
      case MSX_Item.exclusive:
        return context.l10n().launchpad_info_exclusive;
    }
  }

  String desc(BuildContext context) {
    switch (this) {
      case MSX_Item.quick:
        return context.l10n().launchpad_info_quick_desc;
      case MSX_Item.safe:
        return context.l10n().launchpad_info_safe_desc;
      case MSX_Item.exclusive:
        return context.l10n().launchpad_info_exclusive_desc;
    }
  }
}

