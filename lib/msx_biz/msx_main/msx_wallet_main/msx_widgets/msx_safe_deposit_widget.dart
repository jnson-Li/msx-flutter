
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_untils/msx_zendesk_helper.dart';

/**
 * 充值安全
 */
class MSXSafeDepositWidget extends StatefulWidget{
  const MSXSafeDepositWidget({super.key});
  @override
  State<MSXSafeDepositWidget> createState() => MSXSafeDepositWidgetState();
}

class MSXSafeDepositWidgetState extends State<MSXSafeDepositWidget> {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: (){
        String url = MSXZendeskHelper.getZendeskPathUrlWith(MSXZendeskHelper.SAFE_GUIDE);
        pushToWebView(url: url);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.commonPageMarginPro,horizontal: MSXUIConstants.commonPageMarginPro),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: context.cvColors().borderSubtle,
                width: 1.0
            )
        ),

        child: Row(
          children: [
            Expanded(
              flex: 66,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n().wallet_safe_hint_title,style: context.cvColors().textFirst.s14W500,),
                  SizedBox(height: 8,),
                  Text(context.l10n().wallet_safe_hint_content,style: context.cvColors().textThird.s12W400,),
                  SizedBox(height: 8,),
                  Row(children: [
                    Text(context.l10n().more,style: context.cvColors().textFirst.s14W500,),
                    SizedBox(width: 4,),
                    SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxWalletsWalletRechargeNext,noDark: true),
                     colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
                    ),
                  ],)
                ],),
            ),
            Expanded(
              flex: 34,
              child: SizedBox(
                  width: 64,
                  height: 64,
                  child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxWalletsWalletRechargeSafe))
              )
            )
          ],
        ),
      ),
    );
  }
}