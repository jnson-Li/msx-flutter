import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_apis/msx_welfare_center/msx_welfare_center_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_common/msx_sticky_widget_delegate.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_welfare_center_my_welfare_page.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';

import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWelfareCenterMainPage extends StatefulWidget {
  const MSXWelfareCenterMainPage({super.key, this.defaultIndex});

  final int? defaultIndex;

  @override
  State<MSXWelfareCenterMainPage> createState() => MSX_WelfareCenterMainPageState();
}

class MSX_WelfareCenterMainPageState extends State<MSXWelfareCenterMainPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  /// 待激活卡券数量
  int initCouponCount = 0;

  /// 待使用卡券数量
  int activeCouponCount = 0;

  late MSXWelfareCenterMyWelfarePage initPage;
  late MSXWelfareCenterMyWelfarePage activePage;
  late MSXWelfareCenterMyWelfarePage usedPage;
  late MSXWelfareCenterMyWelfarePage expirePage;

  @override
  void initState() {
    super.initState();
    setMethodCallHandler(context);
    _tabController = TabController(length: 4, vsync: this);
    _tabController.index = widget.defaultIndex ?? 0;
    _getCount();
    initPage = MSXWelfareCenterMyWelfarePage(
      status: MSXWelfareCenterCouponStatus.init,
      onRefresh: () {
        _getCount();
      },
    );
    activePage = MSXWelfareCenterMyWelfarePage(
      status: MSXWelfareCenterCouponStatus.active,
      onRefresh: () {
        _getCount();
      },
    );
    usedPage = MSXWelfareCenterMyWelfarePage(
      status: MSXWelfareCenterCouponStatus.used,
      onRefresh: () {
        _getCount();
      },
    );
    expirePage = MSXWelfareCenterMyWelfarePage(
      status: MSXWelfareCenterCouponStatus.expire,
      onRefresh: () {
        _getCount();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().welfare_center_title,
        actions: [
          InkWell(
            onTap: () async {
              final lang =
                  await MSXLocalizationUtils().getCurrentLan();
              String zendeskLan =
                  MSXLanguageUtils.getZendeskLanguageCode(lang);
              pushToWebView(
                  url:
                      'https://jcwork.zendesk.com/hc/$zendeskLan/articles/9133624331289');
            },
            child: Image.asset(
              context.asset(MsximageAsset.assetWebpMsxFinanceQuestionMark),
              width: 18,
              height: 18,
            ),
          ),
        ],
      ),
      body: ExtendedNestedScrollView(
        onlyOneScrollInBody: true,
        pinnedHeaderSliverHeightBuilder: () {
          return 44;
        },
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverPersistentHeader(
              delegate: MSXStickyWidgetDelegate(
                child: PreferredSize(
                  preferredSize: const Size.fromHeight(106),
                  child: _buildHeaderWidget(context),
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: MSXStickyWidgetDelegate(
                child: PreferredSize(
                  preferredSize: const Size.fromHeight(44),
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.cvColors().bgFirst,
                      border: Border(
                        bottom: BorderSide(
                          width: 1,
                          color: context.cvColors().inputBackground,
                          style: BorderStyle.solid,
                        ),
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TabBar(
                        dividerHeight: 0,
                        tabAlignment: TabAlignment.start,
                        controller: _tabController,
                        padding: EdgeInsets.zero,
                        isScrollable: true,
                        indicatorWeight: 3,
                        labelPadding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                        tabs: [
                          Tab(
                              text: context
                                  .l10n()
                                  .welfare_center_coupon_status_init_with_count
                                  .format([initCouponCount.toString()]),
                              height: 40),
                          Tab(
                              text: context
                                  .l10n()
                                  .welfare_center_coupon_status_active_with_count
                                  .format([activeCouponCount.toString()]),
                              height: 40),
                          Tab(
                              text: context
                                  .l10n()
                                  .welfare_center_coupon_status_used,
                              height: 40),
                          Tab(
                              text: context
                                  .l10n()
                                  .welfare_center_coupon_status_expire,
                              height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ];
        },
        body: Container(
          color: context.cvColors().bgFirst,
          child: TabBarView(
            controller: _tabController,
            children: [
              initPage,
              activePage,
              usedPage,
              expirePage,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderWidget(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n().welfare_center_available_coupon,
                      style: context.h3()),
                  const SizedBox(height: 10),
                  Text(
                    (initCouponCount + activeCouponCount).toString(),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().main,
                    ),
                  ),
                ],
              ),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxWelfareCenterImage),
                width: 103,
                height: 88,
              ),
            ],
          ),
        ),
        Container(height: 6, color: context.cvColors().bgStrokePrimaryLine),
      ],
    );
  }

  void _getCount() {
    MSXWelfareCenterRepository().welfareUserCouponCount().then((value) {
      int initCount = 0;
      int activeCount = 0;
      if (value != null) {
        for (var element in value) {
          switch (element.userCouponStatusEnum) {
            case MSXWelfareCenterCouponStatus.init:
              initCount = element.couponCount ?? 0;
              break;
            case MSXWelfareCenterCouponStatus.active:
              activeCount = element.couponCount ?? 0;
              break;
            default:
          }
        }
      }
      setState(() {
        initCouponCount = initCount;
        activeCouponCount = activeCount;
      });
    }).onError((error, stackTrace) {});
  }
}
