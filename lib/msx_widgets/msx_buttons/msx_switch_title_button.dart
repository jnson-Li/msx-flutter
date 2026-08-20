
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCSwitchTitleButton extends StatefulWidget {

  // 默认选择第几个标题
  final int index;
  //
  final List<String> titles;
  //
  final ValueChanged<int>? onChanged;
  //
  final double width;
  //
  final double height;
  //
  final TextStyle? style;

  const MSXJCSwitchTitleButton({
    super.key,
    required this.titles,
    this.onChanged,
    this.index = 0,
    required this.width,
    required this.height,
    this.style,
  });

  @override
  State<MSXJCSwitchTitleButton> createState() => MSXJCSwitchTitleButtonState();
}

class MSXJCSwitchTitleButtonState extends State<MSXJCSwitchTitleButton> {

  late int _index = 0;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    setState(() {
      if (widget.index >= widget.titles.length) {
        _index = 0;
      } else {
        _index = widget.index;
      }
    });
  }

  void updateIndex({required int index}) {
    setState(() {
      _index = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    String title = "";
    if (widget.titles.isNotEmpty) {
      title = widget.titles[_index];
    }
    return InkWell(
      onTap: () {
        int next = _index + 1;
        if (next >= widget.titles.length) {
          next = 0;
        }
        setState(() {
          _index = next;
        });
        widget.onChanged?.call(_index);
      },
      child: Container(
        width: widget.width - 2,
        height: widget.height - 2,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.cvColors().bgThird,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AutoSizeText(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: widget.style ?? context.font14().medium().copyWith(
                  height: 1,
                  color: context.cvColors().textFirst,
                ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )
            ),
            const SizedBox(width: 4,),
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsSwitchIcon, noDark: true),
              width: 16,
              height: 16,
            ),
          ],
        ),
      ),
    );
  }
}