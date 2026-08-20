import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';

class MSXSharkFinProductGridWidget extends ConsumerStatefulWidget {
  const MSXSharkFinProductGridWidget({
    super.key,
    this.leftTitle,
    this.rightTitle,
    this.selectedIndex = 0,
    required this.listTitles,
    required this.onTapIndex,
  });
  final String? leftTitle;
  final String? rightTitle;
  final int selectedIndex;
  final List<String> listTitles;
  final Function(int) onTapIndex;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_SharkFinProductGridWidgetState();
}

class MSX_SharkFinProductGridWidgetState extends ConsumerState<MSXSharkFinProductGridWidget> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Widget _body() {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          rowTwoTitleWidget(
            context: context,
            leftTitle: widget.leftTitle ?? "",
            rightTitle: widget.rightTitle ?? "",
          ),
          const SizedBox(
            height: 10,
          ),
          _gridWidget(),
        ],
      ),
    );
  }

  Widget _gridWidget() {
    const colum = 4;
    final itemWidth = (MSXJCScreenUtil.get().screenWidth - 32 - 5 * (colum - 1)) / colum;
    List<Widget> children = [];
    widget.listTitles.forEachIndexed((index, element) {
      final child = _itemWidget(index: index, title: element);
      children.add(child);
    });

    return GridView.count(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      crossAxisCount: colum,
      crossAxisSpacing: 5,
      mainAxisSpacing: 12,
      childAspectRatio: itemWidth / 50,
      children: children,
    );
  }

  Widget _itemWidget({
    required int index,
    required String title,
  }) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
        widget.onTapIndex(index);
      },
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _selectedIndex == index ? Colors.transparent : context.cvColors().bgThird,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: _selectedIndex == index ? context.cvColors().main : context.cvColors().bgStrokeTertiaryLine,
            width: 1,
          ),
        ),
        child: Text(title, style: context.h3()),
      ),
    );
  }
}
