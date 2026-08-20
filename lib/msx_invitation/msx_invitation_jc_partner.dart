import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_constants/msx_web_url_const.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_PartnerBeginPatternIntroduce.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_partner_apply_fail_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_invitation_main.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_invitation/msx_widget/msx_common_faq_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_partner_apply_dialog.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_partner_bottom_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
import 'package:msx/msx_widgets/msx_alert.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXInvitationJCParterner extends ConsumerStatefulWidget {
  const MSXInvitationJCParterner({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_InvitationJCParterner();
}

class MSX_InvitationJCParterner extends ConsumerState<MSXInvitationJCParterner>
    with WidgetsBindingObserver {
  final _invitationRequest = MSXInvitationRepository();

  late final ScrollController _scrController;

  var isOrigin = false;
  MSXProfileInfo? _userInfo;
  List<MSXChannelApply>? _applyChannel;
  bool _isLogin = MSXUserInfoManager().isLogin();
  bool? isClickable = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(),
      body: Container(
        color: context.cvColors().bgFirst,
        child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
                padding: EdgeInsets.zero,
                controller: _scrController,
                physics: const ClampingScrollPhysics(),
                child: Column(
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 20),
                    _getAppyBeginPartner(),
                    _buildBeginPartner(context),
                    bindBDWidget(),
                    const SizedBox(height: 20),
                    _descList(context),
                    const SizedBox(height: 8),
                    // const PartnerLevel(),
                    const MSXCommonDividerLine(),
                    const SizedBox(height: 20),
                    const MSXPartnerBeginPatternIntroduce(),
                    const SizedBox(height: 8),
                    const MSXCommonDividerLine(),
                    MSXCommonFaqWidget(faqList: _getFQList()),
                    const MSXCommonDividerLine(),
                    (_applyChannel?.isNotEmpty ?? false)
                        ? const SizedBox(
                            height: 0,
                          )
                        : MSXPartnerBottomWidget(
                            isLogin: _isLogin,
                            isPartner: _userInfo?.isPartner ?? false,
                            toPartner: toApplyPartnerByState,
                          )
                  ],
                ))),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Align(
          alignment: Alignment.center,
          child: Text(context.l10n().partner_jc_begain_partner_title,
              style: context
                  .h1()
                  .copyWith(fontSize: 26, color: context.cvColors().textFirst)),
        ),
        const SizedBox(
          height: 4,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: Alignment.center,
            child: Text(context.l10n().partner_jc_begain_partner_desc,
                textAlign: TextAlign.center,
                style: context.h3().copyWith(
                    height: 1.5,
                    fontWeight: MSXUIConstants.fontWeight400,
                    color: context.cvColors().textSecond)),
          ),
        ),
        const SizedBox(
          height: 20,
        ),
        Center(
          child: Image.asset(
            context.asset(
                MsximageAsset.assetPngMsxInvitationPartnerApplyTopLogo),
            width: 234,
            height: 160,
          ),
        ),
      ],
    );
  }

  Widget _getAppyBeginPartner() {
    if ((_applyChannel?.isNotEmpty ?? false)) {
      return InkWell(
        onTap: () => {showApplyInfo(context, _applyChannel)},
        child: Padding(
          padding: const EdgeInsets.only(left: 15, bottom: 8),
          child: Text(
            "${context.l10n().apply_records}>>>",
            //partner_jc_begain_partner_for_auding
            style: context.h4().apply(color: context.cvColors().main),
          ),
        ),
      );
    }
    if (_userInfo?.isPartner ?? false) {
      return const SizedBox(
        height: 0,
      );
    } else {
      Widget begain = _applyChannel?.isEmpty ?? true
          ? const SizedBox(
              width: 0,
              height: 0,
            )
          : InkWell(
              onTap: () => {MSXInvitationUtils.getApplyH5Url()},
              child: Padding(
                padding: const EdgeInsets.only(left: 15),
                child: Text(
                  context.l10n().partner_jc_begain_partner_for_auding,
                  //partner_jc_begain_partner_for_auding
                  style: context.h4().apply(color: context.cvColors().main),
                ),
              ),
            );
      return begain;
    }
  }

  @override
  void initState() {
    super.initState();
    setMethodCallHandler(context);
    if (MSXUserInfoManager().isLogin()) {
      getProfileInfo();
      getApplyInfo();
    } else {
      isClickable = true;
    }
    _scrController = ScrollController();
    _scrController.addListener(() {
      var sliverTop = _scrController.offset > 130;
      if (sliverTop != isOrigin) {
        setState(() {
          isOrigin = sliverTop;
        });
      }
    });
    WidgetsBinding.instance.addObserver(this);
    observerLogin();
  }

  //监听用户登录
  void observerLogin() {
    /// 用户登录状态
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        // 用户登录
        getProfileInfo();
        getApplyInfo();
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.resumed) {
      if (MSXUserInfoManager().isLogin()) {
        getProfileInfo();
        getApplyInfo();
      } else {
        setState(() {
          _isLogin = false;
        });
      }
    }
  }

  void getProfileInfo() async {
    try {
      var info = await _invitationRequest.getProfileInfo();
      setState(() {
        _userInfo = info;
        _isLogin = true;
      });
    } catch (e) {
      logger.e(e.toString());
    }
  }

  void getApplyInfo() async {
    try {
      var apply = await _invitationRequest.getChannelApply();
      isClickable = true;
      setState(() {
        _applyChannel = apply;
      });
    } catch (e) {
      logger.e(e.toString());
    }
  }

  Widget _buildBeginPartner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          InkWell(
              onTap: () {
                showJcAppShareWidget(context);
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: context.cvColors().backgroundThird),
                alignment: Alignment.center,
                child: Center(
                    child: SvgPicture.asset(
                  context.assetNoDark(
                      MsximageAsset.assetSvgMsxInvitationJcPartnerShare),
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().iconFillColor, BlendMode.srcATop),
                )),
              )),
          const SizedBox(width: 10),
          Expanded(child: _buildBeginPartnerButton(context)),
        ],
      ),
    );
  }

  // 是否审核中
  bool get _isApplying {
    bool res = false;
    if ((_applyChannel?.isNotEmpty ?? false)) {
      // title = context.l10n().partner_jc_apply_result;
      if (_applyChannel![0].auditStatus == 0) {
        res = true;
      }
    }
    return res;
  }

  int get _applyState {
    int state = 0;
    if ((_applyChannel?.isNotEmpty ?? false)) {
      return _applyChannel![0].auditStatus ?? 0;
    }
    return state;
  }

  void toPartnerState() {
    if (_applyState == 2) {
      showApplyFailDialog(context, _applyChannel![0].rejectionReason ?? '');
    } else if (_applyState == 0) {
      // showApplyInfo(context, _applyChannel);
      _showApplyingDialog();
    } else {
      XCMToast.warning(context.l10n().partner_jc_apply_service_background_hint);
    }
  }

  Widget _buildBeginPartnerButton(BuildContext context) {
    String title = '';
    bool isPartner = false;
    bool isDirector = false;
    if (!MSXUserInfoManager().isLogin() || _userInfo == null) {
      title = context.l10n().partner_jc_begain_partner_action_title;
    } else if (MSXUserInfoManager().isLogin() && _userInfo != null) {
      isDirector = _userInfo?.isDirector ?? false;
      isPartner = _userInfo?.isPartner ?? false;
      if (isPartner) {
        title = context.l10n().partner_jc_manage_admin;
      } else {
        //审核未通过
        if (_applyState == 2) {
          title = context.l10n().partner_jc_apply_result;
        } else {
          title = context.l10n().partner_jc_begain_partner_action_title;
        }
      }
    }
    if (!isPartner && (_applyChannel?.isNotEmpty ?? false)) {
      if (_applyChannel![0].auditStatus == 0) {
        title = context.l10n().partner_jc_apply_auding;
      }
    }

    Widget button = InkWell(
      onTap: isClickable == true
          ? () {
              toApplyPartnerByState();
            }
          : null,
      child: Container(
        // padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: context.cvColors().main),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
                fontSize: 14,
                color: context.cvColors().textBlack,
                fontWeight: MSXFontWeightXT.medium),
          ),
        ),
      ).intoSizedBox(height: 40),
    );
    return button;
  }

  Widget bindBDWidget() {
    bool bindBD = _userInfo?.bindBD ?? false;
    return Visibility(
      visible: bindBD,
      child: Column(
        children: [
          const SizedBox(height: 16),
          InkWell(
            onTap: () {
              final lang = MSXAppInfoManager().getWebLang();
              final h5Host = MSXLineSwitchManager().h5Host;
              pushToWebView(
                  url: "https://$h5Host/$lang/${MSXWebUrlConst.bdWeb}");
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: context.cvColors().main),
              child: Center(
                child: Text(
                  context.l10n().enter_bd_system,
                  style: TextStyle(
                      fontSize: 14,
                      color: context.cvColors().textWhite,
                      fontWeight: MSXFontWeightXT.medium),
                ),
              ),
            ).intoSizedBox(height: 40),
          ),
        ],
      ),
    );
  }

  void _showApplyingDialog() {
    showBasicDialog(
      context: context,
      content: context.l10n().partner_applying_tips,
      positiveText: context.l10n().i_know,
      customContent: Center(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Image.asset(
              MsximageAsset.assetPngMsxInvitationPartnerDone,
              width: 50,
              height: 50,
              fit: BoxFit.fill,
            ),
            const SizedBox(height: 20),
            Text(
              context.l10n().partner_applying_tips,
              style: context.h4().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: MSXFontWeightXT.mediumCompact),
            ),
          ],
        ),
      ),
    );
  }

  void toApplyPartnerByState() {
    bool isDirector = _userInfo?.isDirector ?? false;
    bool isPartner = _userInfo?.isPartner ?? false;
    //合伙人，不需要判断apply接口申请状态
    // if (isDirector && isPartner) {
    //   XCMToast.warning(context.l10n().partner_jc_apply_service_background_hint);
    //   return;
    // }
    //非自然合伙人
    // if(isDirector){
    //   XCMToast.warning(context.l10n().partner_apply_condition_fail_toast);
    // }else {
    if (isPartner) {
      MSXInvitationUtils.getPartnerAdmin();
      // XCMToast.warning(context.l10n().partner_jc_apply_service_background_hint);
    } else {
      // if (_applyChannel?.isEmpty ?? true) {
      if (_isApplying == false) {
        if (MSXUserInfoManager().isLogin()) {
          if (_applyChannel?.isNotEmpty ?? false) {
            toPartnerState();
          } else {
            MSXInvitationUtils.getApplyH5Url();
          }
        } else {
          pushToLogin();
        }
      } else {
        toPartnerState();
      }
    }
    // }
  }

  Widget _descList(BuildContext context) {
    return Column(
      children: _bulidDescList(context),
    );
  }

  List<Widget> _bulidDescList(BuildContext context) {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    List<String> images = [
      isDark
          ? MsximageAsset.assetPngMsxInvitationJcPartnerGetPayDark
          : MsximageAsset.assetPngMsxInvitationJcPartnerGetPay,
      isDark
          ? MsximageAsset.assetPngMsxInvitationJcPartnerUsdtDark
          : MsximageAsset.assetPngMsxInvitationJcPartnerUsdt,
      isDark
          ? MsximageAsset.assetPngMsxInvitationJcPartnerAlwaysGetDark
          : MsximageAsset.assetPngMsxInvitationJcPartnerAlwaysGet
    ];
    List<String> titles = [
      context.l10n().partner_jc_plan_title_one,
      context.l10n().partner_jc_plan_title_two,
      context.l10n().partner_jc_plan_title_three
    ];
    List<Widget> list = [];

    for (int i = 0; i < images.length; i++) {
      String image = images[i];
      String text = titles[i];
      list.add(_buildDescListItem(i, image, text));
    }
    return list;
  }

  Widget _buildDescListItem(int index, String image, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, bottom: 12),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8), // 圆角半径
          border:
              Border.all(color: context.cvColors().buttonBorder, width: 0.5),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 10,
            ),
            Image.asset(
              image,
              width: 24,
              height: 24,
            ),
            const SizedBox(
              width: 12,
            ),
            Expanded(
                child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: index == 0
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          text,
                          textAlign: TextAlign.left,
                          style: context.h3().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: MSXUIConstants.fontWeight500),
                        ),
                        SizedBox(
                          height: 4,
                        ),
                        Text(
                          context.l10n().partner_jc_plan_title_one_des,
                          textAlign: TextAlign.left,
                          style: context.h4().copyWith(
                              color: context.cvColors().textThird,
                              fontWeight: MSXUIConstants.fontWeight500),
                        )
                      ],
                    )
                  : Text(
                      text,
                      textAlign: TextAlign.left,
                      style: context.h3().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: MSXUIConstants.fontWeight500),
                    ),
            ))
          ],
        ),
      ),
    );
  }

  List<MSXBodyWidgetBean> _getFQList() {
    List<MSXBodyWidgetBean> widgetList = [
      MSXBodyWidgetBean(
          title: context.l10n().partner_jc_faq_title_one,
          content: context.l10n().partner_jc_faq_desc_one),
      MSXBodyWidgetBean(
          title: context.l10n().partner_jc_faq_title_two,
          content: context.l10n().partner_jc_faq_desc_two),
      MSXBodyWidgetBean(
          title: context.l10n().partner_jc_faq_title_three,
          content: context.l10n().partner_jc_faq_desc_three),
      MSXBodyWidgetBean(
          title: context.l10n().partner_jc_faq_title_four,
          content: context.l10n().partner_jc_faq_desc_four),
      MSXBodyWidgetBean(
          title: context.l10n().partner_jc_faq_title_five,
          content: context.l10n().partner_jc_faq_desc_five)
    ];
    return widgetList;
  }
}
