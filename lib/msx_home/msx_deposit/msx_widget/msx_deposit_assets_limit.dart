import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 190,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 23),
              child: SizedBox(
                width: 262,
                height: 153,
                child: Image.asset(
                  'assets/msxImage/msx_home_deposit_guide.png',
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n().home_to_deposit_trade_hint,
                style: context.cvColors().textFirst.s24W600.copyWith(height: 1.3),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              MSXCommonButton(
                context.l10n().wallet_recharge,
                height: 48,
                borderRadius: 999,
                onTap: () {
                  _trackDepositGuideClick();
                  pushDepositDialog(context, type: '');
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
