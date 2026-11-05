
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_main/msx_p2p_adv_list_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_main/msx_p2p_adv_type_page.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXBusinessCenterMainPage extends StatefulWidget {
  final String businessId;
  final String market;

  const MSXBusinessCenterMainPage({
    super.key,
    required this.businessId,
    required this.market,
  });

  @override
  State<MSXBusinessCenterMainPage> createState() => MSXBusinessCenterMainPageState();
}

class MSXBusinessCenterMainPageState extends State<MSXBusinessCenterMainPage>
    with SingleTickerProviderStateMixin {
  /// 设置展示的数据
  String nickname = ""; // 昵称
  String nickNameHeader = ""; //展示头像
  String registerTime = ""; //注册时间
  bool ifCertifiedMerchant = false; //是否是认证商家
  String volume = ""; //成交量
  String closingRate = ""; //成交率
  String avgReleaseTime = ""; //平均放行时间
  String complaint = ""; //申诉量/被申诉量
  String winLosing = ""; //胜诉量/败诉量
  String userId = ""; //用户id
  int? followStatus = -1; //0未关注 1已关注 2拉黑

  late TabController _tabController;

  final _advPageController = MSXAdvPageController();
  final _refreshPageController = MSXRefreshPageController();

  @override
  void initState() {
    super.initState();
    _getBusinessInfo();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _getBusinessInfo() {
    MSXP2pRepository().getP2pBusinessInfo(widget.businessId).then((value) {
      setState(() {
        nickname = value?.simple?.nickName ?? "";
        nickNameHeader = nickname[0];
        registerTime = DateFormat('yyyy-MM-dd').format(
            DateTime.fromMillisecondsSinceEpoch(
                value?.simple?.createTime ?? 0));
        if (value?.simple?.userType == 3) {
          ifCertifiedMerchant = true;
        } else {
          ifCertifiedMerchant = false;
        }
        userId = value?.simple?.userId ?? "";
        followStatus = value?.simple?.followStatus;
        volume = value?.merchant?.tradeCount.toString() ?? "";
        closingRate = value?.merchant?.tradeRate.toString() ?? "";
        avgReleaseTime = value?.merchant?.passAvgTime.toString() ?? "";
        complaint =
        "${value?.merchant?.appealCount?.toDecimalString(isNeedGroupSeparator: true)}/${value?.merchant?.beAppealCount?.toDecimalString(isNeedGroupSeparator: true)}";
        winLosing =
        "${value?.merchant?.winAppealCount?.toDecimalString(isNeedGroupSeparator: true)}/${value?.merchant?.loseAppealCount?.toDecimalString(isNeedGroupSeparator: true)}";
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor: Colors.transparent,
        appBar: const MSXJCAppBar(
          // isDark: false,
          // noDark: true,
        ),
        body: Column(
          children: [
            _topPersonalMessage(context),
            Expanded(child: _content(context, _advPageController, _refreshPageController))
          ],));
  }

  /// 个人信息
  Widget _topPersonalMessage(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Container(
          width: MSXUIConstants.px_48,
          height: MSXUIConstants.px_48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.cvColors().textFirst,
          ),
          child: Center(
            child: Text(
              nickNameHeader,
              textAlign: TextAlign.center,
              style: context.font21().copyWith(color: context.cvColors().white),
            ),
          ),
        ),
        const SizedBox(width: MSXUIConstants.px_14),
        Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.55,
                  child: AutoSizeText(
                    minFontSize: 8,
                    maxLines: 1,
                    nickname,
                    style: context
                        .font21()
                        .copyWith(color: context.cvColors().textFirst),
                  ),
                ),
                if(followStatus!=-1)
                  InkWell(
                    onTap: () {
                      MSXLoading.show();
                      MSXP2pRepository()
                          .actionFollowAndBlock(followStatus == 1 ? 0 : 1, userId)
                          .then((value) {
                        MSXLoading.dismiss();
                        setState(() {
                          if (value ?? false) {
                            if (followStatus == 1) {
                              followStatus = 0;
                            } else {
                              followStatus = 1;
                            }
                          }
                        });

                      });
                    },
                    child: Container(
                      width: 67,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: context.cvColors().bgInversePrimary,
                          borderRadius: BorderRadius.circular(16)),
                      child: AutoSizeText(
                        minFontSize: 8,
                        maxLines: 1,
                        followStatus == 1 ? context.l10n().msx_pay_c2c_cancle_follow: context.l10n().msx_pay_c2c_follow,
                        style: context.cvColors().textInverseMain.s14W500,
                      ),
                    ),
                  )
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "${context.l10n().reg_time}: $registerTime",
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textSecond),
            ),
            if (ifCertifiedMerchant)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Row(
                  children: [
                    Text(
                      context.l10n().otc_merchant_auth_user_center,
                      style: context
                          .font12()
                          .copyWith(color: context.cvColors().textSecond),
                    ),
                    const SizedBox(width: 4),
                    // Padding(
                    //   padding: const EdgeInsets.only(
                    //     top: 2,
                    //   ),
                    //   child: Image.asset(
                    //       context.asset(
                    //           MsximageAsset.assetPngMsxP2pBusinessAuthentication,
                    //           noDark: true),
                    //       width: 10,
                    //       height: 10),
                    // ),
                    SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxP2pBusinessAuthentication,
                          noDark: true),
                      width: 14,
                      height: 14,
                    ),
                  ],
                ),
              ),
            const SizedBox(
              height: 16,
            ),
          ],
        ),
      ],
    ).intoPadding(padding:  const EdgeInsets.only(
        top: MSXUIConstants.px_12,
        left: MSXUIConstants.commonPageMargin,
        right: MSXUIConstants.commonPageMargin));
  }

  Widget _content(BuildContext context, MSXAdvPageController advPageController,
      MSXRefreshPageController refreshPageController) {
    return  Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(
              left: MSXUIConstants.commonPageMargin,
              right: MSXUIConstants.commonPageMargin),
          child: Column(
            children: [
              Container(
                padding:
                const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 16),
                decoration: BoxDecoration(
                    color: context.cvColors().bgCommonQuaternary,
                    border: Border.all(
                        width: 0.5,
                        color: context.cvColors().divideSecondLine),
                    borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.l10n().k_line_chart_amount,
                                style: context.font12().copyWith(
                                    color: context.cvColors().textSecond)),
                            const SizedBox(height: 6),
                            Text(volume,
                                style: context
                                    .font16()
                                    .copyWith(fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Column(
                          children: [
                            Text(context.l10n().otc_transaction_rate,
                                style: context.font12().copyWith(
                                    color: context.cvColors().textSecond)),
                            const SizedBox(height: 6),
                            Text('$closingRate%',
                                style: context
                                    .font16()
                                    .copyWith(fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(context.l10n().otc_average_release_time,
                                style: context.font12().copyWith(
                                    color: context.cvColors().textSecond)),
                            const SizedBox(height: 6),
                            Text('$avgReleaseTime min',
                                style: context
                                    .font16()
                                    .copyWith(fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                // padding: const EdgeInsets.only(
                //     top: 14.5, left: 10, right: 10, bottom: 17.5),
                // decoration: BoxDecoration(
                //     color: context.cvColors().mainA10,
                //     borderRadius: BorderRadius.circular(4)),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(context.l10n().otc_appeal_volume,
                            style: context.font14().copyWith(
                                color: context.cvColors().textSecond)),
                        Text(complaint,
                            style: context.font14().copyWith(
                                color: context.cvColors().textFirst)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(context.l10n().otc_wins_volume,
                            style: context.font14().copyWith(
                                color: context.cvColors().textSecond)),
                        Text(winLosing,
                            style: context.font14().copyWith(
                                color: context.cvColors().textFirst)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TabBar(
            dividerHeight: 0,
            tabAlignment: TabAlignment.start,
            indicator: const MSXJCCustomIndicator(),
            controller: _tabController,
            // padding: EdgeInsets.only(left: MSXUIConstants.px_20),
            padding: const EdgeInsets.only(left: MSXUIConstants.px_20),
            labelPadding: const EdgeInsets.fromLTRB(0, 0, 20, 0),
            labelStyle:
            context.font16().copyWith(fontWeight: FontWeight.w500),
            unselectedLabelStyle:
            context.font16().copyWith(fontWeight: FontWeight.w500),
            isScrollable: true,
            indicatorWeight: 0,
            tabs: [
              Tab(text: context.l10n().otc_ta_buy),
              Tab(text: context.l10n().otc_ta_sell),
            ],
            // labelPadding: const EdgeInsets.fromLTRB(20, 0, 0, 0)
          ),
        ),
        const SizedBox(
          height: 1,
        ),
        const MSXCommonDividerLine(),
        Expanded(
            child: TabBarView(controller: _tabController, children: [
              MSXP2pAdvListPage(
                  side: MSXP2pSide.buy,
                  market: widget.market,
                  advPageController: advPageController,
                  refreshPageController: _refreshPageController,
                  ifEntrust: true,
                  entrustUserId: widget.businessId,
                  thirdPartyTap: () {
                    pushThirdParty(context);
                  }),
              MSXP2pAdvListPage(
                  side: MSXP2pSide.sell,
                  market: widget.market,
                  advPageController: advPageController,
                  refreshPageController: _refreshPageController,
                  ifEntrust: true,
                  entrustUserId: widget.businessId,
                  thirdPartyTap: () {
                    pushThirdParty(context);
                  })
            ])),
        if(followStatus!=-1)
          Padding(
            padding: EdgeInsets.only(
                top: 12,
                bottom: kJCScreenUtil.bottomBarHeight + 12,
                left: MSXUIConstants.commonPageMarginPro,
                right: MSXUIConstants.commonPageMarginPro),
            child: InkWell(
              onTap: () {
                if(followStatus==2){
                  _handlerBlock();
                  return;
                }
                showBasicDialog(
                    context: context,
                    title:context.l10n().msx_pay_c2c_block_user,
                    content:
                    context.l10n().msx_pay_c2c_block_user_content,
                    negativeText: context.l10n().cancel,
                    positiveText: context.l10n().confirm,
                    positiveOnPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                      _handlerBlock();
                    });
              },
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                        width: 1, color: context.cvColors().borderStrong)),
                child: Center(
                  child: Text(
                    followStatus == 2 ? context.l10n().msx_pay_c2c_cancle_block :context.l10n().msx_pay_c2c_block,
                    style: context.cvColors().textFirst.s16W500,
                  ),
                ),
              ),
            ),
          )
      ],
    );
  }


  void _handlerBlock(){
    MSXLoading.show();
    MSXP2pRepository()
        .actionFollowAndBlock(followStatus == 2?0:2, userId)
        .then((value) {
      MSXLoading.dismiss();
      if (value ?? false) {
        setState(() {
          if(followStatus == 2){
            followStatus=0;
          }else {
            followStatus =2;
          }
        });
      }
    });
    return;
  }

}
