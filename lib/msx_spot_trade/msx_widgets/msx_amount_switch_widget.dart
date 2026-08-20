import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

class MSXAmountSwitchWidget extends StatefulWidget {
  const MSXAmountSwitchWidget({super.key, required this.onSelect,this.index});

  final ValueChanged<int> onSelect;

  final int? index;

  @override
  State<MSXAmountSwitchWidget> createState() => MSXAmountSwitchWidgetState();
}

class MSXAmountSwitchWidgetState extends State<MSXAmountSwitchWidget> {
  int? selectIndex;

  @override
  Widget build(BuildContext context) {
    return _getBody();
  }

  Widget _getBody() {
    return Row(
      children: [
        Expanded(child: _getItem(0, title: context.l10n().full_warehouse)),//全仓
        const SizedBox(width: 12),
        Expanded(child: _getItem(1, title: '1/2')),
        const SizedBox(width: 12),
        Expanded(child: _getItem(2, title: '1/3')),
        const SizedBox(width: 12),
        Expanded(child: _getItem(3, title: '1/4')),
      ],
    );
  }

  Widget _getItem(int index, {required String title}) {
    return InkWell(
      onTap: () {
          setState(() {
            selectIndex = index;
          });
          widget.onSelect.call(index+1);
      },
      child: Container(
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: index == (widget.index ?? 0) - 1
                ? context.cvColors().mainA10
                : context.cvColors().bgIconBg,
            borderRadius: BorderRadius.circular(5)),
        child: Text(title,
            style: context.h4().copyWith(
                color: index == (widget.index ?? 0) - 1
                    ? context.cvColors().main
                    : context.cvColors().textDisable)),
      ),
    );
  }
}
