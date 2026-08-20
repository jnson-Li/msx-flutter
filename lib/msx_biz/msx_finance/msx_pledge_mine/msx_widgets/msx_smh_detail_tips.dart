
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCSMHDetailTipsView extends ConsumerStatefulWidget {
  const MSXJCSMHDetailTipsView({
    super.key,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCSMHDetailTipsViewState();
  }
}

class MSX_JCSMHDetailTipsViewState extends ConsumerState<MSXJCSMHDetailTipsView> {

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 12),
      decoration: BoxDecoration(
        color: context.cvColors().mainA10,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          _oneTipsWidget(value: context.l10n().smh_detail_attention),
          const SizedBox(height: 14,),
          _oneTipsWidget(value: context.l10n().smh_detail_risk_warning),
        ],
      ),
    );
  }

  Widget _oneTipsWidget({
    required String value
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SvgPicture.asset(
          MsximageAsset.assetSvgMsxIconsMainAlert,
          height: 16,
          width: 16,
        ),
        const SizedBox(width: 7,),
        Expanded(
            child: Text(
                value,
                style: context.h4().copyWith(
                  color: context.cvColors().main,
                  fontWeight: FontWeight.w400,
                  height: 1,
                ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )
            )
        ),
      ],
    );
  }


}
