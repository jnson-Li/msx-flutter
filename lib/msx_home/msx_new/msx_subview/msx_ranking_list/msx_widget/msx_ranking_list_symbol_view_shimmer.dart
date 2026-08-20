import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_image.dart';

class MSXRankingListSymbolViewShimmer extends StatelessWidget {
  MSXRankingListSymbolViewShimmer({
    super.key,});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildSpotSymbolWidget(context),
                _buildPriceWidget(context),
              ],
            ),
          ),
          const SizedBox(width: 16),
          _changeWidget(context),
        ],
      ),
    );
  }

  Widget _buildSpotSymbolWidget(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('***', style: context.cvColors().textFirst.s12W600),
        Text('/****', style: context.cvColors().textThird.s12W600)
      ],
    ).intoShimmer(context);
  }


  Widget _buildPriceWidget(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '*******',
            maxLines: 1,
            textAlign: TextAlign.end,
            style: context.cvColors().textFirst.s12W500,
          ).intoShimmer(context),
          Text(
            '*******',
            style: context.cvColors().textThird.s12W500,
          ).intoShimmer(context),
        ],
      ),
    );
  }

  /// 涨跌幅
  Widget _changeWidget(BuildContext context) {
    return Container(
      width: 80,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: context.cvColors().positive,
      ),
    ).intoShimmer(context);
  }
}
