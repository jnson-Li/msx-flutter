import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_apis/msx_welfare_center/msx_welfare_center_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_text_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_user_center_unlogin_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_manager/msx_user_vip_info_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/msx_common/msx_cache/msx_local_data_store_strategy.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_widget/msx_red_packet_take_result_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_cexpay_qr_parse_tool.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_user_center/msx_data/msx_user_center_prefs.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_user_center/msx_user_center_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_user_center/msx_about_jc_page.dart';
import 'package:msx/main.dart';

/// 个人中心页面
class MSXPersonalCenterPage extends ConsumerStatefulWidget {
  const MSXPersonalCenterPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXPersonalCenterPageState();
}

enum MSXUserCenterRowType {
  //JU合伙人 2号所暂时去掉
  jc_partner,
  // 安全中心
  safe_center,
  // 分享应用
  share_app,
  // 帮助中心
  help_center,
  //快捷买币
  c2c,
  // 冲币
  coin_deposit,
  // 提币
  coin_withdraw,
  //现货交易
  spot_trade,
  //合约交易
  future_trade,
  // 链上交易
  onChain_trade,
  //pre-IPO
  pre_ipo,
  // 通用组件展示（开发预览入口）
  widget_showcase;

  String getTitle(BuildContext context) {
    switch (this) {
      case MSXUserCenterRowType.jc_partner:
        return context.l10n().ju_partner;
      case MSXUserCenterRowType.safe_center:
        return context.l10n().security_center;
      case MSXUserCenterRowType.share_app:
        return context.l10n().center_share_app;
      case MSXUserCenterRowType.help_center:
        return context.l10n().jc_help_center;

      case MSXUserCenterRowType.c2c:
        return context.l10n().quick_buy_coin;
      case MSXUserCenterRowType.coin_deposit:
        return context.l10n().user_center_coin_deposit;
      case MSXUserCenterRowType.coin_withdraw:
        return context.l10n().user_center_coin_withdraw;
      case MSXUserCenterRowType.spot_trade:
        return context.l10n().user_center_spot_trade;
      case MSXUserCenterRowType.future_trade:
        return context.l10n().user_center_future_trade;
      case MSXUserCenterRowType.onChain_trade:
        return context.l10n().user_center_onChain_trade;
      case MSXUserCenterRowType.pre_ipo:
        return 'Pre IPO';
      // 开发预览入口，不对外发布，沿用测试中心的硬编码文案方式，不进本地化资源
      case MSXUserCenterRowType.widget_showcase:
        return '组件展示';
    }
  }

  String getIconPath(BuildContext context) {
    switch (this) {
      case MSXUserCenterRowType.jc_partner:
        return MsximageAsset.assetSvgMsxCvUserPartner;
      case MSXUserCenterRowType.safe_center:
        return MsximageAsset.assetSvgMsxUserSafeCenter;
      case MSXUserCenterRowType.share_app:
        return MsximageAsset.assetSvgMsxUserShareApp;
      case MSXUserCenterRowType.help_center:
        return MsximageAsset.assetSvgMsxUserHelpCenter;

      case MSXUserCenterRowType.c2c:
        return MsximageAsset.assetSvgMsxUserCtoc;
      case MSXUserCenterRowType.coin_deposit:
        return MsximageAsset.assetSvgMsxUserCoinDeposit;
      case MSXUserCenterRowType.coin_withdraw:
        return MsximageAsset.assetSvgMsxUserCoinWithdraw;
      case MSXUserCenterRowType.spot_trade:
        return MsximageAsset.assetSvgMsxUserSpotTrade;
      case MSXUserCenterRowType.future_trade:
        return MsximageAsset.assetSvgMsxUserFutureTrade;
      case MSXUserCenterRowType.onChain_trade:
      case MSXUserCenterRowType.pre_ipo:
      // 复用链上交易图标，仅作为开发预览入口的占位图标
      case MSXUserCenterRowType.widget_showcase:
        return MsximageAsset.assetSvgMsxUserOnchainTrade;
    }
  }
}

