import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXAssetsLimit extends StatefulWidget {
  const MSXAssetsLimit({super.key});

  @override
  State<MSXAssetsLimit> createState() => MSXAssetsLimitState();
}

class MSXAssetsLimitState extends State<MSXAssetsLimit> {
  @override
  void initState() {
    super.initState();
    // 充值引导曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackDepositGuideExposure();
    });
  }

  /// 充值引导曝光埋点
  void _trackDepositGuideExposure() {
    MSXHomeEventsTracker.trackDepositGuideShow();
  }

  /// 充值引导点击埋点
  void _trackDepositGuideClick() {
    MSXHomeEventsTracker.trackDepositGuideClick(buttonName: 'DepositNow');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MSXUIConstants.px_16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(MSXUIConstants.px_12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
              width: MSXUIConstants.px_130,
              height: MSXUIConstants.px_130,
              child: Image.asset(context.assetNoDark(MsximageAsset.assetPngMsxHomeDepositNow))),
          const SizedBox(
            height: MSXUIConstants.px_12,
          ),
          Text(
            context.l10n().home_to_deposit_trade_hint,
            style: context.cvColors().textFirst.s18W600,
          ),
          const SizedBox(
            height: MSXUIConstants.px_16,
          ),
          MSXCommonButton(
            context.l10n().home_deposit_now, 
            height: MSXUIConstants.px_40,
            borderRadius: 20, 
            onTap: () {
            _trackDepositGuideClick(); // 充值引导点击埋点
            pushDepositDialog(context, type: '');
          })
        ],
      ),
    ).intoPadding(
        padding: const EdgeInsets.only(
            left: MSXUIConstants.commonPageMarginPro,
            right: MSXUIConstants.commonPageMarginPro,
            top: MSXUIConstants.commonPageMarginPro));
  }
}
