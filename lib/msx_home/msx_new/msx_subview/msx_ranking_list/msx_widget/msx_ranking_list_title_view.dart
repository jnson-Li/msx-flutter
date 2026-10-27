import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXRankingListTitleView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    context.l10n().qutoa_symbol_name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
                Text(
                  context.l10n().last_price,
                  style: context.cvColors().textThird.s12W400,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 76,
            alignment: Alignment.centerRight,
            child: Text(
              context.l10n().futures_sliderSortViewChange,
              style: context.cvColors().textThird.s12W400,
            ),
          ),
        ],
      ),
    );
  }
}
