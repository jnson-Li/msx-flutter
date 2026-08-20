import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';

const double kProgressWidth = 15;
const double kProgressHeight = 2;

class MSXJCPoSStakingCell extends ConsumerStatefulWidget {
  const MSXJCPoSStakingCell({
    super.key,
    required this.title,
    required this.value,
    required this.iconPath,
    this.item,
    this.top = 0,
  });

  //
  final double top;
  //
  final MSXJCFinanceProductItem? item;
  //
  final String? iconPath;
  //
  final String title;
  //
  final String value;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCPoSStakingCellState();
  }
}

class MSX_JCPoSStakingCellState extends ConsumerState<MSXJCPoSStakingCell> {
  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    return Container(
      height: 56,
      margin: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: widget.top > 0 ? 0 : 10,
          top: widget.top
      ),
      padding: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.cvColors().divideSecondLine, width: 1)
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: MSXJCNetWorkImage(
              widget.iconPath ?? "",
              isCircle: true,
              fit: BoxFit.fill,
              // placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
            ),
          ),
          Expanded(
              child: Container(
            margin: const EdgeInsets.only(left: 6),
            alignment: Alignment.centerLeft,
            child: Text(widget.title,
                textAlign: TextAlign.left,
                style: context.h7().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500,
                      height: 1,
                    ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
          )),
          Container(
            alignment: Alignment.centerRight,
            child: Text(widget.value,
                textAlign: TextAlign.right,
                style: context.h3().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500,
                      height: 1,
                    ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
          )
        ],
      ),
    );
  }
}

class MSXJCPoSStakingCellShimmer extends StatelessWidget {
  const MSXJCPoSStakingCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 10),
      padding: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: context.cvColors().inputBackground, width: 1)),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: context.cvColors().white,
              borderRadius: BorderRadius.circular(22),
            ),
          ).intoShimmer(context),
          const SizedBox(width: 6),
          Container(width: 80, height: 12, color: context.cvColors().white)
              .intoShimmer(context),
          const Expanded(child: SizedBox()),
          Container(width: 80, height: 12, color: context.cvColors().white)
              .intoShimmer(context),
        ],
      ),
    );
  }
}
