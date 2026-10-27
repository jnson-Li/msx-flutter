import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class MSXAdaptiveRowTextWidget extends StatelessWidget {
  final String leftText;
  final String rightText;
  final double removedSpace;

  MSXAdaptiveRowTextWidget({
    Key? key,
    required this.leftText,
    required this.rightText,
    this.removedSpace = 80,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 计算宽度
    final double totalWidth = MediaQuery.of(context).size.width - removedSpace;
    final double itemWidth = totalWidth * 0.5;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0), // 左右 40，共减 80
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
        children: [
          SizedBox(
            width: itemWidth,
            child: Text(
              leftText,
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textSecond),
              softWrap: true,
            ),
          ),
          const SizedBox(width: 10), // 中间留点间距
          SizedBox(
            width: itemWidth,
            child: Text(
              textAlign: TextAlign.end,
              rightText,
              style: context.font12().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: MSXFontWeightXT.medium),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }
}

class MSXAdaptiveRowTextShimmerWidget extends StatelessWidget {
  final double removedSpace;

  MSXAdaptiveRowTextShimmerWidget({
    Key? key,
    this.removedSpace = 80,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 计算宽度
    final double totalWidth = MediaQuery.of(context).size.width - removedSpace;
    final double itemWidth = totalWidth * 0.5;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0), // 左右 40，共减 80
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
        children: [
          SizedBox(
            width: itemWidth,
            height: 16,
          ).intoShimmer(context),
          const SizedBox(width: 40), // 中间留点间距
          SizedBox(
            width: itemWidth,
            height: 16,
          ).intoShimmer(context),
        ],
      ),
    );
  }
}
