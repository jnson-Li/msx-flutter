import 'package:flutter/foundation.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_card/msx_controller/msx_cexcard_home_controller.dart';
import 'package:lottie/lottie.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_dialog/msx_cexcard_landing_details.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';
import 'package:msx/msx_pay/msx_card/msx_widget/msx_card_home_navigation_bar.dart';

class MSXCardNewLandingPage extends StatefulWidget {
  const MSXCardNewLandingPage({super.key, this.applyState = 0});

  final int applyState;

  @override
  State<MSXCardNewLandingPage> createState() => MSX_JuCardNewLandingPageState();
}

class MSX_JuCardNewLandingPageState extends State<MSXCardNewLandingPage> {
  int applyState=0;
  @override
  void initState() {
    applyState=widget.applyState;
    ///从jucard进来
    if(widget.applyState==-1){
      MSXCardRepository()
          .requestIsApplyJucard(MSXUserInfoManager().userId ?? '').then((value){
            setState(() {
              applyState=value;
            });
      });
    }

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    var jcScreenUtil = MSXJCScreenUtil.get();
    final bgHeight = jcScreenUtil.screenWidth *  1076 / 786;
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      // backgroundColor: Colors.purple,
      body: Stack(
        children: [
          // Positioned(
          //   left: 0,
          //   right: 0,
          //   top: 0, // 修改背景的上层空隙
          //   height: bgHeight,
          //   child: Image(
          //     width: double.infinity,
          //     height:bgHeight,
          //     fit: BoxFit.fill,
          //     image:
          //     AssetImage(context.asset(MsximageAsset.assetPngMsxJucardJcJucardApplyBg)),
          //   ),
          // ),
          CustomScrollView(
            slivers: [
              _buildAppbar(),
              // SliverToBoxAdapter(child: _buildJuCard(context)),
              SliverToBoxAdapter(child: _buildCardTitle(context)),
              SliverToBoxAdapter(child: _buildCardDesc(context)),
              SliverToBoxAdapter(child: _buildApplicationInstructions(context)),
              SliverToBoxAdapter(child: _buildBottom(context)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppbar() {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final isScrolled = constraints.scrollOffset > kToolbarHeight;
        final bgColor =
        isScrolled ? context.cvColors().bgFirst : Colors.transparent;

        return PinnedHeaderSliver(
          child: MSXCardHomeNavigationBar(
            title: context.l10n().jucard_virtual_card,
            bgColor: bgColor,
            isBack: widget.applyState==-1?true:false,
            rightTitle: InkWell(
              onTap: (){
                MSXCardRouters.startJuCardQuestion(context);
              },
              child: SvgPicture.asset(
                width: 24,
                height: 24,
                context.asset(MsximageAsset.assetSvgMsxJucardJcQuestionCircle, noDark: true),
                colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Widget _buildJuCard(BuildContext context) {
  //   return RepaintBoundary(
  //     child: Container(
  //       margin: const EdgeInsets.only(top: 40),
  //       padding: EdgeInsets.symmetric(horizontal: 26),
  //       child: Center(
  //         child: Image(
  //           fit: BoxFit.fitWidth,
  //           image: AssetImage(context.asset(
  //               MsximageAsset.assetPngMsxJucardJcJucardApplyCard,
  //               noDark: true)),
  //         ),
  //       ),
  //     ),
  //   );
  // }

  /// 卡片介绍标题部分
  Widget _buildCardTitle(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Text(
            context.l10n().jucard_virtual_card,
            style: context.cvColors().textFirst.s32W600,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n().jucard_new_consumption,
            style: context.cvColors().textSecond.s14W400,
          ),
          const SizedBox(height: 20),
          InkWell(
            onTap: () => clickButton(context),
            child: Container(
              width: 200,
              height: 48,
              decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Center(
                child: Text(
                  getButtonText(context),
                  style: context.font16().copyWith(
                    fontWeight: MSXFontWeightXT.w500,
                    color: context.cvColors().white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 卡片详情部分
  Widget _buildCardDesc(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 53),
        Text(
          context.l10n().jucard_landing_card_details,
          style: context.cvColors().textFirst.s20W500,
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: context.cvColors().bgThird,
          ),
          child: Column(
            children: [
              const SizedBox(height: 24),
              Text(
                context.l10n().jucard_currency,
                style: context.cvColors().textThird.s14W400,
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n().jucard_currency_value,
                style: context.cvColors().textFirst.s14W500,
              ),
              const SizedBox(height: 24),
              Text(
                '${context.l10n().jucard_landing_card_set} - ${context.l10n().jucard_landing_currency_type}',
                style: context.cvColors().textThird.s14W400,
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n().jucard_landing_page_group_value,
                style: context.cvColors().textFirst.s14W500,
              ),
              const SizedBox(height: 24),
              Text(
                context.l10n().jucard_landing_page_free_key,
                style: context.cvColors().textThird.s14W400,
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n().jucard_landing_application_fee_value,
                style: context.cvColors().textFirst.s14W500,
              ),
              const SizedBox(height: 24),
              Text(
                context.l10n().jucard_landing_support,
                style: context.cvColors().textThird.s14W400,
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n().jucard_landing_support_value,
                style: context.cvColors().textFirst.s14W500,
              ),
              const SizedBox(height: 44),

              InkWell(
                onTap: (){
                  showLandingJuCardDetailsDialog(context);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      context.l10n().jucard_landing_card_details,
                      style: context.cvColors().textFirst.s14W400,
                    ),
                    SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxJupayJuPayArrowNext,
                          noDark: true),
                      height: 20,
                      width: 20,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textSecond,
                        BlendMode.srcIn,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }

  /// 申请说明部分
  Widget _buildApplicationInstructions(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 53),
        Text(
          context.l10n().jucard_landing_application_instructions,
          style: context.cvColors().textFirst.s20W500,
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: context.cvColors().bgThird,
          ),
          child: Column(
            children: [
              const SizedBox(height: 32),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxJucardJcJucardRechargeFeeIcon),
                height: 40,
                width: 40,
              ),
              const SizedBox(height: 20),
              Text(
                context.l10n().jucard_landing_recharge_fee_value,
                style: context.cvColors().textFirst.s20W600,
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n().jucard_landing_recharge_fee,
                style: context.cvColors().textSecond.s12W400,
              ),
              const SizedBox(height: 40),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxJucardJcJucardDailyQuotaIcon),
                height: 40,
                width: 40,
              ),
              const SizedBox(height: 20),
              Text(
                context.l10n().jucard_landing_daily_fee_limit_value,
                style: context.cvColors().textFirst.s20W600,
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n().jucard_landing_daily_fee_limit_key,
                style: context.cvColors().textSecond.s12W400,
              ),
              const SizedBox(height: 40),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxJucardJcJucardPreFeeIcon),
                height: 40,
                width: 40,
              ),
              const SizedBox(height: 20),
              Text(
                context.l10n().jucard_landing_per_txn_pre_auth_value,
                style: context.cvColors().textFirst.s20W600,
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n().jucard_landing_per_txn_pre_auth_key,
                style: context.cvColors().textSecond.s12W400,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ],
    );
  }

  /// 底部按钮
  Widget _buildBottom(BuildContext context) {
    return SafeArea(
      top: false,
      child: InkWell(
        onTap: () => clickButton(context),
        child: Container(
          height: 48,
          margin:
          const EdgeInsets.only(bottom: 32, left: 16, right: 16, top: 24),
          decoration: BoxDecoration(
            color: context.cvColors().main,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Center(
            child: Text(
              getButtonText(context),
              style: context.font16().copyWith(
                fontWeight: MSXFontWeightXT.w500,
                color: context.cvColors().white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 按钮文案
  String getButtonText(BuildContext context) {
    if (applyState == JUCARD_CARD_NON_APPLIED) {
      return context.l10n().partner_jc_apply_now;
    } else if (applyState == JUCARD_CARD_APPLY_SUCCESS) {
      return context.l10n().jucard_mine_card;
    } else {
      return context.l10n().jucard_seach_apply_text;
    }
  }

  /// 按钮点击
  void clickButton(BuildContext context) {
    if (MSXUserInfoManager().isLogin()) {
      if (applyState == JUCARD_CARD_NON_APPLIED) {
        _isStartJuCard(context);
      } else if (applyState == JUCARD_CARD_APPLY_SUCCESS) {
        MSXCardRouters.startJuCardMainPage(context);
      } else {
        MSXCardRouters.startJuCardApplyRecords(context);
      }
    } else {
      pushToLogin();
    }
  }

  void _isStartJuCard(BuildContext context) {
    MSXLoading.show();
    MSXCardRepository().requestStartJuCard(context).then((isStartJuCard) {
      MSXLoading.dismiss();
      if (isStartJuCard) {
        MSXCardRouters.startJuCardApply(context);
      } else {
        showBasicDialog(
            context: context,
            title: context.l10n().jc_notes,
            content: context.l10n().jucard_start_jucard_limit_hint,
            positiveText: context.l10n().i_know,
            negativeText: context.l10n().copytrade_to_transfers,
            negativeOnPressed: () {
              String path = MSXRouterManifest.transferMain(
                  MSXTransferAccountTag.Spot.value,
                  MSXTransferAccountTag.JuPay.value,
                  "usdt",
                  "");
              context.push(path);
            });
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }
}