class MSXPersonalCenterPageState extends ConsumerState<MSXPersonalCenterPage>
    with LifecycleAware, LifecycleMixin {
  // 网络请求
  final _repository = MSXHomeRepository();
  final _welfareRepository = MSXWelfareCenterRepository();

  // 待使用卡券数量
  int _activeCouponCount = 0;

  var generalList = [
    // MSXUserCenterRowType.c2c,
    MSXUserCenterRowType.coin_deposit,
    MSXUserCenterRowType.coin_withdraw,
    MSXUserCenterRowType.spot_trade,
    MSXUserCenterRowType.future_trade,
    // MSXUserCenterRowType.onChain_trade,
  ];
  var supportList = [
    // 无合伙人功能，暂时去掉入口
    MSXUserCenterRowType.jc_partner,
    MSXUserCenterRowType.safe_center,
    MSXUserCenterRowType.share_app,
    MSXUserCenterRowType.help_center,
    MSXUserCenterRowType.pre_ipo,
    // 开发预览入口，排在基础工具第二行第一个
    MSXUserCenterRowType.widget_showcase,
  ];
  final unLoginList = [
    // 无合伙人功能，暂时去掉入口
    MSXUserCenterRowType.jc_partner,
    MSXUserCenterRowType.spot_trade,
    MSXUserCenterRowType.future_trade,
    MSXUserCenterRowType.help_center,
  ];

  bool isShowUpgradeRed = false; //小红点
  String? bottomVersionTip;

  @override
  void initState() {
    super.initState();
    eventBus.on<MSXUserInfoUpdateEvent>().listen((event) {
      if (event.accessToken != null) {
        _getUserInfo(accessToken: event.accessToken);
      }
    });
    MSXEventsTrackUtil.track(MSXCommonEvent.pageEnter.name,
        properties: {MSXCommonEvent.pageId.name: 'my_account'});
    _fetchCouponCount();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _getUserInfo(accessToken: MSXUserInfoManager().getUserInfo()?.token);
      if (MSXUserInfoManager().isLogin()) {
        _fetchCouponCount();
      }
      _checkVersion();
    }
  }

  /// 获取待使用卡券数量
  void _fetchCouponCount() {
    if (!MSXUserInfoManager().isLogin()) {
      setState(() {
        _activeCouponCount = 0;
      });
      return;
    }

    _welfareRepository.welfareUserCouponCount().then((value) {
      if (!mounted) return;

      // 查找状态为 ACTIVE 的卡券数量
      int activeCount = 0;
      if (value != null) {
        for (var item in value) {
          if (item.userCouponStatusEnum ==
              MSXWelfareCenterCouponStatus.active) {
            activeCount = item.couponCount ?? 0;
            break;
          }
        }
      }

      setState(() {
        _activeCouponCount = activeCount;
      });
    }).onError((error, stackTrace) {
      // 错误时不影响显示，保持为0
      if (mounted) {
        setState(() {
          _activeCouponCount = 0;
        });
      }
    });
  }

  Future<void> _getUserInfo({String? accessToken}) async {
    if (accessToken != null) {
      await MSXUserInfoManager().getUserInfoFromApi(token: accessToken);
      await MSXUserVipInfoManager().fetchUserVipInfo();
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _checkVersion() async {
    // PackageInfo packageInfo = await PackageInfo.fromPlatform();
    // currentVersion = 'V${packageInfo.version}';
    MSXUserCenterRepository().getAppVersion().then((value) {
      setState(() {
        // currentVersion = 'V${MSXAppInfoManager().appInfo?.versionName}';
        int versionCode =
            (MSXAppInfoManager().appInfo?.versionCode ?? "0").toInt();
        isShowUpgradeRed = (value?.build ?? 0) > versionCode;
        if (isShowUpgradeRed) {
          bottomVersionTip = context.l10n().new_version_tip;
        } else {
          /// 最新版本：直接显示版本号
          bottomVersionTip = 'V${MSXAppInfoManager().appInfo?.versionName}';
        }
      });
    }).onError((error, stackTrace) {
      /// 接口异常时也显示版本号
      bottomVersionTip = 'V${MSXAppInfoManager().appInfo?.versionName}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(
          title: '  ',
          actions: [
            InkWell(
                onTap: () {
                  _onScan();
                  MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                      properties: {
                        MSXCommonEvent.pageId.name: 'my_account',
                        MSXCommonEvent.objId.name: 'scanQRcode',
                      });
                },
                child: Visibility(
                  visible: MSXUserInfoManager().isLogin(),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SvgPicture.asset(MsximageAsset.assetSvgMsxUserScan,
                        width: 20,
                        height: 20,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst, BlendMode.srcATop)),
                  ),
                )),
            InkWell(
              onTap: () {
                context.push(MSXRouterManifest.preferenceSetting);
                MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                    properties: {
                      MSXCommonEvent.pageId.name: 'my_account',
                      MSXCommonEvent.objId.name: 'settings',
                    });
              },
              child: SvgPicture.asset(
                MsximageAsset.assetSvgMsxUserSettings,
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcATop),
              ),
            ),
          ],
        ),
        body: Stack(children: [
          Positioned.fill(
            bottom: 68,
            child: SingleChildScrollView(child: _body()),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildAboutUs(context),
          ),
        ]));
  }

  Widget _body() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MSXUserInfoManager().isLogin()
            ? _userInfoWidget()
            : MSXUserCenterUnloginWidget(
                onLogin: () {
                  pushToLogin();
                  MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                      properties: {
                        MSXCommonEvent.pageId.name: 'my_account',
                        MSXCommonEvent.objId.name: 'guided_tasts_signup',
                        MSXCommonEvent.buttonName.name: 'LogIn',
                      });
                },
                onRegister: () {
                  pushToRegister();
                  MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                      properties: {
                        MSXCommonEvent.pageId.name: 'my_account',
                        MSXCommonEvent.objId.name: 'guided_tasts_signup',
                        MSXCommonEvent.buttonName.name: 'SignUp',
                      });
                },
              ),
        _enhanceSecurityTipWidget(),
        SizedBox(height: MSXUserInfoManager().isLogin() ? 24 : 0),
        MSXCommonDividerLine(color: context.cvColors().borderSubtle),
        _headerWidget(),
        _buildSectionTitle(context.l10n().user_center_general_features),
        MSXUserInfoManager().isLogin()
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _generaListWidget(),
                  const SizedBox(height: MSXUIConstants.px_8),
                  _buildSectionTitle(context.l10n().user_center_support_tools),
                  _supportListWidget(),
                  const SizedBox(height: MSXUIConstants.px_20),
                ],
              )
            : _unloginListWidget()
      ],
    );
  }

  /// 福利中心和邀请好友
  Widget _headerWidget() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // _buildHeadItem(context.l10n().welfare_center_title,
            //     MsximageAsset.assetSvgMsxCvRewardsCenter, () {
            //   if (MSXUserInfoManager().isLogin() == false) {
            //     pushToLogin();
            //     return;
            //   }
            //   _onTapWealCenter();
            //   MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
            //       properties: {
            //         MSXCommonEvent.pageId.name: 'my_account',
            //         MSXCommonEvent.objId.name: 'rewards_hub_entrance',
            //       });
            // }),
            // const SizedBox(width: 15),
            Expanded(
              child: InkWell(
                onTap: _onTapInvitation,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: context.cvColors().bgSecond,
                  ),
                  padding: const EdgeInsets.only(top: 5, bottom: 5),
                  child: Row(
                    children: [
                      Expanded(
                          child: Row(children: [
                        Text(context.l10n().invitation_friend,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.cvColors().textFirst.s15W500),
                      ]).marginOnly(left: MSXUIConstants.px_16)),
                      const SizedBox(width: 18),
                      Image.asset(
                        context.asset(
                          MsximageAsset.assetPngMsxCvInviteFriend,
                          noDark: true,
                        ),
                        width: 50,
                        height: 50,
                      ),
                    ],
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildHeadItem(
      String title, String imagePath, GestureTapCallback? onTap) {
    return Expanded(
        child: InkWell(
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: context.cvColors().bgSecond),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                      child: Row(children: [
                    Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.cvColors().textFirst.s15W500),
                  ]).marginOnly(left: MSXUIConstants.px_16)),
                  const SizedBox(width: 18),
                  SvgPicture.asset(
                    context.asset(imagePath),
                    width: 66,
                    height: 66,
                  ),
                ],
              ),
            )));
  }

  /// 用户信息
  Widget _userInfoWidget() {
    String userName = MSXUserInfoManager().getUserInfo()?.nickName ?? '';
    return Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
        child: Row(
          children: [
            Stack(
              children: [
                Visibility(
                  visible:
                      MSXUserInfoManager().getUserInfo()?.headImgUrl != null,
                  child: MSXUserHeadWidget(
                    imageUrl: MSXUserInfoManager().getUserInfo()?.headImgUrl,
                    placeholder: SvgPicture.asset(context
                        .asset(MsximageAsset.assetSvgMsxUserHeadDefault)),
                    size: 56,
                  ),
                ),
                Visibility(
                  visible:
                      MSXUserInfoManager().getUserInfo()?.headImgUrl == null,
                  child: SizedBox(
                    width: MSXUIConstants.px_56,
                    height: MSXUIConstants.px_56,
                    child: SvgPicture.asset(context
                        .asset(MsximageAsset.assetSvgMsxUserHeadDefault)),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: () {
                  if (MSXUserInfoManager().isLogin()) {
                    MSXUserCenterRouters.toAccountInfoPage(context,
                        showLoginOutBtn: true);
                    MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                        properties: {
                          MSXCommonEvent.pageId.name: 'my_account',
                          MSXCommonEvent.objId.name: 'user_center_entrance',
                        });
                  } else {
                    MSXLoginRouters.startLoginPage(context);
                  }
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 45),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        MSXUserInfoManager().isLogin()
                            ? '${context.l10n().user_center_hi},$userName'
                            : context.l10n().home_login_regiser,
                        style: context.cvColors().textFirst.s18W500,
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () {
                          MSXUserInfoManager()
                              .getUserInfo()
                              ?.getUID()
                              ?.let((self) {
                            Clipboard.setData(ClipboardData(text: self));
                            XCMToast.success(context.l10n().copy_success);
                          });
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                                "UID:${MSXUserInfoManager().getUserInfo()?.getUID()}",
                                style: context.cvColors().textSecond.s14W400),
                            Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: SvgPicture.asset(
                                  context.assetNoDark(
                                      MsximageAsset.assetSvgMsxUserCopyIcon),
                                  width: 16,
                                  height: 16,
                                  colorFilter: ColorFilter.mode(
                                    context.cvColors().textSecond,
                                    BlendMode.srcATop,
                                  )),
                            ),
                          ],
                        ),
                      ),
                      Visibility(
                          visible: MSXUserInfoManager().isLogin(),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.start,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _buildAuthStatusBadge(context),
                                // const SizedBox(width: 8),
                                IntrinsicWidth(
                                  child: Container(
                                    constraints:
                                        const BoxConstraints(minWidth: 40),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6),
                                    height: 24,
                                    decoration: BoxDecoration(
                                        border: Border.all(
                                            width: 0.5,
                                            color:
                                                getSecurityLevelColor(context)),
                                        borderRadius: BorderRadius.circular(4)),
                                    alignment: Alignment.center,
                                    child: buildSecurityLevelText(context,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        isLabel: true),
                                  ),
                                ),
                                // const SizedBox(width: 8),
                                // VIP 图标（已隐藏）
                                // InkWell(
                                //     onTap: () {
                                //       pushToRateDiscount();
                                //       MSXEventsTrackUtil.track(
                                //           MSXCommonEvent.clkEvent.name,
                                //           properties: {
                                //             MSXCommonEvent.pageId.name:
                                //                 'my_account',
                                //             MSXCommonEvent.objId.name:
                                //                 'vip_entrance',
                                //           });
                                //     },
                                //     child: MSXVipIconWidget(MSXUserInfoManager()
                                //             .getUserInfo()
                                //             ?.realUserVipLevel ??
                                //         0))
                              ],
                            ),
                          ))
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            MSXUserInfoManager().isLogin()
                ? InkWell(
                    onTap: () {
                      MSXUserCenterRouters.toAccountInfoPage(context,
                          showLoginOutBtn: true);
                    },
                    child: SvgPicture.asset(
                      context
                          .assetNoDark(MsximageAsset.assetSvgMsxUserArrowRight),
                      width: 20,
                      height: 20,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textSecond, BlendMode.srcATop),
                    ),
                  )
                : Container(),
          ],
        ));
  }

  /// 构建身份认证状态标签
  Widget _buildAuthStatusBadge(BuildContext context) {
    final isVerified =
        MSXUserInfoManager().getUserInfo()?.realName?.isNotEmpty == true;
    final statusText = isVerified
        ? context.l10n().center_certified
        : context.l10n().user_center_noverified;
    final statusColor =
        isVerified ? context.cvColors().green : context.cvColors().textThird;
    final bgColor =
        isVerified ? context.cvColors().greenA10 : context.cvColors().bgSecond;
    final iconPath = isVerified
        ? MsximageAsset.assetSvgMsxIdentityAuthenticationBadgeVerified
        : MsximageAsset.assetSvgMsxIdentityAuthenticationBadgeUnverified;

    return IntrinsicWidth(
      child: Container(
        constraints: const BoxConstraints(minWidth: 40),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        height: 24,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(4),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              context.assetNoDark(iconPath),
              width: 12,
              height: 12,
            ),
            const SizedBox(width: 2),
            Text(
              statusText,
              style: statusColor.s12W400,
            ),
          ],
        ),
      ),
    );
  }

  /// 提升安全等级
  Widget _enhanceSecurityTipWidget() {
    int securityLevel =
        MSXUserInfoManager().getUserInfo()?.securityLevel() ?? 0;
    return StatefulBuilder(
      builder: (context, setState) {
        return FutureBuilder<bool>(
          future: MSXUserCenterPrefs.getSecurityTipVisible(),
          builder: (context, snapshot) {
            // 如果数据还未加载完成或者用户设置为显示提示，则显示提示
            bool isVisible = snapshot.data ?? true;

            return Visibility(
              visible: MSXUserInfoManager().isLogin() &&
                  securityLevel < 4 &&
                  isVisible,
              child: InkWell(
                onTap: () {
                  MSXUserCenterRouters.toAccountInfoPage(context, pageIndex: 1);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.only(top: 16, left: 16, right: 16),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                              context.l10n().user_center_enhance_security_level,
                              style: context.cvColors().textFirst.s14W600),
                          const SizedBox(width: 4),
                          buildSecurityLevelText(context,
                              fontSize: 14, fontWeight: FontWeight.w600),
                          const Spacer(),
                          InkWell(
                            onTap: () {
                              // 保存状态，设置为不显示
                              MSXUserCenterPrefs.setSecurityTipVisible(
                                  isVisible: false);
                              // 更新UI
                              setState(() {});
                            },
                            child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxUserSecurityClose,
                                width: 20,
                                height: 20,
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textThird,
                                    BlendMode.srcATop)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                          context.l10n().user_center_enhance_security_level_tip,
                          style: context.cvColors().textSecond.s12W400),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildListWidget(List<MSXUserCenterRowType> list) {
    const crossAxisCount = 4;

    // 将列表按4个一组分组
    List<List<MSXUserCenterRowType>> rows = [];
    for (int i = 0; i < list.length; i += crossAxisCount) {
      rows.add(list.sublist(i,
          i + crossAxisCount > list.length ? list.length : i + crossAxisCount));
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Column(
        children: rows.asMap().entries.map((entry) {
          int rowIndex = entry.key;
          List<MSXUserCenterRowType> row = entry.value;

          return Container(
            margin: const EdgeInsets.only(bottom: 16, left: 8, right: 8),
            child: IntrinsicHeight(
              // 所有item高度一致
              child: Row(
                children: [
                  ...row.map((type) {
                    final iconPath = type.getIconPath(context);
                    final title = type.getTitle(context);
                    final isFutureTrade =
                        type == MSXUserCenterRowType.future_trade;

                    return Expanded(
                      child: InkWell(
                        onTap: () {
                          _onTapListRow(type: type);
                        },
                        child: _rowWidget(context,
                            iconPath: iconPath,
                            title: title,
                            isFutureTrade: isFutureTrade),
                      ),
                    );
                  }).toList(),
                  // 填充空白
                  ...List.generate(crossAxisCount - row.length,
                      (index) => Expanded(child: Container())),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _rowWidget(
    BuildContext context, {
    required String iconPath,
    required String title,
    bool isFutureTrade = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(left: 8, right: 8),
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              SvgPicture.asset(
                context.asset(iconPath),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
              // 合约交易入口红点
              if (isFutureTrade)
                Obx(() {
                  // 检查服务是否已注册
                  if (!Get.isRegistered<MSXFutureCouponBadgeService>()) {
                    return const SizedBox.shrink();
                  }

                  final service = Get.find<MSXFutureCouponBadgeService>();
                  // 监听响应式变量，和首页气泡相同的逻辑
                  final badgeData = service.badgeData.value;
                  final availableCoupons = service.availableCoupons;

                  // 使用和首页气泡相同的逻辑判断是否显示红点
                  if (!service.hasBadge || !service.shouldShowTipRx.value) {
                    return const SizedBox.shrink();
                  }

                  return Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 1.5,
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: context.cvColors().textFirst.s12W400,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          )
        ],
      ),
    );
  }

  Widget _unloginListWidget() {
    List<MSXUserCenterRowType> list = List.from(unLoginList);
    if (Global.channelConfigModel?.appConfig?.showFutures != true) {
      list.remove(MSXUserCenterRowType.future_trade);
    }
    return _buildListWidget(list);
  }

  Widget _generaListWidget() {
    List<MSXUserCenterRowType> list = List.from(generalList);
    if (Global.channelConfigModel?.appConfig?.showFutures != true) {
      list.remove(MSXUserCenterRowType.future_trade);
    }
    return _buildListWidget(list);
  }

  Widget _supportListWidget() {
    List<MSXUserCenterRowType> list = List.from(supportList);
    // 开发预览入口仅在 debug 模式展示，release 隐藏
    if (!kDebugMode) {
      list.remove(MSXUserCenterRowType.widget_showcase);
    }
    if (!MSXUserInfoManager().isLogin()) {
      list.remove(MSXUserCenterRowType.safe_center);
    }
    return _buildListWidget(list);
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      margin: const EdgeInsets.only(left: 16),
      child: Text(title, style: context.cvColors().textFirst.s16W600),
    );
  }

  Widget _buildAboutUs(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MSXAboutJCPage()),
        );
      },
      child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(
                      color: context.cvColors().borderSubtle, width: 0.5))),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsTips,
                      noDark: true),
                  width: MSXUIConstants.px_18,
                  height: MSXUIConstants.px_18,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcATop)),
              const SizedBox(width: 6),
              Text(
                context.l10n().about_us,
                style: context.cvColors().textFirst.s15W400,
              ),

              const SizedBox(width: 26),
              //右边
              Flexible(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // 红点
                    if (isShowUpgradeRed)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: context.cvColors().textError,
                          shape: BoxShape.circle,
                        ),
                      ),
                    // 文字
                    Flexible(
                      child: Text(
                        bottomVersionTip ?? "",
                        style: isShowUpgradeRed
                            ? context
                                .cvColors()
                                .textFirst
                                .s14W400
                                .copyWith(height: 18 / 14)
                            : context
                                .cvColors()
                                .textSecond
                                .s14W400
                                .copyWith(height: 18 / 14),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(width: 6),
                    SvgPicture.asset(
                        context.assetNoDark(
                            MsximageAsset.assetSvgMsxUserArrowRight),
                        width: MSXUIConstants.px_15,
                        height: MSXUIConstants.px_15,
                        colorFilter: ColorFilter.mode(
                            isShowUpgradeRed
                                ? context.cvColors().textFirst
                                : context.cvColors().textSecond,
                            BlendMode.srcATop))
                  ],
                ),
              ),
            ],
          )).marginOnly(bottom: 20),
    );
  }
}

