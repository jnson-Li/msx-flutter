import 'package:msx/msx_common/msx_common_export.dart';

class MSXCommomIndex extends StatelessWidget {
  final String index;
  final double? widthHeight;
  final double? radius;
  final bool? isReach; // 是否到达该节点
  const MSXCommomIndex({
    super.key,
    this.widthHeight = 20,
    this.radius = 10,
    this.isReach = false,
    required this.index
  });


  @override
  Widget build(BuildContext context) {
    final bgColor = isReach! ? context.cvColors().textFirst : Colors.transparent;
    final textColor =  isReach! ? context.cvColors().textInverseMain : context.cvColors().borderStrong;
    double borderWith =  isReach! ? 0 : 1.5;
    final textStyle = context.font12().copyWith(color: textColor);
    return Container(
      width: widthHeight!,
      height: widthHeight!,
      decoration: BoxDecoration(
        color: bgColor ?? context.cvColors().bgQuaternary,
        borderRadius: BorderRadius.all(
          Radius.circular(radius!)
        ),
          border: BoxBorder.all(
              width: borderWith,
              color: context.cvColors().borderStrong
          ),
      ),
      child: Center(
        child: Text(index, style:textStyle),
      ),
    );
  }
}
