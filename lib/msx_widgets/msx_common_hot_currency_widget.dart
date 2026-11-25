import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

typedef TapCallBack = void Function(String);

class MSXCommonHotCurrency extends StatelessWidget {
  final List<String> titles;
  final TapCallBack callBack;
  final double spacing;
  final double runSpacing;

  const MSXCommonHotCurrency(
      {super.key,
      required this.titles,
      required this.spacing,
      required this.runSpacing,
      required this.callBack});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing, // 主轴(水平)方向间距
      runSpacing: runSpacing, // 纵轴（垂直）方向间距
      alignment: WrapAlignment.start,
      children: _buildList(context),
    );
  }

  List<Widget> _buildList(BuildContext context) {
    List<Widget> list = [];
    for (int i = 0; i < titles.length; i++) {
      String item = titles[i];

      list.add(InkWell(
        onTap: () {
          callBack(item);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          height: 30,
          decoration: ShapeDecoration(
            color: context.cvColors().bgIconBg,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: Text(
            item,
            style: context.h4().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium),
          ),
        ),
      ),
      );
    }
    return list;
  }
}