extension on MSXPersonalCenterPageState {
  /// 扫码
  void _onScan() {
    context.push(MSXRouterManifest.scanQrPage).then((value) async {
      if (value is String) {
        if (value.contains('qrLogin')) {
          /// 扫码登录
          _onQrLogin(value: value);
        } else if (value.contains('activity/red-packet')) {
          /// 扫码领红包
          _onTakeRedPacket(value: value);
        } else if (value.contains('&&tokenLogin:')) {
          /// 测试使用进行手机端多设备登录
          _onMultiDeviceLogin(value: value);
        } else if (value.contains("accounts/register") &&
            MSXUserInfoManager().isLogin() == false) {
          /// kol链接邀请码, 仅未登录时处理
          final inviteCode = Uri.parse(value).queryParameters['ref'] ?? "";
          if (inviteCode.isEmpty) {
            return;
          }
          // 缓存邀请码，默认保存7天, 然后打开注册页面
          MSXLocalDataStoreStrategy.setString(
            MSXNativeEventNames.EVENT_APPLINKS_INVITE_CODE,
            inviteCode,
            const Duration(seconds: 7 * 24 * 3600),
          ).then((value) => pushToRegister());
        } else if (MSXPayQRParseTool.isPayQR(value)) {
          /// support jupay qrcode go jupay service
          if (!MSXUserInfoManager().isLogin()) {
            pushToLogin();
            return;
          }
          String encoded = base64Encode(utf8.encode(value));
          context.push('${MSXRouterManifest.juPayHome}?qrcode=$encoded');
        } else {
          /// 一般路由
          pushTo(context, uri: value);
        }
      }
    }).onError((error, stackTrace) {
      // do somthing
    });
  }

