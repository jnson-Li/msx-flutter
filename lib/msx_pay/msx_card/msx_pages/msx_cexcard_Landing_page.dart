import 'dart:io';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';
import 'package:msx/msx_pay/msx_card/msx_widget/msx_common_question_widget.dart';

/**
 * 落地页
 */
class MSXCardLandingPage extends StatefulWidget {
  const MSXCardLandingPage({super.key});

  @override
  State<StatefulWidget> createState() {
    return MSXcardLandingState();
  }
}

class MSXcardLandingState extends State<MSXCardLandingPage> {
  var whiteColor = const Color(0xFFF5F5F7);
  var bgColor = const Color(0xFF161617);
  var lineColor = const Color(0XFF2E2E2E);
  var threeTextColor = const Color(0xFF76767A);
  bool isApplyMSXCard = false;

  /// 0 未申请 1 申请中 2 申请被拒绝 3卡片申请成功
  int applyState = 0;
  bool _isWaitingLoad = true;

  @override
  void initState() {
    super.initState();
    if (MSXUserInfoManager().isLogin()) {
      MSXLoading.show();
      _isApplyMSXCard();
    } else {
      setState(() {
        applyState = 0;
        _isWaitingLoad = false;
      });
    }
  }

  void _isApplyMSXCard() {
    MSXCardRepository()
        .requestIsApplyMSXCard(MSXUserInfoManager().userId ?? '')
        .then((value) {
      MSXLoading.dismiss();
      _isWaitingLoad = false;
      setState(() {
        applyState = value;
      });
    }).onError((error, stackTree) {
      MSXLoading.dismiss();
      _isWaitingLoad = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_card_apply,
        isDark: true,
        backgroundColor: bgColor,
      ),
      body: LifecycleWrapper(
        onLifecycleEvent: _onLifecycleEvent,
        child: Center(
          child: Container(
            color: bgColor,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Container(
                      child: Column(
                        children: [
                          // Image.asset(
                          //     height: 336,
                          //     fit: BoxFit.fitHeight,
                          //     context.asset(
                          //         noDark: true,
                          //         MsximageAsset.assetPngMsxJucardJcJucardStyleOne)),
                          _msxCarddHead(),
                          SvgPicture.asset(context
                              .asset(MsximageAsset.assetSvgMsxJucardJcJucardBrand)),
                          const SizedBox(
                            height: 40,
                          ),
                          _msxCardFuture(
                              MsximageAsset.assetPngMsxJucardLandingFutureVisa,
                              context.l10n().msx_card_landing_future_visa,
                              context.l10n().msx_card_landing_future_visa_value),
                          _msxCardFuture(
                              MsximageAsset.assetPngMsxJucardLandingFutureFunds,
                              context.l10n().msx_card_landing_future_funds,
                              context.l10n().msx_card_landing_future_funds_value),
                          _msxCardFuture(
                              MsximageAsset.assetPngMsxJucardLandingFutureAssure,
                              context.l10n().msx_card_landing_future_assure,
                              context
                                  .l10n()
                                  .msx_card_landing_future_assure_value),
                          const SizedBox(
                            height: 40,
                          ),
                          _msxCardInfo(),
                          _msxCardAdvantage(
                              MsximageAsset.assetSvgMsxJucardLandingAdvantageOne,
                              context.l10n().msx_card_landing_advantage_key1,
                              context.l10n().msx_card_landing_advantage_value1),
                          _msxCardAdvantage(
                              MsximageAsset.assetSvgMsxJucardLandingAdvantageTwo,
                              context.l10n().msx_card_landing_advantage_key2,
                              context.l10n().msx_card_landing_advantage_value2),
                          _msxCardAdvantage(
                              MsximageAsset.assetSvgMsxJucardLandingAdvantageThree,
                              context.l10n().msx_card_landing_advantage_key3,
                              context.l10n().msx_card_landing_advantage_value3),
                          const SizedBox(
                            height: 56,
                          ),
                          Text(
                            context
                                .l10n()
                                .msx_card_without_boundaries_enjoy_freedom,
                            style: context.cvColors().white.s28W700,
                          ),
                          const SizedBox(
                            height: 40,
                          ),
                          _msxCardWithoutBoundariesEnjoyFreedom(
                              MsximageAsset.assetPngMsxJucardLandingFutureOne,
                              context.l10n().msx_card_boundaries_freedom_key1,
                              context.l10n().msx_card_boundaries_freedom_value1),
                          _msxCardWithoutBoundariesEnjoyFreedom(
                              MsximageAsset.assetPngMsxJucardLandingFutureTwo,
                              context.l10n().msx_card_boundaries_freedom_key2,
                              context.l10n().msx_card_boundaries_freedom_value2),
                          _msxCardWithoutBoundariesEnjoyFreedom(
                              MsximageAsset.assetPngMsxJucardLandingFutureThree,
                              context.l10n().msx_card_boundaries_freedom_key3,
                              context.l10n().msx_card_boundaries_freedom_value3),
                          _msxCardWithoutBoundariesEnjoyFreedom(
                              MsximageAsset.assetPngMsxJucardLandingFutureFour,
                              context.l10n().msx_card_boundaries_freedom_key4,
                              context.l10n().msx_card_boundaries_freedom_value4),
                          const SizedBox(
                            height: 40,
                          ),
                          Text(
                            context.l10n().msx_card_use_describe,
                            style: context.cvColors().white.s28W700,
                          ),
                          const SizedBox(
                            height: 20,
                          ),
                          _msxCardUseDescribeItem(
                              MsximageAsset.assetPngMsxJucardLandingStartCard,
                              context.l10n().msx_card_landing_start_card,
                              context.l10n().msx_card_landing_start_card_des),
                          _msxCardUseDescribeItem(
                              MsximageAsset.assetPngMsxJucardLandingRecharge,
                              context.l10n().msx_card_landing_recharge,
                              context.l10n().msx_card_landing_recharge_des),
                          _msxCardUseDescribeItem(
                              MsximageAsset.assetPngMsxJucardLandingBinding,
                              context.l10n().msx_card_landing_binding,
                              context.l10n().msx_card_landing_binding_des),
                          _msxCardUseDescribeItem(
                              MsximageAsset.assetPngMsxJucardLandingConsume,
                              context.l10n().msx_card_landing_consume,
                              context.l10n().msx_card_landing_consume_des),
                          const SizedBox(
                            height: 40,
                          ),
                          _applyMSXCard(),
                          MSXCommonQuestionWidget(quesList: _getWidgetList()),
                          SizedBox(
                            height: Platform.isAndroid ? 20 : 32,
                          )
                        ],
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    clickButton();
                  },
                  child: Padding(
                    padding: EdgeInsets.only(
                        left: 20.0,
                        right: 20,
                        top: 12.0,
                        bottom: Platform.isAndroid ? (MediaQuery.of(context).padding.bottom+20) : 32),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                          color: context.cvColors().main,
                          borderRadius: BorderRadius.circular(100)),
                      child: Center(
                        child: Text(
                          getButtonText(),
                          style: context.font16().copyWith(
                              fontWeight: MSXFontWeightXT.w500, color: whiteColor),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ///落地页头部
  Widget _msxCarddHead() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // SizedBox(
        //   height: 65,
        //   child: Center(
        //       child: SvgPicture.asset(context.asset(
        //           noDark: true, MsximageAsset.assetSvgMsxJucardJcJucardText))),
        // ),
        Text(
          context.l10n().msx_card_new_consumption,
          style: context.cvColors().white.s32W700.copyWith(height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(
          height: 16,
        ),
        Text(
          context.l10n().msx_card_consumption_free,
          style: context
              .cvColors()
              .textThird
              .s12W500
              .copyWith(height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(
          height: 40,
        ),
      ],
    ).intoPadding(padding: const EdgeInsets.only(left: 36, right: 36));
  }

  ///落地页特点
  Widget _msxCardFuture(String icon, String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(
          height: 40,
        ),
        Image(
          width: 68,
          height: 68,
          image: AssetImage(context.asset(icon, noDark: true)),
        ),
        const SizedBox(
          height: 40,
        ),
        Text(
          title,
          style: context.cvColors().white.s18W700.copyWith(height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(
          height: 12,
        ),
        Text(
          value,
          style: context
              .cvColors()
              .textThird
              .s14W400
              .copyWith(height: 1.5),
          textAlign: TextAlign.center,
        )
      ],
    ).intoPadding(padding: const EdgeInsets.only(left: 20, right: 20));
  }

  ///落地页优势
  Widget _msxCardAdvantage(String icon, String title, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 40, bottom: 40, left: 32, right: 32),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(width: 1, color: const Color(0xff2E2E2E)),
          gradient: LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [bgColor, bgColor, const Color(0xFF232325)])),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(context.asset(noDark: true, icon)),
          const SizedBox(
            height: 24,
          ),
          Text(
            title,
            style: context.cvColors().white.s18W700,
          ),
          const SizedBox(
            height: 12,
          ),
          Text(
            value,
            style: threeTextColor.s14W400.copyWith(height: 1.3),
          ),
        ],
      ),
    ).intoPadding(
        padding: const EdgeInsets.only(left: 20, right: 20, bottom: 24));
  }

  ///消费无界，畅享自由
  Widget _msxCardWithoutBoundariesEnjoyFreedom(
      String icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image(
          width: 52,
          height: 52,
          image: AssetImage(context.asset(icon, noDark: true)),
        ),
        const SizedBox(
          width: 12,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.cvColors().white.s18W700,
              ),
              const SizedBox(
                height: 12,
              ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  value,
                  style: threeTextColor.s12W400.copyWith(height: 1.3),
                ),
              ),
            ],
          ),
        )
      ],
    ).intoPadding(
        padding: const EdgeInsets.only(left: 32, right: 32, bottom: 40));
  }

  ///jucard使用说明
  Widget _msxCardUseDescribeItem(String icon, String title, String value) {
    return Container(
      height: 246,
      padding: const EdgeInsets.only(top: 40, bottom: 40, left: 32, right: 32),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(width: 1, color: const Color(0xff2E2E2E)),
          gradient: LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [bgColor, bgColor, const Color(0xFF232325)])),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image(
            width: 60,
            height: 60,
            image: AssetImage(context.asset(icon, noDark: true)),
          ),
          const SizedBox(
            height: 40,
          ),
          Text(
            title,
            style: context.cvColors().white.s20W700,
          ),
          Expanded(
              child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    value,
                    textAlign: TextAlign.center,
                    style: threeTextColor.s12W400,
                  ))),
        ],
      ),
    ).intoPadding(padding: const EdgeInsets.only(left: 24, right: 24, top: 24));
  }

  ///按钮点击
  void clickButton() {
    if (MSXUserInfoManager().isLogin()) {
      if (applyState == MSX_CARD_CARD_NON_APPLIED) {
        _isStartMSXCard();
      } else if (applyState == MSX_CARD_CARD_APPLY_SUCCESS) {
        MSXCardRouters.startMSXCardMainPage(context);
      } else {
        MSXCardRouters.startMSXCardApplyRecords(context);
      }
    } else {
      pushToLogin();
    }
  }

  void _isStartMSXCard() {
    MSXLoading.show();
    MSXCardRepository().requestStartMSXCard(context).then((isStartJuCard) {
      MSXLoading.dismiss();
      if (isStartJuCard) {
        MSXCardRouters.startMSXCardApply(context);
      } else {
        showBasicDialog(
            context: context,
            title: context.l10n().jc_notes,
            content: context.l10n().msx_card_start_msx_card_limit_hint,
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
    }).onError((error, stactTree) {
      MSXLoading.dismiss();
    });
  }

  ///卡片信息
  Widget _msxCardInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          context.l10n().msx_card_without_boundaries_enjoy_freedom,
          style: context.cvColors().white.s28W700,
        ),
        const SizedBox(
          height: 32,
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [lineColor, bgColor],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(1),
          child: Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                // Image.asset(
                //     context.asset(MsximageAsset.assetPngMsxJucardJcJucardStyleTwo,
                //         noDark: true),
                //     width: double.infinity,
                //     height: 260),
                _cardInfoItem(context.l10n().msx_card_landing_page_group_key,
                    context.l10n().msx_card_landing_page_group_value),
                _cardInfoItem(context.l10n().msx_card_landing_page_free_key,
                    context.l10n().msx_card_landing_page_free_value),
                _cardInfoItem(context.l10n().msx_card_landing_pay_type_key,
                    context.l10n().msx_card_landing_pay_type_value),
                _cardInfoItem(context.l10n().msx_card_landing_consumption_limit,
                    context.l10n().msx_card_landing_consumption_limit_value),
                // _cardInfoItem(context.l10n().jucard_landing_start_card_require,
                //     context.l10n().jucard_landing_start_card_require_value),
                _cardInfoItem(context.l10n().msx_card_landing_support,
                    context.l10n().msx_card_landing_support_value),
                const SizedBox(
                  height: 30,
                ),
                InkWell(
                  onTap: () {
                    clickButton();
                  },
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                        color: context.cvColors().main,
                        borderRadius: BorderRadius.circular(100)),
                    child: Center(
                      child: Text(
                        getButtonText(),
                        style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.w500, color: whiteColor),
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        )
      ],
    ).intoPadding(
        padding: const EdgeInsets.only(
      top: 40,
      bottom: 80,
      left: 20,
      right: 20,
    ));
  }

  ///按钮文案
  String getButtonText() {
    if (applyState == MSX_CARD_CARD_NON_APPLIED) {
      return context.l10n().partner_jc_apply_now;
    } else if (applyState == MSX_CARD_CARD_APPLY_SUCCESS) {
      return context.l10n().msx_card_mine_card;
    } else {
      return context.l10n().msx_card_seach_apply_text;
    }
  }

  Widget _cardInfoItem(String title, String value) {
    return ConstrainedBox(
        constraints: const BoxConstraints(
          maxHeight: double.infinity,
          minWidth: double.infinity,
        ),
        child: Padding(
          padding: const EdgeInsets.only(
              top: 12.0, left: 20, right: 20, bottom: 13.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 1,
                child: Text(
                  title,
                  style:
                      context.font14().copyWith(color: const Color(0xFF929296)),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  value,
                  style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.w600,
                      color: whiteColor,
                      height: 1.3),
                  textAlign: TextAlign.right,
                ),
              )
            ],
          ),
        ));
  }

  ///申请jucard
  Widget _applyMSXCard() {
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Image.asset(
            width: double.infinity,
            context.asset(MsximageAsset.assetPngMsxJucardJcLandingLinearGradientBg,
                noDark: true)),
        Container(
          height: 270,
          width: double.infinity,
          padding: const EdgeInsets.only(top: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                context.l10n().msx_card_get_msx_card,
                style: context.font28().copyWith(
                      fontWeight: MSXFontWeightXT.w700,
                      color: whiteColor,
                    ),
              ),
              const SizedBox(
                height: 12,
              ),
              Text(
                context.l10n().msx_card_crypto_spend,
                style: context.font18().copyWith(
                    fontWeight: MSXFontWeightXT.w500, color: threeTextColor),
              ),
              const SizedBox(
                height: 36,
              ),
              Container(
                height: 48,
                width: 156,
                decoration: BoxDecoration(
                  color: context.cvColors().main,
                  borderRadius: BorderRadius.circular(1000),
                ),
                child: InkWell(
                  onTap: () {
                    clickButton();
                  },
                  child: Center(
                    child: Text(
                      getButtonText(),
                      style: context.font14().copyWith(
                          color: context.cvColors().white,
                          fontWeight: MSXFontWeightXT.w500),
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ],
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        if (!_isWaitingLoad && MSXUserInfoManager().isLogin()) _isApplyMSXCard();
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  List<MSXQuestionBean> _getWidgetList() {
    List<MSXQuestionBean> widgetList = [
      // MSXQuestionBean(
      //     title: context.l10n().jucard_landing_question_key1,
      //     content: context.l10n().jucard_landing_question_result1),
      MSXQuestionBean(
          title: context.l10n().msx_card_landing_question_key2,
          content: context.l10n().msx_card_landing_question_result2),
      MSXQuestionBean(
          title: context.l10n().msx_card_landing_question_key3,
          content: context.l10n().msx_card_landing_question_result3),
      MSXQuestionBean(
          title: context.l10n().msx_card_landing_question_key4,
          content: context.l10n().msx_card_landing_question_result4),
      MSXQuestionBean(
          title: context.l10n().msx_card_landing_question_key5,
          content: context.l10n().msx_card_landing_question_result5),
    ];
    return widgetList;
  }
}
