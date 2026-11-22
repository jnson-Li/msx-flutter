import 'package:msx/msx_common/msx_typedef.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFilterItem extends StatelessWidget {
  final String text;

  const MSXFilterItem({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Text(
        text,
        style: context.font13(),
      ),
      const SizedBox(
        width: 4,
      ),
      SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxIconsArrowDown, noDark: true),
        width: 8,
        colorFilter:
            ColorFilter.mode(context.cvColors().textDisable, BlendMode.srcATop),
      ),
      const SizedBox(
        width: 24,
      )
    ]);
  }
}

class MSXFilterView extends StatefulWidget {
  final List<String> itemsText;
  final CallBackParam<int> itemTaped;

  const MSXFilterView(
      {super.key, required this.itemsText, required this.itemTaped});

  @override
  State<MSXFilterView> createState() => MSX_FilterViewState();
}

class MSX_FilterViewState extends State<MSXFilterView> {
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        height: 1,
        color: context.cvColors().borderGutter,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: widget.itemsText
                .mapIndexed((index, e) => InkWell(
                    onTap: () {
                      widget.itemTaped(index);
                    },
                    child: MSXFilterItem(text: e)))
                .toList(),
          ),
        ),
      ),
    ]);
  }
}
