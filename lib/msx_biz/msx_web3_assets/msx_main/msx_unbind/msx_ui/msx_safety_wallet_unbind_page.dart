import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_widgets/msx_vertica_dashed_line.dart';

import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallet_container_controller.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_spot_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_bind_wallet_strongbox_dialog.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_vault_account_tool.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_assets_rive_widget.dart';

/// 保险库 未绑定页面
class MSXSafetyWalletUnbindPage extends StatefulWidget {
  const MSXSafetyWalletUnbindPage({Key? key}) : super(key: key);

  @override
  State<MSXSafetyWalletUnbindPage> createState() => MSX_JuStrongBoxUnbindPageState();
}

class MSX_JuStrongBoxUnbindPageState
    extends MSXWalletBaseState<MSXSafetyWalletUnbindPage, MSXWeb3ContainerController> {
  // FAQ展开状态
  final Map<int, bool> _expandedFAQ = {};

  // 当前是否时黑夜模式
  final bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";

  // 混动距离
  double _scrollOffset = 0.0;

  // 变色距离
  final double _triggerOffset = 500.0; // 设定颜色开始变化的滚动距离

  // 根据滚动距离计算透明度，范围0-1
  double get _appBarOpacity {
    // 确保透明度在0到1之间
    return (_scrollOffset / _triggerOffset).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
        backgroundColor: context.cvColors().bgFirst,
        extendBodyBehindAppBar: true,
        // floatingActionButton: GestureDetector(
        //   onTap: () {
        //     pushWithDarw();
        //   },
        //   child: const Icon(Icons.wallet_membership_rounded),
        // ),
        appBar: AppBar(
          backgroundColor: context.cvColors().bgFirst.withValues(alpha: _appBarOpacity),
          elevation: 0,
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          ),
          leading: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              padding: const EdgeInsets.all(MSXUIConstants.px_16),
              child: SvgPicture.asset(
                MsximageAsset.assetSvgMsxIconsIconBack,
                colorFilter: ColorFilter.mode(
                  _appBarOpacity < 0.7 || isDark
                      ? context.cvColors().white
                      : context.cvColors().black,
                  BlendMode.srcATop,
                ),
                width: MSXUIConstants.px_24,
                height: MSXUIConstants.px_24,
              ),
            ),
          ),
        ),
        body: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            overscroll: false, // 移除过度滚动效果
          ),
          child: NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification scrollInfo) {
              // 监听滚动位置
              setState(() {
                _scrollOffset = scrollInfo.metrics.pixels;
              });
              return false; // 继续传递通知
            },
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                children: [
                  _buildHeroSection(),
                  _buildContentSection(),
                ],
              ),
            ),
          ),
        ));
  }

  /// 构建Hero区域
  Widget _buildHeroSection() {
    return Container(
        color: context.cvColors().colorBlack,
        child: Stack(
          children: [
            Column(
              children: [
                const SizedBox(height: 10,),
                SizedBox(
                  height: 620,
                  width: double.infinity,
                  child: MSXSafetyAssetsRiveWidget(type: MSXSafetyAssetsRiveType.shieldBig),
                ),
              ],
            ),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 360),
                  // 标题
                  Text(
                    context.l10n().safewallet_unbind_title,
                    style: context.cvColors().white.s32W600,
                  ),
                  const SizedBox(height: MSXUIConstants.px_8),
                  // 描述
                  Text(
                    context.l10n().safewallet_unbind_content,
                    style: context.cvColors().white.withValues(alpha: 0.6).s14W400,
                  ),
                  const SizedBox(height: MSXUIConstants.px_32),
                  Column(
                    children: [
                      // 主按钮
                      GestureDetector(
                        onTap: _onBindVaultWallet,
                        child: Container(
                          width: double.infinity,
                          height: 48,
                          decoration: BoxDecoration(
                            color: context.cvColors().main,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Center(
                            child: Text(
                              context.l10n().safewallet_to_bind,
                              style: context.cvColors().white.s16W500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: MSXUIConstants.px_12),
                      // 下划线链接
                      GestureDetector(
                        onTap: _onGoToWeb3Wallet,
                        child: Text(
                          context.l10n().safewallet_to_create_wallet,
                          strutStyle: const StrutStyle(
                            forceStrutHeight: true,
                            height: 1.3,
                          ),
                          style: context.cvColors().white.s12W400.copyWith(
                                height: 1.3,
                                decoration: TextDecoration.underline,
                                decorationColor: context.cvColors().white,
                                decorationThickness: 1.2,
                                decorationStyle: TextDecorationStyle.solid,
                                textBaseline: TextBaseline.alphabetic,
                              ),
                        ),
                      ),
                    ],
                  ),
                  // const SizedBox(height: MSXUIConstants.px_32),
                ],
              ),
            )
          ],
        ));
  }

  /// 构建内容区域
  Widget _buildContentSection() {
    return Container(
      color: context.cvColors().bgFirst,
      child: Column(
        children: [
          const SizedBox(height: 40),
          _buildCreateProcessSection(),
          const SizedBox(height: 40),
          _buildProductFeaturesSection(),
          const SizedBox(height: 40),
          _buildFAQSection(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  /// 构建创建流程区域
  Widget _buildCreateProcessSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().safewallet_create_process_title,
            style: context.cvColors().textFirst.s26W600,
          ),
          const SizedBox(height: 30),
          _buildProcessSteps(),
        ],
      ),
    );
  }

  /// 构建流程步骤
  Widget _buildProcessSteps() {
    final steps = [
      context.l10n().safewallet_create_process_step_1,
      context.l10n().safewallet_create_process_step_2,
      context.l10n().safewallet_create_process_step_3,
      context.l10n().safewallet_create_process_step_4,
    ];

    return Column(
      children: List.generate(steps.length, (index) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProcessStep(index + 1, steps[index]),
            if (index < steps.length - 1) _buildStepConnector(),
          ],
        );
      }),
    );
  }

  /// 构建单个流程步骤
  Widget _buildProcessStep(int stepNumber, String description) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(
          color: context.cvColors().borderSubtle,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
      ),
      padding: const EdgeInsets.all(MSXUIConstants.px_12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 步骤编号
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: context.cvColors().black,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                stepNumber.toString(),
                style: context.cvColors().white.s12W500,
              ),
            ),
          ),
          const SizedBox(height: 11),
          // 描述文字
          Text(
            description,
            style: context.cvColors().textFirst.s14W500,
          ),
        ],
      ),
    );
  }

  /// 构建步骤连接线
  Widget _buildStepConnector() {
    return Container(
      height: 16,
      margin: const EdgeInsets.only(left: 22),
      child: MSXVerticalDashedLine(
        height: 16,
        dashWidth: 1.5,  // 虚线段长度
        dashSpace: 1.5,  // 虚线间隔
        color: context.cvColors().borderStrong,
        strokeWidth: 1, // 虚线宽度
      ),
    );
  }

  /// 构建产品特性区域
  Widget _buildProductFeaturesSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().safewallet_product_features_title,
            style: context.cvColors().textFirst.s26W600,
          ),
          const SizedBox(height: 30),
          _buildFeaturesList(),
        ],
      ),
    );
  }

  /// 构建特性列表
  Widget _buildFeaturesList() {
    // var isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    final features = [
      {
        'icon': context.asset(MsximageAsset.assetSvgMsxWalletsSafewalletUnbindIcon1, noDark: false),
        'title': context.l10n().safewallet_product_features_title_1,
        'description':
            context.l10n().safewallet_product_features_content_1,
      },
      {
        'icon': context.asset(MsximageAsset.assetSvgMsxWalletsSafewalletUnbindIcon2, noDark: false),
        'title': context.l10n().safewallet_product_features_title_2,
        'description':
            context.l10n().safewallet_product_features_content_2,
      },
      {
        'icon': context.asset(MsximageAsset.assetSvgMsxWalletsSafewalletUnbindIcon3, noDark: false),
        'title': context.l10n().safewallet_product_features_title_3,
        'description':
            context.l10n().safewallet_product_features_content_3,
      },
      // {
      //   'icon': context.asset(MsximageAsset.assetSvgMsxWalletsSafewalletUnbindIconvip, noDark: false),
      //   'title': context.l10n().safety_wallet_unbind_vip_title,
      //   'description':context.l10n().safety_wallet_unbind_vip_content
      // },
      {
        'icon': context.asset(MsximageAsset.assetSvgMsxWalletsSafewalletUnbindIcon5, noDark: false),
        'title': context.l10n().safewallet_product_features_title_5,
        'description':
            context.l10n().safewallet_product_features_content_5,
      },
    ];

    return Column(
      children: features
          .map((feature) => Padding(
                padding: const EdgeInsets.only(bottom: MSXUIConstants.px_16),
                child: _buildFeatureCard(
                  feature['icon']!,
                  feature['title']!,
                  feature['description']!,
                ),
              ))
          .toList(),
    );
  }

  /// 构建特性卡片
  Widget _buildFeatureCard(String icon, String title, String description) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(
          color: context.cvColors().borderSubtle,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
      ),
      padding: const EdgeInsets.all(MSXUIConstants.px_16),
      child: Row(
        children: [
          SvgPicture.asset(icon, width: 36, height: 36),
          const SizedBox(width: MSXUIConstants.px_16),
          // 文字内容
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.cvColors().textFirst.s16W600,
                ),
                const SizedBox(height: MSXUIConstants.px_4),
                Text(
                  description,
                  style: context.cvColors().textSecond.s14W400,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建FAQ区域
  Widget _buildFAQSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context
                .l10n()
                .safewallet_faq_title,
            style: context
                .cvColors()
                .textFirst
                .s26W600,
          ),
          const SizedBox(height: MSXUIConstants.px_12),
          _buildFAQList(),
        ],
      ),
    );
  }

  /// 构建FAQ列表
  Widget _buildFAQList() {
    final faqs = [
      {
        'question': context
            .l10n()
            .safewallet_faq_question_1,
        'answer':
        context
            .l10n()
            .safewallet_faq_answer_1,
      },
      {
        'question': context
            .l10n()
            .safewallet_faq_question_2,
        'answer':
        context
            .l10n()
            .safewallet_faq_answer_2,
      },
      {
        'question': context
            .l10n()
            .safewallet_faq_question_3,
        'answer':
        context
            .l10n()
            .safewallet_faq_answer_3,
      },
    ];

    return Column(
      children: List.generate(faqs.length, (index) {
        return _buildFAQItem(
          index,
          faqs[index]['question']!,
          faqs[index]['answer']!,
        );
      }),
    );
  }

  /// 构建FAQ项目
  Widget _buildFAQItem(int index, String question, String answer) {
    final isExpanded = _expandedFAQ[index] ?? false;
    final hasAnswer = answer.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context
                .cvColors()
                .borderSubtle,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: hasAnswer ? () => _toggleFAQ(index) : null,
            child: Container(
              padding: const  EdgeInsets.only(top : 28),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      question,
                      style: context
                          .cvColors()
                          .textFirst
                          .s16W600,
                    ),
                  ),
                  const SizedBox(width: MSXUIConstants.px_8),
                  // 展开/收起图标
                  SvgPicture.asset(
                    hasAnswer && isExpanded 
                        ? context.asset(MsximageAsset.assetSvgMsxInvitationInviteFaqSub,noDark: false)
                        : context.asset(MsximageAsset.assetSvgMsxInvitationInviteFaqAdd,noDark: false),
                    width: 20,
                    height: 20,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded && hasAnswer)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                answer,
                style: context
                    .cvColors()
                    .textThird
                    .s14W400,
              ),
            ),
          const SizedBox(height:  28,),
        ],
      ),
    );
  }

  void pushWithDarw() {
    // pushToWithDraw();
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      if (!(MSXUserInfoManager()
          .getUserInfo()
          ?.isCreatLoginPwd ?? false)) {
        showBasicDialog(
            context: context,
            title: context
                .l10n()
                .tips,
            content: context
                .l10n()
                .creat_password_tips,
            negativeText: context
                .l10n()
                .cancel,
            positiveText: context
                .l10n()
                .go_create,
            positiveOnPressed: () {
              context.popHybrid();
              MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
            });
        return;
      }
      context.push(MSXWalletsRouters.withdrawWithCoinSelectPath(true));
    });
  }


  /// 切换FAQ展开状态
  void _toggleFAQ(int index) {
    setState(() {
      _expandedFAQ[index] = !(_expandedFAQ[index] ?? false);
    });
  }

  /// 绑定保险库钱包
  void _onBindVaultWallet() {
    // TODO: 实现绑定保险库钱包逻辑
    showModalBottomSheet(
      context: context,
      barrierColor: context.cvColors().toastBackground,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MSXBindWalletStrongBoxDialog(
          onCancel: () {
          },
          onConfirm: (confirmData) async{

            var parameters = {
              "address":confirmData.wallet.address,
              "message":confirmData.message,
              "signature":confirmData.signature,
            };

             MSXSafetyWalletSpotRepository().toBindSafety(parameters:parameters).then((value){
              if(value!=null&&value.success!=null){
                 if(value.success!){
                   context.pop();
                   XCMToast.success(context.l10n().safety_wallet_bind_success);
                   context.pushReplacement(MSXWalletMainRouters
                       .walletSpotSafetyWalletHomeAssetPagePath);
                 }else {
                   XCMToast.error(value.message??context.l10n().safety_wallet_bind_fail);
                 }
               }else{
                 XCMToast.success(context.l10n().safety_wallet_bind_fail);
               }
             }).catchError((e){
               XCMToast.success(context.l10n().safety_wallet_bind_fail);
             });

          },
        );
      },
    );
  }

  /// 前往Web3钱包
  void _onGoToWeb3Wallet() async {
    // TODO: 实现前往Web3钱包逻辑
    //String? address = await MSXSafetyWalletManger.instance.getSpotDepositAddress('coinId');
    //context.push(MSXWalletMainRouters.walletSpotSafetyWalletWithdrawPagePath);
    await controller.checkWalletExists();
      // 无Web3钱包
      if (!controller.hasWallet.value) {
        MSXVaultAccountTool.ins.isBindPush = true; // 标记从绑定页PUSH
        context.push(MSXWeb3WalletsRouters.web3WalletContainer);
      } else {
        // 有Web3钱包
        context.push(MSXWeb3WalletsRouters.WEB3_NEW_WALLET, extra: false);
      }

  }

  @override
  MSXWeb3ContainerController createController() {
    return MSXWeb3ContainerController();
  }
}