  /// 点击在线客服
  void _onTapLineHelp() {
    pushToHelp();
  }

  void _onTapWealCenter() {
    String wealCenterUrl =
        MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUrl);
    pushToWebView(
        url: wealCenterUrl, title: context.l10n().welfare_center_title);
  }

  void _onTapPreIPO() {
    String preIPOUrl =
        MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.preIPOUrl);
    pushToWebView(
        url: preIPOUrl, title: "Pre IPO");
  }

  void _onTapInvitation() {
    context.push(MSXRouterManifest.invitationCommissionPath);   
  }

  /// 扫码登录
  void _onQrLogin({required String value}) {
    if (!MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    }
    final qrKey = value.split('&');
    String? firstQrKey;
    if (qrKey.isNotEmpty) {
      firstQrKey = qrKey[0];
    }
    if (firstQrKey.isNotNullOrEmpty == true) {
      _repository.authorizeQrLoginPrivateKey(qrKey: firstQrKey!).then((value) {
        if (value != null) {
          _qrLogin(value: value);
        }
      }).onError((error, stackTrace) {
        context.push(MSXRouterManifest.qrLoginPage(isSuccess: false));
      });
    }
  }

  void _qrLogin({required MSXQrLoginPrivateKey value}) async {
    final qrKey = value.qrKey;
    final privateKey = value.privateKey;
    if (qrKey != null && privateKey != null) {
      //优化体验改造
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      try {
        MSXLoading.show();
        final sign = await sha1Encrypt(
          text: 'timestamp=$timestamp&qrKey=$qrKey',
          key: privateKey,
        );

        final loginResult = await _repository.qrLogin(
          qrKey: qrKey,
          sign: sign,
          scanStatus: '1',
          timestamp: timestamp,
        );

        MSXLoading.dismiss();

        if (context.mounted) {
          if (loginResult != null) {
            context.push(MSXRouterManifest.qrLoginPage(
              isSuccess: true,
              qrKey: qrKey,
              privateKey: privateKey,
              clientIp: loginResult.clientIp,
              clientIpAddr: loginResult.clientIpAddr,
              clientDeviceName: loginResult.clientDeviceName,
            ));
          } else {
            XCMToast.error("service error");
          }
        }
      } catch (e) {
        MSXLoading.dismiss();
        context.push(MSXRouterManifest.qrLoginPage(isSuccess: false));
      }

      //原逻辑
      // sha1Encrypt(text: 'timestamp=$timestamp&qrKey=$qrKey', key: privateKey)
      //     .then((sign) {
      //   _repository
      //       .qrLogin(
      //           qrKey: qrKey, sign: sign, scanStatus: '1', timestamp: timestamp)
      //       .then((value) {
      //     context.push(MSXRouterManifest.qrLoginPage(
      //       isSuccess: true,
      //       qrKey: qrKey,
      //       privateKey: privateKey,
      //       clientIp: value?.clientIp,
      //       clientIpAddr: value?.clientIpAddr,
      //       clientDeviceName: value?.clientDeviceName,
      //     ));
      //   }).onError((error, stackTrace) {
      //     // do somthing
      //   });
      // }).onError((error, stackTrace) {
      //   context.push(MSXRouterManifest.qrLoginPage(isSuccess: false));
      // });
    }
  }

  /// 扫码领红包
  void _onTakeRedPacket({required String value}) {
    if (!MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    }
    Uri url = Uri.parse(value);
    final redPacketId = url.queryParameters['redPacketId']?.trim();
    if (redPacketId != null) {
      _repository.takeRedPacket(redPacketId: redPacketId).then((value) {
        final takeAmount = value?.takeAmount;
        final currencyId = value?.currencyId;
        if (takeAmount != null && currencyId != null) {
          MSXSpotApiRepository()
              .getSpotCoinBy(coinId: currencyId)
              .then((value) {
            final currency = value?.currency?.toUpperCase();
            final amountString = takeAmount.toDecimalString(
                scale: value?.maxPrecision ??
                    MSXSpotApiRepository().defaultCoinPrecision);
            showJuBitRedPacketTakeResultDialog(
              context,
              state: MSXRedPacketTakeResultState.success,
              amount: '$amountString $currency',
              onFinanceDetail: () {
                pushToFinance(index: 'spot');
              },
            );
          });
        }
      }).onError((error, stackTrace) {
        if (error is MSXJCBizError) {
          switch (error.mc) {
            case 'RED_PACKET_TAKE_LIMIT': // 该红包仅限新用户领取
              showJuBitRedPacketTakeResultDialog(context,
                  state: MSXRedPacketTakeResultState.limit,
                  failureReason: value);
              break;
            case 'RED_PACKET_QTY_LIMIT': // 很遗憾！红包已领完
              showJuBitRedPacketTakeResultDialog(context,
                  state: MSXRedPacketTakeResultState.empty,
                  failureReason: value);
              break;
            case 'RED_PACKET_TIME_OUT': // 该红包已过期
              showJuBitRedPacketTakeResultDialog(context,
                  state: MSXRedPacketTakeResultState.expire,
                  failureReason: value);
              break;
            case 'RED_PACKET_TOKEN': // 您已领取过该红包
              showJuBitRedPacketTakeResultDialog(context,
                  state: MSXRedPacketTakeResultState.repeat,
                  failureReason: value);
              break;
            default:
              showJuBitRedPacketTakeResultDialog(context,
                  state: MSXRedPacketTakeResultState.unknow,
                  failureReason: value);
              break;
          }
        }
      });
    }
  }

  /// 多设备登录
  void _onMultiDeviceLogin({required String value}) {
    /// 设置flutter端token
    var token = value.replaceAll("&&tokenLogin:", "");
    MSXRequest().userInfo = MSXUserInfoModel(token: token);
    MSXUserInfoManager().getUserInfoFromApi(token: token).then((value) {
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      eventBus.fire(MSXUserInfoUpdateEvent(accessToken: value?.token));
      MSXHostAppRepository()
          .hostAppInfoApi
          .sendNotification(MSXNativeEventNames.LOGIN, {
        'token': MSXUserInfoManager().getUserInfo()?.token ?? "",
      });
    });
  }

  /// 点击列表行
  void _onTapListRow({
    required MSXUserCenterRowType type,
  }) {
    MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name, properties: {
      MSXCommonEvent.pageId.name: 'my_account',
      MSXCommonEvent.objId.name:
          generalList.contains(type) ? 'general_features' : 'support_tools',
      MSXCommonEvent.objText.name: type.getTitle(context),
    });
    switch (type) {
      case MSXUserCenterRowType.jc_partner:
        context.push(MSXRouterManifest.jcPlanPath);
        break;
      case MSXUserCenterRowType.safe_center:
        MSXUserCenterRouters.toAccountInfoPage(context, pageIndex: 1);
        break;
      case MSXUserCenterRowType.share_app:
        showJcAppShareWidget(context);
        break;
      case MSXUserCenterRowType.help_center:
        pushToHelpCenter();
        break;
      case MSXUserCenterRowType.c2c:
        pushThirdParty(context);
        break;
      case MSXUserCenterRowType.coin_deposit:
        pushToDeposit();
        break;
      case MSXUserCenterRowType.coin_withdraw:
        pushToWithDraw();
        break;
      case MSXUserCenterRowType.spot_trade:
        pushToSpotTrade();
        break;
      case MSXUserCenterRowType.future_trade:
        pushToFuturesUsdMTrade();
        break;
      case MSXUserCenterRowType.pre_ipo:
        _onTapPreIPO();
        break;
      case MSXUserCenterRowType.onChain_trade:
        pushToOnChainTrade();
        break;
      case MSXUserCenterRowType.widget_showcase:
        context.push(MSXRouterManifest.widgetShowcasePath);
        break;
    }
  }
}
