import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

typedef WalletsWithdrawChangeTypeCallBack = Function(int index);

class MSXWalletsWithdrawChangeType extends StatefulWidget {
  final List<String> titles;
  final double height;
  final WalletsWithdrawChangeTypeCallBack callBack;
  const MSXWalletsWithdrawChangeType(
      {super.key,
      required this.titles,
      required this.height,
      required this.callBack});

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsWithdrawChangeType();
  }
}

class MSX_WalletsWithdrawChangeType extends State<MSXWalletsWithdrawChangeType> {
  int? selectIndex;

  @override
  void initState() {
    super.initState();

    selectIndex = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          color: context.cvColors().inputBackground),
      child: Row(
        children: _getChilds(),
      ),
    );
  }

  List<Widget> _getChilds() {
    List<Widget> list = [];

    for (int i = 0; i < widget.titles.length; i++) {
      String title = widget.titles[i];
      list.add(getTitleItem(title, i));
    }
    return list;
  }

  Widget getTitleItem(String title, int index) {
    return Expanded(
        child: InkWell(
      onTap: () {
        setState(() {
          selectIndex = index;
          widget.callBack(index);
        });
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 2, top: 2, bottom: 2),
        child: Container(
          decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              color: index == selectIndex
                  ? context.cvColors().bgFirst
                  : null),
          child: Center(
            child: Text(
              title,
              style: context.h3().copyWith(
                  color: index == selectIndex
                      ? context.cvColors().main
                      : context.cvColors().textDisable,
                  fontWeight: MSXFontWeightXT.medium),
            ),
          ),
        ),
      ),
    ));
  }
}
