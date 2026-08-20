import 'dart:io';

import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXP2pCommonProblemPage extends StatefulWidget {
  const MSXP2pCommonProblemPage({super.key});

  @override
  State<MSXP2pCommonProblemPage> createState() => MSX_P2pCommonProblemPageState();
}

class MSX_P2pCommonProblemPageState extends State<MSXP2pCommonProblemPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().otc_common_problem),
      body: Column(
        children: [
          // _headerWidget(context),
          SizedBox(
            height: MSXUIConstants.px_20,
          ),
          Expanded(
            child: ListView.builder(itemCount: 10, itemBuilder: _itemBuilder),
          ),
        ],
      ),
    );
  }

  Widget _headerWidget(BuildContext context) {
    final top =
        kJCScreenUtil.statusBarHeight + (Platform.isAndroid ? 50.0 : 44.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -(top),
          left: 0,
          right: 0,
          bottom: 0,
          child: Image.asset(
            context.asset(MsximageAsset.assetWebpMsxP2pQuestionHeadBg, noDark: true),
            fit: BoxFit.cover,
          ),
        ),
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n().otc_common_problem,
                      style: context.h1().copyWith(
                          color: context.cvColors().textIconStaticPrimaryBlack),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 10,
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(10)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    return MSX_FAQItemWidget(index: index);
  }
}

class MSX_FAQItemWidget extends StatefulWidget {
  const MSX_FAQItemWidget({required this.index});

  final int index;

  @override
  State<MSX_FAQItemWidget> createState() => MSX_FAQItemWidgetState();
}

class MSX_FAQItemWidgetState extends State<MSX_FAQItemWidget> {
  bool _isFold = true;

  @override
  Widget build(BuildContext context) {
    String title;
    String content;
    String? clickText;
    switch (widget.index) {
      case 0:
        title = context.l10n().otc_help_center_title_one;
        content = context.l10n().otc_help_center_content_one;
        break;
      case 1:
        title = context.l10n().otc_help_center_title_two;
        content = context
            .l10n()
            .otc_help_center_content_two
            .format([context.l10n().otc_click_c2c_authentication]);
        clickText = context.l10n().otc_click_c2c_authentication;
        break;
      case 2:
        title = context.l10n().otc_help_center_title_three;
        content = context
            .l10n()
            .otc_help_center_content_three
            .format([context.l10n().otc_click_c2c_trade_guide]);
        clickText = context.l10n().otc_click_c2c_trade_guide;
        break;
      case 3:
        title = context.l10n().otc_help_center_title_four;
        content = context.l10n().otc_help_center_content_four;
        break;
      case 4:
        title = context.l10n().otc_help_center_title_five;
        content = context.l10n().otc_help_center_content_five;
        break;
      case 5:
        title = context.l10n().otc_help_center_title_six;
        content = context.l10n().otc_help_center_content_six;
        break;
      case 6:
        title = context.l10n().otc_help_center_title_seven;
        content = context
            .l10n()
            .otc_help_center_content_seven
            .format([context.l10n().otc_click_kyc_authentication]);
        clickText = context.l10n().otc_click_kyc_authentication;
        break;
      case 7:
        title = context.l10n().otc_help_center_title_eight;
        content = context.l10n().otc_help_center_content_eight;
        break;
      case 8:
        title = context.l10n().otc_help_center_title_nine;
        content = context.l10n().otc_help_center_content_nine;
        break;
      case 9:
        title = context.l10n().otc_help_center_title_ten;
        content = context.l10n().otc_help_center_content_ten;
        break;
      default:
        title = '';
        content = '';
        break;
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMargin),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isFold = !_isFold;
              });
            },
            child: Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: context.font14().copyWith(
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst),
                    ),
                  ),
                  SvgPicture.asset(
                      context.asset(
                          _isFold
                              ? MsximageAsset.assetSvgMsxP2pFiatQuestionUp
                              : MsximageAsset.assetSvgMsxP2pFiatQuestionDown,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().iconFillColor, BlendMode.srcATop)),
                ],
              ),
            ),
          ),
          Offstage(
            offstage: _isFold,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: EasyRichText(
                      content,
                      patternList: clickText != null
                          ? [
                              EasyRichTextPattern(
                                targetString: clickText,
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () {
                                    switch (widget.index) {
                                      case 1:
                                        // MSXLoading.show();
                                        // MSXP2pRepository()
                                        //     .getP2PRegisterPdf()
                                        //     .then((value) {
                                        //   MSXLoading.dismiss();
                                        //   if (value != null) {
                                        //     // pushToWebView(url: value);
                                        //     final url = MSXZendeskHelper
                                        //         .getZendeskPathUrlWith(
                                        //             MSXZendeskHelper
                                        //                 .c2cMerchantCertification);
                                        //     pushToWebView(url: url);
                                        //   }
                                        // }).onError((error, stackTrace) {
                                        //   MSXLoading.dismiss();
                                        //   logger.e(error.toString());
                                        // });
                                        final url =
                                            MSXZendeskHelper.getZendeskPathUrlWith(
                                                MSXZendeskHelper
                                                    .c2cMerchantCertification);
                                        pushToWebView(url: url);
                                        break;
                                      case 2:
                                        final url =
                                            MSXZendeskHelper.getZendeskPathUrlWith(
                                                MSXZendeskHelper.c2cTradingGuide);
                                        pushToWebView(url: url);
                                        break;
                                      case 6:
                                        final url =
                                            MSXZendeskHelper.getZendeskPathUrlWith(
                                                MSXZendeskHelper
                                                    .kycCertificationGuide);
                                        pushToWebView(url: url);
                                        break;
                                      default:
                                        break;
                                    }
                                  },
                                style: context.font12().copyWith(
                                      color: context.cvColors().main,
                                      decoration: TextDecoration.underline,
                                    ),
                              ),
                            ]
                          : null,
                      defaultStyle: context.font12().copyWith(
                          height: 1.2,
                          color: context.cvColors().textSecond),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
