import 'dart:async';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_widget/msx_common_faq_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_bottom_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_center_data_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_center_setting_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_center_widget.dart';
import 'package:msx/msx_invitation/msx_invitation_provider.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_invitation_header_card.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_profile_request_guard.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/generated/jc_assets.dart';

// 邀请返佣主页
class MSXInvitationMainPage extends ConsumerStatefulWidget {
  const MSXInvitationMainPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_InvitationMainState();
}

class MSX_InvitationMainState extends ConsumerState<MSXInvitationMainPage> with WidgetsBindingObserver {
  final _invitationRepository = MSXInvitationRepository();

  MSXProfileInfo? _profileInfo;

  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;

  // 用户信息请求守卫：退出登录时作废旧请求，防止旧结果回写
  final _profileRequestGuard = MSXInvitationProfileRequestGuard();

  late final ScrollController _controller;

  MSXCommissionLevelHigh? _commissionLevelHigh;
  String highCommissionRate = "";
  bool isShowTitle = false;
  bool isShowFloatingActionButton = false;

  // 登录后展示的最高返佣比例文案，与未登录时的 MSXCommissionLevelHigh.getStringRate 规则一致
  String _getStringRate(num? value) {
    return MSXInvitationUtils.formatCommissionRate(value ?? 0);
  }

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    getProfileInfo();
    setMethodCallHandler(context);
    if (!MSXUserInfoManager().isLogin()) {
      _getCommissionLevelHigh();
    }
    //obsercerScroller();
    observerLogin();
  }

  void obsercerScroller() {
    _controller.addListener(() {
      //显示标题
      if (_controller.offset > 0) {
        if (!isShowTitle) {
          setState(() {
            isShowTitle = true;
          });
        }
      }
      //隐藏标题
      else {
        setState(() {
          isShowTitle = false;
        });
      }
    });
  }

  //监听用户登录
  void observerLogin() {
    /// 用户登录状态
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        // 用户登录
        getProfileInfo();
      } else {
        // 退出登录：作废未完成的用户信息请求，清空返佣信息及共享佣金比例，
        // 并重新拉取未登录展示所需的最高佣金比例
        _profileRequestGuard.invalidate();
        if (!mounted) return;
        setState(() {
          _profileInfo = null;
          highCommissionRate = "";
        });
        ref.read(invitationCommissionRateTextProvider.notifier).state = "";
        _getCommissionLevelHigh();
      }
    });
  }

  @override
  void dispose() {
    _loginSubscription?.cancel();
    super.dispose();
    _controller.dispose();
    WidgetsBinding.instance.removeObserver(this);
    Future(() {
      ref.read(invitationCommissionRateTextProvider.notifier).update((state) => '');
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      getProfileInfo();
      _getCommissionLevelHigh();
    }
  }

  @override
  Widget build(BuildContext context) {
    //MSXDarkAppBar(
    //         context.l10n().invitation,
    //         backIconShow: true,
    //       ),
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().invitation),
      body: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.zero,
            physics: const ClampingScrollPhysics(),
            controller: _controller,
            children: [
              MSXInvitationHeaderCard(
                title: (_profileInfo?.isPartner ?? false) 
                    ? context.l10n().invitation_partner_title
                    : context.l10n().invitation_profit,
                description: _getHints(context),
                buttonText: context.l10n().refund_rules,
                onButtonTap: _commissionRuleOnPress,
                imageAsset: context.assetNoDark(MsximageAsset.assetPngMsxInvitationInviteLoginGift),
                isLogin: MSXUserInfoManager().isLogin(),
                isPartner: _profileInfo?.isPartner ?? false,
              ),
              MSXUserInfoManager().isLogin()
                  ? MSXMainCenterSettingWidget(
                      profileInfo: _profileInfo,
                      callback: () {
                        getProfileInfo();
                      },
                      isShow: (bool isShow) {
                        setState(() {
                          isShowFloatingActionButton = isShow;
                        });
                      })
                  : const MSXMainCenterWidget(),
              MSXUserInfoManager().isLogin() ? const MSXCommonDividerLine() : Container(),
              MSXUserInfoManager().isLogin() ? const MSXMainCenterDataWidget(isPartner: true) : Container(),
              const MSXCommonDividerLine(),
              MSXInvitationMainFooterSection(
                isLogin: MSXUserInfoManager().isLogin(),
                faqList: _getWidgetList(),
                targetString: context.l10n().jc_partner,
              ),
              // SizedBox(
              //     height: Platform.isAndroid
              //         ? isShowFloatingActionButton
              //             ? 68.0
              //             : 0
              //         : isShowFloatingActionButton
              //             ? 80
              //             : 12)
            ],
          )),
      floatingActionButton: getFloatingActionButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  //邀请好友底部弹出框：当前已禁用，返回空组件
  Widget getFloatingActionButton() {
    return Container();
  }

  Widget _getHints(BuildContext context) {
    // 如果是合伙人，显示简单的文本
    if (_profileInfo?.isPartner ?? false) {
      return Text(
        context.l10n().invitation_partner_sub_title,
        textAlign: TextAlign.center,
        style: context.cvColors().textSecond.s15W400,
      );
    }
    
    // 否则显示复杂的 RichText
    List<TextSpan> textSpans = [];
    textSpans.add(
      TextSpan(text: context.l10n().invitation_high_commission_level_key1),
    );
    textSpans.add(TextSpan(
      text: context.l10n().invitation_high_commission_level_key2,
      style: context.h3().copyWith(fontWeight: FontWeight.w500, color: context.cvColors().linkNormal),
    ));
    textSpans.add(
      TextSpan(text: context.l10n().invitation_high_commission_level_key3),
    );
    textSpans.add(TextSpan(
      text: context
          .l10n()
          .invitation_high_commission_level_key4
          .format([MSXUserInfoManager().isLogin() ? highCommissionRate : _commissionLevelHigh?.getStringRate() ?? "--"]),
      style: context.h3().copyWith(fontWeight: FontWeight.w500, color: context.cvColors().linkNormal),
    ));
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style:
            context.h3().copyWith(height: 1.45, fontWeight: FontWeight.w400, color: context.cvColors().textThird),
        children: textSpans,
      ),
    );
  }

  //查看返佣规则
  void _commissionRuleOnPress() {
    showModalBottomSheet(
        isScrollControlled: true,
        isDismissible: true,
        context: context,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
        builder: (context) {
          var screenHeight = MediaQuery.of(context).size.height;
          return Container(
            height: screenHeight / 1.5,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
            child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: Column(
                  children: [
                    Center(
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                        width: 33,
                        height: 4, 
                      ),
                    ),
                    const SizedBox(height: 16),
                    // 标题和关闭按钮
                    Padding(
                      padding: const EdgeInsets.only(top: 16,bottom: 16),
                      child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n().refund_plan,
                          style: context.h10().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child: Icon(
                            Icons.close,
                            size: 24,
                            color: context.cvColors().textFirst,
                          ),
                        ),
                      ],
                    ),
                    ),
                    Expanded(child: _planTextWidget()),
                  ],
                )),
          );
        });
  }

  Widget _planTextWidget() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _planItemWidget(
              title: context.l10n().partner_title1,
              content: context.l10n().partner_content1.format(
                  [MSXUserInfoManager().isLogin() ? highCommissionRate : _commissionLevelHigh?.getStringRate() ?? "--"])),
          _planItemWidget(
              title: context.l10n().partner_title2,
              content: context.l10n().partner_content2.format(
                  [MSXUserInfoManager().isLogin() ? highCommissionRate : _commissionLevelHigh?.getStringRate() ?? "--"])),
          _planItemWidget(title: context.l10n().partner_title3, content: context.l10n().partner_content3),
          _planItemWidget(title: context.l10n().partner_title4, content: context.l10n().partner_content4)
        ],
      ),
    );
  }

  Widget _planItemWidget({required String title, String? title2, required String content}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: context
                .font16()
                .copyWith(color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight500)),
        const SizedBox(
          height: 16,
        ),
        title2 != null
            ? Column(
                children: [
                  Text(title2,
                      style: context.font14().copyWith(
                          color: context.cvColors().textSecond, height: 1.5, fontWeight: MSXUIConstants.fontWeight400)),
                  const SizedBox(
                    height: 5,
                  )
                ],
              )
            : Container(),
        Text(
          content,
          style: context
              .font14()
              .copyWith(color: context.cvColors().textSecond, height: 1.5, fontWeight: MSXUIConstants.fontWeight400),
        ),
        const SizedBox(
          height: 16,
        ),
      ],
    );
  }

  //获取佣金比例
  void _getCommissionLevelHigh() {
    _invitationRepository.getCommissionLevelHigh().then((value) {
      if (!mounted) return;
      setState(() {
        _commissionLevelHigh = value;
      });
    }).onError((error, stackTrace) {
      // 失败提示由请求层统一弹出，未登录文案保持 "--"
      debugPrint("获取默认最高返佣比例失败 errorType=${error.runtimeType}");
    });
  }

  //接口获取当前用户返佣信息
  void getProfileInfo() {
    //是否已登录
    final identity = _currentLoginIdentity();
    if (identity == null) return;
    final ticket = _profileRequestGuard.begin(identity);
    _invitationRepository.getProfileInfo().then((value) {
      // 仅接受同一登录身份下最新一次请求的结果，避免退出登录或切换账号后旧结果回写
      if (!mounted || !_profileRequestGuard.accepts(ticket, _currentLoginIdentity())) return;
      setState(() {
        _profileInfo = value;
        highCommissionRate = _getStringRate(_profileInfo?.highCommissionRate);
        ref.read(invitationCommissionRateTextProvider.notifier).state =
            _profileInfo?.highCommissionRate?.toString() ?? "";
      });
    }).onError((error, stackTrace) {
      // 失败提示由请求层统一弹出，保留当前展示的返佣信息
      debugPrint("邀请返佣主页获取用户返佣信息失败 errorType=${error.runtimeType}");
    });
  }

  // 当前登录身份：以登录 token 区分每次登录，未登录返回 null
  String? _currentLoginIdentity() {
    final token = MSXUserInfoCase().getUserInfoCase?.token;
    return (token?.isNotEmpty ?? false) ? token : null;
  }

  List<MSXBodyWidgetBean> _getWidgetList() {
    List<MSXBodyWidgetBean> widgetList = [
      MSXBodyWidgetBean(
          title: context.l10n().step1,
          content: context.l10n().step1_content.format(
              [MSXUserInfoManager().isLogin() ? highCommissionRate : _commissionLevelHigh?.getStringRate() ?? "--"])),
      MSXBodyWidgetBean(
          title: context.l10n().step2,
          content: context.l10n().step2_content.format(
              [MSXUserInfoManager().isLogin() ? highCommissionRate : _commissionLevelHigh?.getStringRate() ?? "--"])),
      MSXBodyWidgetBean(
          title: context.l10n().step3,
          content: context.l10n().step3_content.format(
              [MSXUserInfoManager().isLogin() ? highCommissionRate : _commissionLevelHigh?.getStringRate() ?? "--"]))
    ];
    return widgetList;
  }
}

// 邀请返佣主页底部区域：已登录展示 FAQ，未登录展示“立即赚取佣金”按钮
class MSXInvitationMainFooterSection extends StatelessWidget {
  final bool isLogin;
  final List<MSXBodyWidgetBean> faqList;
  final String? targetString;

  const MSXInvitationMainFooterSection({
    super.key,
    required this.isLogin,
    required this.faqList,
    this.targetString,
  });

  @override
  Widget build(BuildContext context) {
    if (isLogin) {
      return MSXCommonFaqWidget(faqList: faqList, targetString: targetString);
    }
    return const MSXMainBottomWidget();
  }
}

class MSXBodyWidgetBean {
  String title; //标题
  String content; //内容

  MSXBodyWidgetBean({required this.title, required this.content});
}
