import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_widget/msx_payout_methods_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_widget/msx_show_onboarding_guide_dialog.dart';

import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';

/// P2P 个人中心页面
class MSXP2pPersonalCenterPage extends StatefulWidget {
  const MSXP2pPersonalCenterPage({super.key, this.showTitle = true});

  final bool showTitle;

  @override
  State<MSXP2pPersonalCenterPage> createState() => MSXP2pPersonalCenterPageState();
}

class MSXP2pPersonalCenterPageState extends State<MSXP2pPersonalCenterPage>
    with LifecycleAware, LifecycleMixin {
  ///用户信息
  MSXUserInfoModel? userInfoModel;

  /// 设置展示的数据
  String nickname = ""; // 昵称
  String nickNameHeader = ""; //展示头像
  String phoneNum = ""; //手机号
  bool bindPhoneNum = true; //是否绑定了手机号
  String registerTime = ""; //注册时间
  bool ifCertifiedMerchant = false; //是否是认证商家
  String volume = ""; //成交量
  String closingRate = ""; //成交率
  String avgReleaseTime = ""; //平均放行时间
  String complaint = ""; //申诉量/被申诉量
  String winLosing = ""; //胜诉量/败诉量
  //个人条目
  List<MSXMineItem> mineItems = [];

  final GlobalKey<MSXPayoutMethodsPageState> _childKey = GlobalKey<MSXPayoutMethodsPageState>();

  @override
  void initState() {
    super.initState();
    EasyLoading.show();

    /// 获取用户信息
    _getUserInfo();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _getUserInfo();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  void _getUserInfo() {
    MSXUserInfoManager().getUserInfoFromApi().then((value) {
      setState(() {
        userInfoModel = value;
      });

      /// 获取OTC服务的用户信息
      _getOTCUserInfo();
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
    });
  }

  void _getOTCUserInfo() {
    MSXP2pRepository().getP2pUserInfo().then((value) {
      EasyLoading.dismiss();
      String? name = "";
      if (value != null && value.simple != null) {
        if (value.simple?.nickName != null && value.simple!.nickName.isNotNullOrBlank) {
          name = value.simple?.nickName;
        } else {
          name = value.simple?.userName;
        }
      }

      setState(() {
        nickname = name ?? "";
        nickNameHeader = nickname[0];

        /// 手机号为空展示去绑定
        if (userInfoModel?.mobile.isNullOrBlank == true) {
          bindPhoneNum = false;
        } else {
          bindPhoneNum = true;
          phoneNum = userInfoModel?.mobile ?? "";
        }
        DateTime dateTime = DateTime.parse(userInfoModel?.regTime ?? "");
        String dateString = dateTime.toIso8601String().split('T')[0];
        registerTime = dateString;
        if (value?.simple?.userType == 3) {
          ifCertifiedMerchant = true;
        } else {
          ifCertifiedMerchant = false;
        }
        _initMineItems();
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

  void _initMineItems() {
    mineItems.clear();
    mineItems.add(MSXMineItem(0, context.l10n().payment_method));
    mineItems.add(MSXMineItem(1, context.l10n().msx_pay_c2c_follow_and_block));
    mineItems.add(MSXMineItem(2, context.l10n().otc_more_merchant_ca));
    if (ifCertifiedMerchant) {
      mineItems.add(MSXMineItem(5, context.l10n().otc_adv_management));
      mineItems.add(MSXMineItem(22, context.l10n().c2c_quick_message));
    }
    mineItems.add(MSXMineItem(21, context.l10n().c2c_price_alert));
    // mineItems.add(MSXMineItem(100,''));
    mineItems.add(MSXMineItem(10, context.l10n().recharge_fast_question));
    mineItems.add(MSXMineItem(11, context.l10n().otc_beginner_guide));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor: Colors.transparent,
      appBar: widget.showTitle
          ? MSXJCAppBar(
              title: context.l10n().otc_user_center,
              // isDark: false,
              // noDark: true,
            )
          : null,
      body: Column(
        children: [
          _topPersonalMessage(context),
          const SizedBox(
            height: 20,
          ),
          _tradeInfo(),
          const SizedBox(
            height: 20,
          ),
          Expanded(child: _mineItems()),
          // _content(context)
        ],
      ),
    );
  }

  /// 个人信息
  Widget _topPersonalMessage(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    return Container(
      padding: const EdgeInsets.only(top: MSXUIConstants.px_20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // const SizedBox(width: 16),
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
                style: context.font22().copyWith(color: context.cvColors().iconWhiteBlackBg),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: AutoSizeText(nickname,
                          style: context.font21().copyWith(
                              color: context.cvColors().textFirst, fontWeight: FontWeight.w500),
                          maxLines: 1,
                          minFontSize: 8,
                          strutStyle: const StrutStyle(forceStrutHeight: true)),
                    ),
                    InkWell(
                      onTap: () {
                        MSXP2pRouters().startP2PPersonalEditNickName(context).then((value) {
                          if (value != null && value == true) {
                            /// 更新了昵称，重新获取OTC用户信息
                            _getOTCUserInfo();
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: 17, top: 7, bottom: 7),
                        child: SvgPicture.asset(
                          width: 14,
                          height: 14,
                          context.asset(MsximageAsset.assetSvgMsxP2pPersonalCenterEdit, noDark: true),
                          colorFilter:
                              ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Text(
                    "${context.l10n().reg_time}: $registerTime",
                    style: context.font12().copyWith(color: context.cvColors().textSecond),
                  ),
                ]),
                if (bindPhoneNum)
                  Padding(
                    padding: const EdgeInsets.only(top: 6.0),
                    child: Text(
                      "${context.l10n().otc_phone_no}: $phoneNum",
                      style: context.font12().copyWith(color: context.cvColors().textSecond),
                    ),
                  ),
                if (!bindPhoneNum)
                  InkWell(
                    onTap: () {
                      MSXSecurityFaItemCheckHelper.getCheckItem(context,
                          faBizType: MSXFaBizType.bindMobile);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Row(
                        children: [
                          Text(
                            " ${context.l10n().otc_phone_no}:",
                            style: context
                                .h6()
                                .copyWith(color: context.cvColors().textIconStaticPrimaryBlack),
                          ),
                          const SizedBox(width: 4),
                          Stack(
                            children: <Widget>[
                              Text(
                                context.l10n().otc_to_bind,
                                style: context
                                    .h6()
                                    .copyWith(color: context.cvColors().textIconStaticPrimaryBlack),
                              ),
                              Positioned(
                                bottom: 0, // 调整这个值来设置下划线的位置
                                left: 0,
                                right: 0,
                                child: Container(
                                  height: 1, // 下划线的高度
                                  color: context.cvColors().textIconStaticPrimaryBlack, // 下划线的颜色
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                if (ifCertifiedMerchant)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          context.l10n().otc_merchant_auth_user_center,
                          style: context.font12().copyWith(color: context.cvColors().textSecond),
                        ),
                        const SizedBox(width: 2),
                        Image.asset(
                            context.asset(MsximageAsset.assetPngMsxP2pBusinessAuthentication, noDark: true),
                            width: 10,
                            height: 10),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ).intoPadding(
        padding: const EdgeInsets.only(
            left: MSXUIConstants.commonPageMargin, right: MSXUIConstants.commonPageMargin));
  }

  ///交易信息
  Widget _tradeInfo() {
    return Container(
      padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 16),
      decoration: BoxDecoration(
          color: context.cvColors().bgCommonQuaternary,
          border: Border.all(color: context.cvColors().divideSecondLine, width: 0.5),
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
                      style: context.font12().copyWith(color: context.cvColors().textSecond)),
                  const SizedBox(height: 6),
                  Text(volume, style: context.font16().copyWith(fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Column(
                children: [
                  Text(context.l10n().otc_transaction_rate,
                      style: context.font12().copyWith(color: context.cvColors().textSecond)),
                  const SizedBox(height: 6),
                  Text('$closingRate%',
                      style: context.font16().copyWith(fontWeight: FontWeight.w500)),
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
                      style: context.font12().copyWith(color: context.cvColors().textSecond)),
                  const SizedBox(height: 6),
                  Text('$avgReleaseTime min',
                      style: context.font16().copyWith(fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        ],
      ),
    ).intoPadding(
        padding: const EdgeInsets.only(
            left: MSXUIConstants.commonPageMargin, right: MSXUIConstants.commonPageMargin));
  }

  //个人条目
  Widget _mineItems() {
    return ListView(
      children: mineItems
          .mapIndexed((index, e) => getItem(mineItems[index].name, mineItems[index].id))
          .toList(),
    );
  }

  Widget getItem(String? name, int? id) {
    if (id == 100) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12.0),
        child: MSXCommonDividerLine(),
      );
    }
    return SizedBox(
      height: 50,
      child: InkWell(
        onTap: () {
          _itemClick(id ?? -1);
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                name ?? '',
                style: context.font15().copyWith(fontWeight: MSXFontWeightXT.w500),
              ),
            ),
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxP2pC2cMineNext, noDark: true),
              colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn),
            )
          ],
        ),
      ),
    ).intoPadding(
        padding: const EdgeInsets.only(
            left: MSXUIConstants.commonPageMargin, right: MSXUIConstants.commonPageMargin));
  }

  void _itemClick(int id) {
    //收款方式
    if (id == 0) {
      MSXP2pRouters.startPayoutMethods(context);
    }
    //关注/拉黑
    else if (id == 1) {
      MSXP2pRouters.goFollowAndBlock(context);
    }
    //商家申请
    else if (id == 2) {
      MSXP2pRouters.startP2pBusinessApplication(context);
    }
    //广告管理
    else if (id == 5) {
      int authLevel = MSXUserInfoManager().getUserInfo()?.authLevel ?? 0;
      if (authLevel == 0) {
        showBasicDialog(
          context: context,
          title: context.l10n().jc_reminder,
          content: context.l10n().otc_auth_tag_tips,
          negativeText: context.l10n().cancel,
          positiveText: context.l10n().jc_sure,
          positiveOnPressed: () {
            Navigator.of(context).pop();
            pushToVerification(context);
          },
        );
      } else {
        context.push(MSXP2pRouters.p2pAdvManagePage);
      }
    }
    //常见问题
    else if (id == 10) {
      // 常见问题
      context.push(MSXP2pRouters.p2pCommonProblem);
    }
    //新手指导
    else if (id == 11) {
      showOnboardingGuide(context, MSXP2pSide.buy);
    } else if (id == 21) {
      //价格提醒
      context.push(MSXP2pRouters.priceNotifiactionPage);
    } else if (id == 22) {
      //价格提醒
      context.push(MSXP2pRouters.quickMessagePage);
    }
  }

  Widget _content(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(
          left: MSXUIConstants.commonPageMargin,
          right: MSXUIConstants.commonPageMargin,
          top: MSXUIConstants.px_20),
      height: MediaQuery.of(context).size.height - 170,
      // decoration: BoxDecoration(
      //   color: context.cvColors().bgFirst,
      //   borderRadius: const BorderRadius.only(
      //     topLeft: Radius.circular(15.0),
      //     topRight: Radius.circular(15.0),
      //   ),
      // ),
      // decoration: BoxDecoration(
      //     border: Border.all(color: context.cvColors().divideSecondLine),
      //     borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 16),
            decoration: BoxDecoration(
                color: context.cvColors().bgCommonQuaternary,
                border: Border.all(color: context.cvColors().divideSecondLine),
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
                            style:
                                context.font12().copyWith(color: context.cvColors().textSecond)),
                        const SizedBox(height: 6),
                        Text(volume, style: context.font16().copyWith(fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Column(
                      children: [
                        Text(context.l10n().otc_transaction_rate,
                            style:
                                context.font12().copyWith(color: context.cvColors().textSecond)),
                        const SizedBox(height: 6),
                        Text('$closingRate%',
                            style: context.font16().copyWith(fontWeight: FontWeight.w500)),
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
                            style:
                                context.font12().copyWith(color: context.cvColors().textSecond)),
                        const SizedBox(height: 6),
                        Text('$avgReleaseTime min',
                            style: context.font16().copyWith(fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            // padding: const EdgeInsets.only(
            //     top: 14.5, left: 0, right: 0, bottom: 17.5),
            // decoration: BoxDecoration(
            //     color: context.cvColors().mainA10,
            //     borderRadius: BorderRadius.circular(4)),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.l10n().otc_appeal_volume,
                        style: context.font14().copyWith(color: context.cvColors().textSecond)),
                    Text(complaint,
                        style: context.font14().copyWith(color: context.cvColors().textSecond)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.l10n().otc_wins_volume,
                        style: context.font14().copyWith(color: context.cvColors().textSecond)),
                    Text(winLosing,
                        style: context.font14().copyWith(color: context.cvColors().textSecond)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(context.l10n().otc_payment_method,
                  style: context.font16().copyWith(fontWeight: FontWeight.w500)),
              InkWell(
                onTap: () {
                  MSXP2pRouters().startPersonalChoosePayoutMethods(context).then((value) {
                    if (value != null && value == true) {
                      /// 更新支付列表
                      _childKey.currentState?.getUserPayList();
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: MSXUIConstants.px_12, vertical: MSXUIConstants.px_4),
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond, // 容器背景色
                    borderRadius: BorderRadius.circular(12), // 圆角半径
                  ),
                  child: Text(
                    context.l10n().otc_add_pay_method_add_text,
                    style: context.font12().copyWith(color: context.cvColors().textFirst),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            // padding:
            //     const EdgeInsets.only(top: 6, left: 16, right: 16, bottom: 6),
            // decoration: BoxDecoration(
            //     color: context.cvColors().mainA10,
            //     borderRadius: BorderRadius.circular(4)),
            child: Text(context.l10n().otc_payment_method_tips,
                style: context.font12().copyWith(color: context.cvColors().textSecond)),
          ),
          const SizedBox(height: 20),
          MSXPayoutMethodsPage(
            key: _childKey,
          ),
        ],
      ),
    );
  }
}
