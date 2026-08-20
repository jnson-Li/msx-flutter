
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_ex/msx_build_context_ex.dart';

void showDropdownListDialog({
  required BuildContext context,
  required int selectedIndex,
  double? top,
  double? width,
  double? left,
  required ValueChanged<MSXFuturesOrderType> onChanged}) {
    showDialog(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.transparent, builder: (context) {
      return Stack(
        children: [
          Positioned(
            width: width,
            top: top,
            left: left ?? 16,
            child: MSXJCFuturesDropdownListDialog(
              selectedIndex: selectedIndex,
              onChanged: (value) {
                onChanged.call(value);
              },
            ),
          )
        ],
      );
    }
  );
}

class MSXJCFuturesDropdownListDialog extends StatelessWidget {

  const MSXJCFuturesDropdownListDialog({
    super.key,
    this.selectedIndex = 0,
    required this.onChanged,
  });

  final int selectedIndex;
  ///
  final ValueChanged<MSXFuturesOrderType> onChanged;

  @override
  Widget build(BuildContext context) {
    ///
    List<MSXFuturesOrderType> dropdownList = MSXFuturesOrderType.values;
    ///
    List<Widget> dropdownListItems = [];
    for(var index = 0; index < dropdownList.length; index++){
      dropdownListItems.add(
          getTypeItem(context, dropdownList[index])
      );
    }

    return Container(
      width: double.infinity,
      height: 130,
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

  Widget getTypeItem(BuildContext context, MSXFuturesOrderType type) {
    return InkWell(
      onTap: () {
        onChanged.call(type);
        context.safePop();
        // Navigator.of(context).pop();
      },
      child: Container(
        height: 30,
        width: double.infinity,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 10, right: 10),
        child: Text(
          type.showText(context),
          style: context.h4().copyWith(color: selectedIndex == type.index ? context.cvColors().main : context.cvColors().blackWhiteA80),
        ),
      ),
    );
  }
}
