import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_constants/msx_web_url_const.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_PartnerBeginPatternIntroduce.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_partner_apply_fail_dialog.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_invitation_main.dart';
import 'package:msx/msx_invitation/msx_invitation_routers.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_feature.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_widget/msx_common_faq_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_partner_apply_dialog.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_profile_request_guard.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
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
  List<MSXShareConfigItem>? _shareConfigs;
  bool? isClickable = false;

  // 登录状态订阅：页面销毁时取消，避免重复进入页面后累积多个监听
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;

  // 用户信息、申请记录请求守卫：退出登录或重复请求时丢弃旧结果，防止回写到当前状态
  final _profileRequestGuard = MSXInvitationProfileRequestGuard();
  final _applyRequestGuard = MSXInvitationProfileRequestGuard();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
          title: context.l10n().partner_jc_begain_partner_action_title),
      body: Container(
        color: context.cvColors().bgFirst,
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.zero,
                controller: _scrController,
                physics: const ClampingScrollPhysics(),
                child: Column(
                  children: [
                    _buildHeader(),
                    _buildApplyRecordWidget(),

                    /// 去掉
                    // bindBDWidget(),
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
                    // (_applyChannel?.isNotEmpty ?? false)
                    //     ? const SizedBox(
                    //         height: 0,
                    //       )
                    //     : MSXPartnerBottomWidget(
                    //         isLogin: _isLogin,
                    //         isPartner: _userInfo?.isPartner ?? false,
                    //         toPartner: toApplyPartnerByState,
                    //       )
                  ],
                ),
              ),
            ),
            _buildBottomWidget(context),
            const SizedBox(height: 20),
          ]),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const SizedBox(
          height: 36,
        ),
        Center(
          child: Image.asset(
            context
                .asset(MsximageAsset.assetPngMsxInvitationPartnerApplyTopLogo),
            width: 188,
            height: 184,
          ),
        ),
        const SizedBox(
          height: 24,
        ),
        Align(
          alignment: Alignment.center,
          child: Text(context.l10n().partner_jc_begain_partner_title,
              style: context.cvColors().textFirst.s32W700),
        ),
        const SizedBox(
          height: 10,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: Alignment.center,
            child: Text(context.l10n().partner_jc_begain_partner_desc,
                textAlign: TextAlign.center,
                style: context.cvColors().textFirst.s16W400),
          ),
        ),
        const SizedBox(
          height: 24,
        ),
      ],
    );
  }

  Widget _buildApplyRecordWidget() {
    if ((_applyChannel?.isNotEmpty ?? false)) {
      return InkWell(
        onTap: () => {showApplyRecordInfo(context, _applyChannel)},
        child: _appyRecordContent(context.l10n().apply_records),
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
              onTap: () async {
                // 申请提交成功返回后刷新申请记录状态
                final applied =
                    await MSXInvitationRouters.startPartnerApplyPage(context);
                if (applied == true) {
                  getApplyInfo();
                }
              },
              child: _appyRecordContent(
                  context.l10n().partner_jc_begain_partner_action_title),
            );
      return begain;
    }
  }

  Widget _appyRecordContent(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            context.l10n().apply_records,
            style: context.cvColors().textSecond.s14W400,
          ),
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                noDark: true),
            width: 16,
            height: 16,
            colorFilter:
                ColorFilter.mode(context.cvColors().textThird, BlendMode.srcIn),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    setMethodCallHandler(context);
    getShareConfig();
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
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        // 用户登录：与已登录进入页面一致，申请记录返回前先禁用申请按钮，避免在审核状态未知时重复申请
        if (mounted) {
          setState(() {
            isClickable = false;
          });
        }
        getProfileInfo();
        getApplyInfo();
      } else {
        // 退出登录：作废未完成的私有请求，清空用户返佣信息与申请记录，恢复未登录时可点击的申请入口
        _profileRequestGuard.invalidate();
        _applyRequestGuard.invalidate();
        if (!mounted) return;
        setState(() {
          _userInfo = null;
          _applyChannel = null;
          isClickable = true;
        });
      }
    });
  }

  // 当前登录身份：以登录 token 区分每次登录，未登录返回 null
  String? _currentLoginIdentity() {
    final token = MSXUserInfoCase().getUserInfoCase?.token;
    return (token?.isNotEmpty ?? false) ? token : null;
  }

  @override
  void dispose() {
    _loginSubscription?.cancel();
    _scrController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.resumed) {
      getShareConfig();
      if (MSXUserInfoManager().isLogin()) {
        getProfileInfo();
        getApplyInfo();
      }
    }
  }

  /// 获取合伙人海报配置（公有接口，无需登录）
  void getShareConfig() async {
    try {
      final configs = await _invitationRequest.getShareConfig();
      if (mounted) {
        setState(() {
          _shareConfigs = configs;
        });
      }
    } catch (e) {
      logger.e(e.toString());
    }
  }

  /// 获取用户返佣信息（私有接口）：仅接受同一登录身份下最新一次请求的结果
  void getProfileInfo() async {
    final identity = _currentLoginIdentity();
    if (identity == null) return;
    final ticket = _profileRequestGuard.begin(identity);
    try {
      var info = await _invitationRequest.getProfileInfo();
      if (!mounted || !_profileRequestGuard.accepts(ticket, _currentLoginIdentity())) return;
      setState(() {
        _userInfo = info;
      });
    } catch (e) {
      logger.e("获取合伙人页用户返佣信息失败 errorType=${e.runtimeType}");
    }
  }

  /// 获取合伙人申请记录（私有接口）：结果返回后才开放申请按钮，规则同 [getProfileInfo]
  void getApplyInfo() async {
    final identity = _currentLoginIdentity();
    if (identity == null) return;
    final ticket = _applyRequestGuard.begin(identity);
    try {
      var apply = await _invitationRequest.getChannelApply();
      if (!mounted || !_applyRequestGuard.accepts(ticket, _currentLoginIdentity())) return;
      setState(() {
        isClickable = true;
        _applyChannel = apply;
        // _applyChannel = [
        //   // 0 待审核
        //   MSXChannelApply(
        //     auditStatus: 0,
        //     id: 1001,
        //     rejectionReason: null,
        //     time: 1730000000000,
        //   ),
        //   // 1 审核通过
        //   MSXChannelApply(
        //     auditStatus: 1,
        //     id: 1002,
        //     rejectionReason: null,
        //     time: 1730100000000,
        //   ),
        //   // 2 审核未通过
        //   MSXChannelApply(
        //     auditStatus: 2,
        //     id: 1003,
        //     rejectionReason: '资料不完整，请补充身份证正反面照片后重新提交',
        //     time: 1730200000000,
        //   ),
        // ];
      });
    } catch (e) {
      logger.e("获取合伙人申请记录失败 errorType=${e.runtimeType}");
    }
  }

  Widget _buildBottomWidget(BuildContext context) {
    String title = '';
    bool isPartner = false;
    // bool isDirector = false;
    if (!MSXUserInfoManager().isLogin() || _userInfo == null) {
      title = context.l10n().partner_jc_begain_partner_action_title;
    } else if (MSXUserInfoManager().isLogin() && _userInfo != null) {
      // isDirector = _userInfo?.isDirector ?? false;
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
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: MSXCommonButton(
              height: 40,
              btnStyle: MSXCommonButtonStyle.gray,
              borderRadius: MSXUIConstants.radius999,
              textStyle: context.cvColors().textFirst.s14W500,
              context.l10n().c2c_ad_share,
              onTap: () {
                // 当海报配置接口有数据时，匹配当前语言海报配置并传递给分享弹层
                final matched = MSXShareConfigItem.matchByLang(_shareConfigs);
                showJcAppShareWidget(
                  context,
                  isPartner: true,
                  shareConfig: matched,
                  shareConfigList: _shareConfigs,
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MSXCommonButton(
              height: 40,
              btnStyle: MSXCommonButtonStyle.main, // 对应原来 color: main
              borderRadius: MSXUIConstants.radius999,
              textStyle: context.cvColors().colorBlack.s14W500,
              title,
              onTap: isClickable == true
                  ? () {
                      toApplyPartnerActionByState();
                    }
                  : () {}, // 不可点击时传空函数
            ),
          ),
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

  void toShowDialogByState() {
    if (_applyState == 2) {
      showApplyFailDialog(context, _applyChannel![0].rejectionReason ?? '');
    } else if (_applyState == 0) {
      // showApplyInfo(context, _applyChannel);
      _showApplyingDialog();
    } else {
      XCMToast.warning(context.l10n().partner_jc_apply_service_background_hint);
    }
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

  Future<void> toApplyPartnerActionByState() async {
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
      // 原生后台仅在调试包和测试环境开放，正式环境继续提示前往 Web 端
      final action = MSXPartnerConsoleFeature.resolveAction(isPartner: true);
      if (action == MSXPartnerAdminEntryAction.openConsole) {
        MSXInvitationRouters.startPartnerConsolePage(context);
      } else {
        XCMToast.warning(
            context.l10n().partner_jc_apply_service_background_hint);
      }
    } else {
      if (_isApplying == false) {
        if (MSXUserInfoManager().isLogin()) {
          if (_applyChannel?.isNotEmpty ?? false) {
            toShowDialogByState();
          } else {
            // 申请提交成功返回后刷新申请记录状态
            final applied =
                await MSXInvitationRouters.startPartnerApplyPage(context);
            if (applied == true) {
              getApplyInfo();
            }
          }
        } else {
          pushToLogin();
        }
      } else {
        toShowDialogByState();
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
    List<String> descs = [
      context.l10n().partner_jc_plan_title_one_des,
      context.l10n().partner_jc_plan_title_two_des,
      context.l10n().partner_jc_plan_title_three_des
    ];
    List<Widget> list = [];

    for (int i = 0; i < images.length; i++) {
      String image = images[i];
      String text = titles[i];
      String desc = descs[i];
      list.add(_buildDescListItem(i, image, text, desc));
    }
    return list;
  }

  Widget _buildDescListItem(int index, String image, String text, String desc) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, bottom: 12),
      child: Container(
        height: 86,
        padding: const EdgeInsets.only(top: 18, bottom: 18),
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
              width: 32,
              height: 32,
            ),
            const SizedBox(
              width: 12,
            ),
            Expanded(
                child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    text,
                    textAlign: TextAlign.left,
                    style: context.cvColors().textFirst.s16W500,
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    desc,
                    textAlign: TextAlign.left,
                    style: context.cvColors().textSecond.s14W400,
                  )
                ],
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
