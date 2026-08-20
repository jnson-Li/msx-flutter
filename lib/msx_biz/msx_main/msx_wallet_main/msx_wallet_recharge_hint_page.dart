import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_safe_deposit_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';

import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_deposit/msx_controller/msx_home_deposit_guide_controller.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';


class MSXWalletRechargeHintPage extends StatefulWidget {
  const MSXWalletRechargeHintPage({super.key});

  @override
  State<MSXWalletRechargeHintPage> createState() =>
      MSXWalletRechargeHintPageState();
}

class MSXWalletRechargeHintPageState
    extends State<MSXWalletRechargeHintPage> {
  late final MSXHomeDepositGuideController _mController;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<MSXHomeDepositGuideController>()) {
      _mController =
          Get.put(MSXHomeDepositGuideController(), permanent: true);
      _mController.requestServerTimeAndDepositActive();
    } else {
      _mController = Get.find<MSXHomeDepositGuideController>();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => Column(
      children: [
        SizedBox(
          width: 128,
          height: 128,
          child: Image(
              image: AssetImage(
            context.assetNoDark(MsximageAsset.assetPngMsxHomeDepositNow),
          )),
        ),
        SizedBox(
          height: 12,
        ),
        Text(
          textAlign: TextAlign.center,
          context.l10n().wallet_recharge_hint,
          style: context.cvColors().textFirst.s18W500,
        ),
        SizedBox(
          height: 20,
        ),
        MSXCommonButton(
          context.l10n().wallet_recharge,
          height: 40,
          onTap: (){
            pushDepositDialog(context);
          },
        ),
        ///有充值引导才显示
        Visibility(
          visible: _mController.pageType.value == HOME_HEAD_DEPOSIT_GUIDE,
          child: Padding(
            padding: const EdgeInsets.only(top: MSXUIConstants.commonPageMarginPro),
            child:  Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  border: Border.all(
                      color: context.cvColors().borderSubtle, width: 1.0)),
              child: Column(
                children: [
                  InkWell(
                    onTap: (){
                      String wealCenterUrl =
                      MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUrl);
                      pushToWebView(url: wealCenterUrl);
                    },
                    child: _rechargeGuideItem(
                        MsximageAsset.assetSvgMsxWalletsWalletGift,
                        context.l10n().wallet_first_deposit,
                        context
                            .l10n()
                            .wallet_first_deposit_prize
                            .format(['${_mController.getDepositRaward()}${DEPOSIT_MAX_VALUE}']),
                        '${_mController.getDepositRaward()}${DEPOSIT_MAX_VALUE}'),
                  ),
                  MSXCommonDividerLine(
                    color: context.cvColors().bgSecond,
                    lineHeight: 1.0,
                  ),
                  InkWell(
                    onTap: (){
                      String wealCenterUrl =
                      MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.DEPOSIT_GUIDE);
                      pushToWebView(url: wealCenterUrl);
                    },
                    child: _rechargeGuideItem(
                        MsximageAsset.assetSvgMsxWalletsWalletBook,
                        context.l10n().wallet_guide,
                        context.l10n().wallet_usd_deposit,
                        ''),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          height: MSXUIConstants.commonPageMarginPro,

        ),
        // MSXSafeDepositWidget(),
      ],
    ).intoPadding(padding: const EdgeInsets.only(top: MSXUIConstants.px_40, left: MSXUIConstants.commonPageMarginPro, right: MSXUIConstants.commonPageMarginPro)));
  }

  ///充值引导子项
  Widget _rechargeGuideItem(
      String icon, String title, String content, String key) {
    return Row(
      children: [
        SvgPicture.asset(
          width: MSXUIConstants.px_24,
          height: MSXUIConstants.px_24,
          context.asset(icon, noDark: true),
          colorFilter:
              ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
        ),
        SizedBox(
          width: 12,
        ),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: context.cvColors().textThird.s12W400,
            ),
            SizedBox(
              height: 4,
            ),
            _getHighlightText(content, key),
          ],
        ).intoPadding(padding: const EdgeInsets.symmetric(vertical: 16))),
        SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxWalletsRechargeToRight,
              noDark: true),
          colorFilter:
              ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
        )
      ],
    );
  }

  Widget _getHighlightText(String text, String keyword) {
    TextStyle? normalStyle = context.cvColors().textFirst.s14W500;
    TextStyle? highlightStyle = context.cvColors().main.s14W500;
    if (keyword.isEmpty || !text.contains(keyword)) {
      return Text(text, style: normalStyle);
    }

    List<TextSpan> spans = [];
    int start = 0;
    int index;

    while ((index = text.indexOf(keyword, start)) != -1) {
      if (index > start) {
        spans.add(
            TextSpan(text: text.substring(start, index), style: normalStyle));
      }
      spans.add(TextSpan(text: keyword, style: highlightStyle));
      start = index + keyword.length;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: normalStyle));
    }

    return RichText(
      text: TextSpan(children: spans),
    );
  }
}
