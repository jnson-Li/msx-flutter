import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXRankingListTitleView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().qutoa_symbol_name,
                  style: context.cvColors().textThird.s10W400,
                ),
                Text(
                  context.l10n().last_price,
                  style: context.cvColors().textThird.s10W400,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 80,
            alignment: Alignment.centerRight,
            child: Text(
              context.l10n().futures_sliderSortViewChange,
              style: context.cvColors().textThird.s10W400,
            ),
          ),
        ],
      ),
    );
  }



}