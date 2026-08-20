import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_alert.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/main.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsRechargeQuestion extends StatefulWidget {
  const MSXWalletsRechargeQuestion(
      {super.key, required this.currency, required this.chainID});

  final String currency;
  final String chainID;

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsRechargeQuestion();
  }
}

class MSX_WalletsRechargeQuestion extends State<MSXWalletsRechargeQuestion> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().recharge_fast_question),
      body: SizedBox(
        height: MediaQuery.of(context).size.height,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: getChilds(),
          ),
        ),
      ),
    );
  }

  List<Widget> getChilds() {
    List<String> titles = [
      context.l10n().recharge_fast_question_list_one,
      context.l10n().recharge_fast_question_list_two,
      context.l10n().recharge_fast_question_list_three,
      context.l10n().recharge_fast_question_list_four,
      // context.l10n().recharge_fast_question_list_five
    ];
    List<Widget> list = [];
    for (int i = 0; i < titles.length; i++) {
      list.add(getItem(titles[i], i));
    }
    // list.add(getContent());
    return list;
  }

  Widget getItem(String title, int index) {
    String lan = MSXAppInfoManager().getZendeskLang();
    List<String> urls = [
      'https://jcwork.zendesk.com/hc/$lan/articles/900002125523-%E5%A6%82%E4%BD%95%E5%85%85%E5%B9%A3',
      'https://jcwork.zendesk.com/hc/$lan/articles/4415458792729-%E5%85%85%E5%80%BC%E4%B8%8D%E5%88%B0%E8%B3%AC',
      'https://jcwork.zendesk.com/hc/$lan/articles/4415538844313-%E5%85%85%E5%80%BC%E9%8C%AF%E8%AA%A4%E6%83%85%E6%B3%81%E5%8C%AF%E7%B8%BD',
      'https://jcwork.zendesk.com/hc/$lan/articles/5726126746265-JC-COM%E9%97%9C%E6%96%BC%E5%85%85%E9%8C%AF-%E4%B8%8B%E6%9E%B6%E5%B9%A3%E7%A8%AE%E8%B2%BB%E7%94%A8%E6%94%B6%E5%8F%96%E8%AA%AA%E6%98%8E',
      // 'https://jcwork.zendesk.com/hc/$lan/articles/20658631073945',
    ];
    return InkWell(
      onTap: () {
        String url = urls[index];
        // hostAppRepository.hostAppInfoApi.navigateWebView("push", hostUUID, url);
        pushToWebView(url: url);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        child: Text(
          title,
          style: context.font14().copyWith(
              fontWeight: MSXUIConstants.fontWeight500,
              color: context.cvColors().textFirst),
        ),
      ),
    );
  }

  Widget getContent() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 20),
      child: Stack(
        children: [
          InkWell(
            onTap: () {
              String chainId = widget.chainID;
              String coin = widget.currency;

              context.push(MSXWalletsRouters.rechargeApplyFast(coin, chainId));
            },
            child: Container(
              padding: const EdgeInsets.only(
                  left: 16, top: 16, right: 16, bottom: 16),
              color: context.cvColors().mainA10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          context.l10n().recharge_fast_apply,
                          style: context
                              .h3()
                              .copyWith(fontWeight: MSXFontWeightXT.medium),
                        ),
                      ),
                      const SizedBox(
                        width: 5,
                      ),
                      InkWell(
                        onTap: () {
                          showBasicDialog(
                            context: context,
                            title: context.l10n().jc_reminder,
                            content:
                                context.l10n().recharge_fast_not_receive_title,
                            positiveText: context.l10n().confirm,
                            positiveOnPressed: () {
                              context.pop();
                            },
                          );
                        },
                        child: SvgPicture.asset(
                            width: 16,
                            height: 16,
                            context.asset(
                                MsximageAsset.assetSvgMsxWalletsApplyRechargeQuestion)),
                      )
                    ],
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  SvgPicture.asset(
                      width: 37,
                      height: 17,
                      MsximageAsset.assetSvgMsxWalletsRechargeApplyToRight)
                ],
              ),
            ),
          ),
          Positioned(
              top: 0,
              bottom: 0,
              right: 16,
              child: SvgPicture.asset(
                  width: 56,
                  height: 51,
                  context
                      .asset('assets/wallets/wallets_recharge_apply_icon.svg')))
        ],
      ),
    );
  }
}
