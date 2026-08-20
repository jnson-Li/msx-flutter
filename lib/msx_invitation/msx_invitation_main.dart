import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_invitation_code_dialog.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_widget/msx_common_faq_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_bottom_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_center_data_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_center_setting_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_center_widget.dart';
import 'package:msx/msx_invitation/msx_invitation_provider.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_invitation_header_card.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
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

  late final ScrollController _controller;

  MSXCommissionLevelHigh? _commissionLevelHigh;
  String highCommissionRate = "";
  bool isShowTitle = false;
  bool isShowFloatingActionButton = false;

  String _getStringRate(double? value) {
    return "${((value ?? 0) * 100).toString()}%";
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
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        // 用户登录
        getProfileInfo();
      }
    });
  }

  @override
  void dispose() {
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
              MSXUserInfoManager().isLogin() ? MSXCommonDividerLine() : Container(),
              MSXUserInfoManager().isLogin() ? const MSXMainCenterDataWidget(isPartner: true) : Container(),
              MSXCommonDividerLine(),
              MSXCommonFaqWidget(faqList: _getWidgetList(), targetString: context.l10n().jc_partner),
              MSXCommonDividerLine(),
              Offstage(
                offstage: _profileInfo?.isPartner ?? false,
                child: MSXMainBottomWidget(isPartner: _profileInfo?.isPartner),
              ),
              SizedBox(
                  height: Platform.isAndroid
                      ? isShowFloatingActionButton
                          ? 68.0
                          : 0
                      : isShowFloatingActionButton
                          ? 80
                          : 12)
            ],
          )),
      floatingActionButton: getFloatingActionButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  //邀请好友底部弹出框
  Widget getFloatingActionButton() {
    return Container();
    return Visibility(
      visible: isShowFloatingActionButton,
      child: Row(
        children: [
          InkWell(
              onTap: () {
                myVCode(context, _inviteText().data);
              },
              child: Container(
                height: 48,
                width: 48,
                padding: EdgeInsets.all(MSXUIConstants.px_12),
                decoration: BoxDecoration(
                    color: context.cvColors().bgIconBgBlack, borderRadius: const BorderRadius.all(Radius.circular(24))),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationLittleVcode),
                  height: 24,
                ),
              )),
          const SizedBox(width: 10),
          Expanded(
              child: InkWell(
            onTap: () {
              showJcAppShareWidget(context);
            },
            child: Container(
              height: 48.0,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), color: context.cvColors().main),
              child: AutoSizeText(
                context.l10n().invitation_friend,
                maxLines: 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                softWrap: true,
                style:
                    TextStyle(fontSize: 16, color: context.cvColors().textWhite, fontWeight: MSXUIConstants.fontWeight600),
              ),
            ),
          )),
        ],
      ).intoPadding(
          padding: EdgeInsets.only(
              left: 20, right: 20, bottom: Platform.isAndroid ? 20 : MediaQuery.of(context).viewInsets.bottom)),
    );
  }

  Text _inviteText() {
    return Text(
      _profileInfo?.inviteCode ?? "",
      style: context.h8().copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w500),
    );
  }

  Widget _getHints(BuildContext context) {
    // 如果是合伙人，显示简单的文本
    if (_profileInfo?.isPartner ?? false) {
      return Text(
        context.l10n().invitation_partner_sub_title,
        textAlign: TextAlign.start,
        style: context.h3().copyWith(
              height: 1.45,
              fontWeight: FontWeight.w400,
              color: MSXColors.dark().textFirst,
            ),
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
      textAlign: TextAlign.start,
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
                    Row(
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
      setState(() {
        _commissionLevelHigh = value;
      });
    }).onError((error, stackTrace) {});
  }

  //接口获取当前用户返佣信息
  void getProfileInfo() {
    //是否已登录
    if (MSXUserInfoManager().isLogin()) {
      _invitationRepository.getProfileInfo().then((value) {
        setState(() {
          _profileInfo = value;
          highCommissionRate = _getStringRate(_profileInfo?.highCommissionRate);
          ref.read(invitationCommissionRateTextProvider.notifier).state =
              _profileInfo?.highCommissionRate.toString() ?? "";
        });
      }).onError((error, stackTrace) {});
    }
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

class MSXBodyWidgetBean {
  String title; //标题
  String content; //内容

  MSXBodyWidgetBean({required this.title, required this.content});
}
