import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_widget/msx_home_bar.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFuturesShareBGTemplate extends StatefulWidget {
  const MSXFuturesShareBGTemplate({
    super.key,
    required this.child,
    this.qrCodeHeight = 80,
    this.onPageChanged,
  });

  // 二维码白色区域的高度, 默认90
  final double qrCodeHeight;

  // 分享widget
  final Widget child;

  // 分页回调
  final Function(int)? onPageChanged;

  @override
  State<MSXFuturesShareBGTemplate> createState() => MSX_FuturesShareBGTemplateState();
}

class MSX_FuturesShareBGTemplateState extends State<MSXFuturesShareBGTemplate> {
  final CarouselSliderController _carouselController =
      CarouselSliderController();

  @override
  Widget build(BuildContext context) {
    final list = [
      MsximageAsset.assetSvgMsxFuturesJcShareNew2Bg1,
      MsximageAsset.assetSvgMsxFuturesJcShareNew2Bg1,
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 320,
        color: Colors.transparent,
        child: CarouselSlider.builder(
          carouselController: _carouselController,
          options: CarouselOptions(
            height: 340 + widget.qrCodeHeight, /// todo 有问题
            viewportFraction: 1,
            onPageChanged: (index, reason) {
              widget.onPageChanged?.call(index);
            },
          ),
          itemCount: list.length,
          disableGesture: true,
          itemBuilder: (context, index, realIndex) {
            return _itemWidget(imagePath: list[index], child: widget.child);
          },
        ),
      ),
    );
  }

  Widget _itemWidget({
    required String imagePath,
    required Widget child,
  }) {
    return Container(
      color: context.cvColors().colorBlack,
      child: child,
    );
  }
}
