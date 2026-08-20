import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

class MSXHomeSafetyTipView extends StatefulWidget {
  const MSXHomeSafetyTipView({super.key});

  @override
  State<MSXHomeSafetyTipView> createState() => MSXHomeSafetyTipViewState();
}

class MSXHomeSafetyTipViewState extends State<MSXHomeSafetyTipView> {
  @override
  void initState() {
    super.initState();
    // 安全模块曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackSecurityModuleExposure();
    });
  }

  /// 安全模块曝光埋点
  void _trackSecurityModuleExposure() {
    MSXHomeEventsTracker.trackSecurityModuleShow();
  }

  /// 查看 POR 点击埋点
  void _trackViewPORClick() {
    MSXHomeEventsTracker.trackViewPORClick();
  }

  /// 查看关于我们点击埋点
  void _trackViewAboutUsClick() {
    MSXHomeEventsTracker.trackViewAboutUsClick();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: EdgeInsetsGeometry.symmetric(horizontal: 16, vertical: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.l10n().home_secure_and_trustworthy,
              style: context.cvColors().textFirst.s18W600.copyWith(height: 26 / 18)),
          const SizedBox(height: 12),
          InkWell(
              onTap: () {
                // 查看 POR 点击埋点
                _trackViewPORClick();
                final url = MSXZendeskHelper.getZendeskPathUrlWith(MSXZendeskHelper.unLoginHomeSafeTip);
                pushToWebView(url: url);
              },
              child: Container(
                  height: 112,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgFirst,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        SizedBox(
                          height: 88,
                          width: 88,
                          child: SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxHomeKeepYourSafetyTipOne),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                context
                                    .l10n()
                                    .home_over_100m_in_reserves_plus_120_protection_for_your_assets,
                                maxLines: 2,
                                style: context.cvColors().textFirst.s14W400,
                              ),
                              Row(
                                children: [
                                  Text(
                                    context.l10n().view_more,
                                    style: context.cvColors().textThird.s12W400,
                                  ),
                                  const SizedBox(width: 4),
                                  SvgPicture.asset(
                                    width: 14,
                                    height: 14,
                                    context.asset(MsximageAsset.assetSvgMsxHomeSafetyTipRightArrow),
                                  )
                                ],
                              ).marginOnly(bottom: 4)
                            ],
                          ),
                        ),
                      ],
                    ),
                  ))),
          MSXCommonDividerLine(color: context.cvColors().borderSubtle),
          InkWell(
              onTap: () {
                // 查看关于我们点击埋点
                _trackViewAboutUsClick();
                String aboutUSPageURL = MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.about);
                pushToWebView(url: aboutUSPageURL);
                // Navigator.push(
                //   context,
                //   MaterialPageRoute(
                //       builder: (context) => const MSXAboutJCPage()),
                // );
              },
              child: Container(
                  height: 112,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgFirst,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        SizedBox(
                          height: 88,
                          width: 88,
                          child: SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxHomeKeepYourSafetyTipTwo),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n().home_trusted_by_50m_users_over_10_years,
                                maxLines: 2,
                                style: context.cvColors().textFirst.s14W400,
                              ),
                              Row(
                                children: [
                                  Text(
                                    context.l10n().view_more,
                                    style: context.cvColors().textThird.s12W400,
                                  ),
                                  const SizedBox(width: 4),
                                  SvgPicture.asset(
                                    width: 14,
                                    height: 14,
                                    context.asset(MsximageAsset.assetSvgMsxHomeSafetyTipRightArrow),
                                  )
                                ],
                              ).marginOnly(bottom: 4)
                            ],
                          ),
                        ),
                      ],
                    ),
                  ))),
          MSXCommonDividerLine(color: context.cvColors().borderSubtle),
        ]));
  }
}
