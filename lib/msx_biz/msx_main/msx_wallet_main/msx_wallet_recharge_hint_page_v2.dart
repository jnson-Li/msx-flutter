import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_safe_deposit_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_deposit/msx_controller/msx_home_deposit_guide_controller.dart';
import 'package:msx/msx_untils/msx_common_url.dart';

/// 展示判断与跳转仍复用现网 Controller / Visibility 门控，
class MSXWalletRechargeHintPageV2 extends StatefulWidget {
  const MSXWalletRechargeHintPageV2({super.key});

  @override
  State<MSXWalletRechargeHintPageV2> createState() =>
      MSXWalletRechargeHintPageV2State();
}

class MSXWalletRechargeHintPageV2State
    extends State<MSXWalletRechargeHintPageV2> {
  late final MSXHomeDepositGuideController _mController;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<MSXHomeDepositGuideController>()) {
      _mController = Get.put(MSXHomeDepositGuideController(), permanent: true);
      _mController.requestServerTimeAndDepositActive();
    } else {
      _mController = Get.find<MSXHomeDepositGuideController>();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
            child: Column(
              children: [
                _buildDepositHero(context),
                Visibility(
                  visible:
                      _mController.pageType.value == HOME_HEAD_DEPOSIT_GUIDE,
                  child: Padding(
                    padding: const EdgeInsets.only(
                        top: MSXUIConstants.commonPageMarginPro),
                    child: _buildGuideCard(context),
                  ),
                ),
                const SizedBox(height: MSXUIConstants.commonPageMarginPro),
                const MSXSafeDepositWidget(),
              ],
            ),
          ),
        ));
  }

  /// 顶部引导区：保险柜插图、主标题、全宽充值按钮。
  Widget _buildDepositHero(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: MSXUIConstants.px_200,
          width: double.infinity,
          child: Center(
            child: SizedBox(
              width: MSXUIConstants.px_150,
              height: MSXUIConstants.px_150,
              child: Image.asset(
                context.assetNoDark(
                    MsximageAsset.assetPngMsxWalletsOverviewEmptyDeposit),
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
        Text(
          context.l10n().wallet_crypto_journey_begins_here,
          textAlign: TextAlign.center,
          style: context.cvColors().textFirst.s20W600,
        ),
        const SizedBox(height: MSXUIConstants.commonPageMarginPro),
        MSXCommonButton(
          context.l10n().wallet_recharge,
          height: MSXUIConstants.px_40,
          borderRadius: 999,
          textSize: MSXUIConstants.textSize14,
          btnStyle: MSXCommonButtonStyle.black,
          onTap: () {
            pushDepositDialog(context);
          },
        ),
      ],
    );
  }

  /// 充值引导卡片：首次充值任务 + 新手指南，跳转与现网一致。
  Widget _buildGuideCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: Border.all(color: context.cvColors().borderSubtle, width: 1.0),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              final wealCenterUrl =
                  MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUrl);
              pushToWebView(url: wealCenterUrl);
            },
            child: _rechargeGuideItem(
              MsximageAsset.assetSvgMsxWalletsWalletGift,
              context.l10n().wallet_first_deposit,
              context.l10n().wallet_first_deposit_prize.format(
                  ['${_mController.getDepositRaward()}$DEPOSIT_MAX_VALUE']),
              '${_mController.getDepositRaward()}$DEPOSIT_MAX_VALUE',
              showChevron: false,
            ),
          ),
          MSXCommonDividerLine(
            color: context.cvColors().borderSubtle,
            lineHeight: 1.0,
          ),
          InkWell(
            onTap: () {
              final wealCenterUrl =
                  MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.DEPOSIT_GUIDE);
              pushToWebView(url: wealCenterUrl);
            },
            child: _rechargeGuideItem(
              MsximageAsset.assetSvgMsxWalletsWalletBook,
              context.l10n().wallet_guide,
              context.l10n().wallet_usd_deposit,
              '',
              showChevron: true,
            ),
          ),
        ],
      ),
    );
  }

  /// 充值引导子项：首充行无箭头，指南行保留右箭头。
  Widget _rechargeGuideItem(
    String icon,
    String title,
    String content,
    String key, {
    required bool showChevron,
  }) {
    return Row(
      children: [
        SvgPicture.asset(
          width: MSXUIConstants.px_24,
          height: MSXUIConstants.px_24,
          context.asset(icon, noDark: true),
          colorFilter:
              ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.cvColors().textThird.s12W400,
              ),
              const SizedBox(height: 4),
              _getHighlightText(content, key),
            ],
          ).intoPadding(padding: const EdgeInsets.symmetric(vertical: 8)),
        ),
        if (showChevron)
          SvgPicture.asset(
            width: 18,
            height: 18,
            context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                noDark: true),
            colorFilter:
                ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
          ),
      ],
    );
  }

  Widget _getHighlightText(String text, String keyword) {
    final TextStyle normalStyle = context.cvColors().textFirst.s14W500;
    final TextStyle highlightStyle = context.cvColors().textSuccess.s14W500;
    if (keyword.isEmpty || !text.contains(keyword)) {
      return Text(text, style: normalStyle);
    }

    final List<TextSpan> spans = [];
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
