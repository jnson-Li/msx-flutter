import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

class MSXFuturesTypeSelectWidget extends StatelessWidget {
  const MSXFuturesTypeSelectWidget(
      {super.key, required this.selectIndex, required this.onChanged});

  final int selectIndex;

  final ValueChanged<int> onChanged;


  Widget _obtainItem(BuildContext context, {required int index}) {
    String itemName = '';
    switch (index) {
      case 0:
        itemName = context.l10n().all;//全部
        break;
      case 1:
        itemName = context.l10n().flutter_futures_contract_swap;//永续
        break;
      case 2:
        itemName = context.l10n().flutter_futures_contract_delivery;//交割
        break;
      default:
    }

    return InkWell(
      onTap: (){
        onChanged(index);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        alignment: Alignment.center,
        height: 33,
        child: Text(itemName,
            style: context.h8().copyWith(
              fontWeight: MSXFontWeightXT.medium,
                color: index == selectIndex
                    ? context.cvColors().main
                    : context.cvColors().textDisable)),
      ),
    );
  }

  Widget _obtainBody(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().blackWhiteA8,
          ),
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(3)),
      child: Column(
        children: [
          _obtainItem(context, index: 0),
          _obtainItem(context, index: 1),
          // _getItem(context, index: 2),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _obtainBody(context);
  }

}
