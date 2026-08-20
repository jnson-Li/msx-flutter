import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXEventSectionWidget extends StatefulWidget {
  const MSXEventSectionWidget({
    super.key,
    required this.callback,
    required this.itemList,
    required this.height,
    this.borderWidth,
    this.textStyle,
    this.selectedIndex = -1
  });

  final Function(int index, String value) callback;
  final List<String> itemList;
  final TextStyle? textStyle;
  final double? borderWidth;
  final double height;
  final int? selectedIndex;

  @override
  State<MSXEventSectionWidget> createState() => MSXEventSectionWidgetState();
}

class MSXEventSectionWidgetState extends State<MSXEventSectionWidget> {
  int _selectedIndex = -1;

  @override
  void initState() {
    _selectedIndex = widget.selectedIndex ?? -1;
    super.initState();
  }

  @override
  void didUpdateWidget(covariant MSXEventSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    final children = widget.itemList.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      
      return Expanded(
        child: InkWell(
          onTap: () {
            widget.callback(index, item);
            setState(() {
              _selectedIndex = index;
            });
          },
          child: Container(
            alignment: Alignment.center,
            height: widget.height,
            margin: EdgeInsets.only(left: index == 0 ? 0 : 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                width: widget.borderWidth ?? 0.5,
                color: _selectedIndex == index
                    ? context.cvColors().textFirst
                    : context.cvColors().borderStrong,
              ),
            ),
            child: Text(
              item,
              style: widget.textStyle ?? context.cvColors().textFirst.s12W400,
            ),
          ),
        ),
      );
    }).toList();

    return Row(children: children);
  }
}