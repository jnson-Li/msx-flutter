import 'package:msx/msx_common/msx_common_export.dart';

class MSXRenderImgWidget extends StatelessWidget {
  const MSXRenderImgWidget(
      {super.key, this.imgPath, this.width = 20, this.height = 20});

  final String? imgPath;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (imgPath == null || imgPath!.isEmpty) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(100),
        ),
      );
    } else if (imgPath!.toLowerCase().endsWith("svg")) {
      return SvgPicture.asset(
        context.asset(imgPath!, noDark: true),
        width: width,
        height: height,
      );
    } else {
      return Image.asset(
        imgPath!,
        width: width,
        height: height,
      );
    }
  }
}
