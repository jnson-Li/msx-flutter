import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCalculatorMathResultItem {
  final String title;
  final String value;
  final Function()? onTapValue;

  MSXCalculatorMathResultItem({
    required this.title,
    required this.value,
    this.onTapValue,
  });
}

class MSXFuturesCalculatorMathResult extends StatefulWidget {
  const MSXFuturesCalculatorMathResult(
      {super.key, required this.itemList, this.resultInfo});

  final List<MSXCalculatorMathResultItem> itemList;
  final String? resultInfo;

  @override
  State<MSXFuturesCalculatorMathResult> createState() =>
      MSX_FuturesCalculatorMathResultState();
}

class MSX_FuturesCalculatorMathResultState
    extends State<MSXFuturesCalculatorMathResult> {
  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Widget _body() {
    final titleStyle = context.font12().copyWith(
        fontSize: 12,
        fontWeight: MSXFontWeightXT.w400,
        color: context.cvColors().textSecond);
    final valueStyle =
        context.font12().copyWith(fontSize: 12, fontWeight: MSXFontWeightXT.w500);
    List<Widget> itemChildren = [];
    for (var item in widget.itemList) {
      itemChildren.add(SizedBox(
        height: 26,
        child: Row(
          children: [
            Text(item.title, style: titleStyle),
            const Spacer(),
            InkWell(
              onTap: item.onTapValue,
              child: Row(
                children: [
                  Text(item.value.isNotEmpty ? item.value : "--",
                      style: valueStyle),
                  Visibility(
                    visible: item.onTapValue != null,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 5, right: 0),
                      child: Image.asset(
                        MsximageAsset.assetWebpMsxIconsFuturesInfoArrowDropDown,
                        color: context.cvColors().blackWhite,
                        width: 8,
                        height: 4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        children: [
          Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(context.l10n().calculator_result,
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.w500)),
          ),
          ...itemChildren,
          Container(
              decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: BorderRadius.circular(8),
              ),
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxFuturesJcFuturesTips,
                        noDark: true),
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textThird,
                      BlendMode.srcIn,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      widget.resultInfo ??
                          context.l10n().calculator_result_info,
                      maxLines: null, // 允许文本自动换行
                      style: context.font12().copyWith(
                            fontWeight: MSXFontWeightXT.w400,
                            color: context.cvColors().textFirst,
                          ),
                    ),
                  ),
                ],
              )),
        ],
      ),
    );
  }
}
