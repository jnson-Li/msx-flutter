import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXSharkFinAdvantagesWidget extends ConsumerStatefulWidget {
  const MSXSharkFinAdvantagesWidget({
    super.key,
    required this.iconPath,
    required this.title,
    required this.subTitleList,
  });
  final String iconPath;
  final String title;
  final List<String> subTitleList;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_SharkFinAdvantagesWidgetState();
}

class MSX_SharkFinAdvantagesWidgetState
    extends ConsumerState<MSXSharkFinAdvantagesWidget> {
  @override
  Widget build(BuildContext context) {
    return _bodyWidget();
  }

  Widget _bodyWidget() {
    return Container(
      // height: 110,
      margin: const EdgeInsets.only(left: 16, right: 16, top: 14, bottom: 0),
      padding: const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: context.cvColors().bgStrokeTertiaryLine, width: 0.6),
      ),
      child: Row(
        children: [
          const SizedBox(width: 18),
          SvgPicture.asset(context.asset(widget.iconPath)),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Text(widget.title,
                    style: context
                        .h3()
                        .copyWith(fontWeight: MSXFontWeightXT.medium, height: 1)),
                const SizedBox(height: 12),
                ...widget.subTitleList
                    .map((e) => _checkRowWidget(title: e))
                    .toList(),
                const SizedBox(height: 20),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _checkRowWidget({required String title}) {
    return Container(
      // color: Colors.red.shade100,
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.check, color: context.cvColors().main, size: 12),
          const SizedBox(width: 4),
          Flexible(child: Text(title, style: context.h5().copyWith(height: 1))),
        ],
      ),
    );
  }
}
