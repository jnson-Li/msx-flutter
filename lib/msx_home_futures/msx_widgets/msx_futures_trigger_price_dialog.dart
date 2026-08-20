import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

void showTriggerPriceDialog(
    {required BuildContext context,
    required MSXJCCoinSelectedPrice coinSelectedPrice,
    double? top,
    double? width,
    double? left,
    required ValueChanged<MSXJCCoinSelectedPrice> onChanged}) {
  showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (context) {
        return Stack(
          children: [
            Positioned(
              width: width,
              top: top,
              left: left,
              child: MSXJCFuturesTriggerPriceDialog(
                coinSelectedPrice: coinSelectedPrice,
                onChanged: (value) {
                  onChanged.call(value);
                },
              ),
            )
          ],
        );
      });
}

class MSXJCFuturesTriggerPriceDialog extends StatelessWidget {
  const MSXJCFuturesTriggerPriceDialog({
    super.key,
    required this.coinSelectedPrice,
    required this.onChanged,
  });

  ///
  final MSXJCCoinSelectedPrice coinSelectedPrice;

  ///
  final ValueChanged<MSXJCCoinSelectedPrice> onChanged;

  @override
  Widget build(BuildContext context) {
    ///
    List<MSXJCCoinSelectedPrice> dropdownList = MSXJCCoinSelectedPrice.values;

    ///
    List<Widget> dropdownListItems = [];
    for (var index = 0; index < dropdownList.length; index++) {
      /// 删除指数价格
      if (dropdownList[index] != MSXJCCoinSelectedPrice.INDEX) {
        dropdownListItems.add(getTypeItem(context, dropdownList[index]));
      }
    }

    return Container(
      width: double.infinity,
      height: 5 + kDropdownListHeight * 2 + 5,
      padding: const EdgeInsets.only(top: 5, bottom: 5),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.all(Radius.circular(3)),
        boxShadow: [
          BoxShadow(
            color: context.cvColors().blackWhiteA8,
            blurRadius: 2, //阴影模糊程度
            spreadRadius: 2, //阴影扩散程度
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: dropdownListItems,
      ),
    );
  }

  Widget getTypeItem(BuildContext context, MSXJCCoinSelectedPrice type) {
    return InkWell(
      onTap: () {
        onChanged.call(type);
        Navigator.of(context).pop();
      },
      child: Container(
        height: 30,
        width: double.infinity,
        alignment: Alignment.center,
        child: Text(
          type.shortTitle(context),
          textAlign: TextAlign.center,
          style: context.h4().copyWith(
              color: coinSelectedPrice == type
                  ? context.cvColors().main
                  : context.cvColors().blackWhiteA80),
        ),
      ),
    );
  }
}
