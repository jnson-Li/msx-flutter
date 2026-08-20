import 'package:auto_size_text/auto_size_text.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/**
 *
 * 行情列表右侧 涨跌幅标签
*/

class MSXPercentChangeTag extends StatelessWidget {
  final bool? isOnline; //现货的，isOnline = false 是不可点击状体的颜色，默认true
  final String? change;
  final double? width;
  final double? height;
  const MSXPercentChangeTag({
    super.key,
    required this.change,
    this.width = 74,
    this.height = 30,
    this.isOnline = true
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      width: width!,
      height: height!,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isOnline! ? (change?.contains('-') == true ? context.cvColors().negative : context.cvColors().positive) : context.cvColors().textDisable,
        borderRadius: const BorderRadius.all(Radius.circular(8),
        ),
      ),
      child: AutoSizeText(
        change ?? '--',
        minFontSize: 8,
        textAlign: TextAlign.center,
        style: context.font14().copyWith(
            fontWeight: MSXFontWeightXT.medium, color: context.cvColors().bgSecondTwo),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
