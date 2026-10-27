import 'package:carousel_slider/carousel_slider.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXDappBanner extends StatefulWidget {
  final List<String> imageUrls;
  final double height;
  final bool autoPlay;
  final Duration autoPlayInterval;
  final Function(int)? onImageTap;

  const MSXDappBanner({
    Key? key,
    required this.imageUrls,
    this.height = 200,
    this.autoPlay = true,
    this.autoPlayInterval = const Duration(seconds: 3),
    this.onImageTap,
  }) : super(key: key);

  @override
  MSX_DappBannerState createState() => MSX_DappBannerState();
}

class MSX_DappBannerState extends State<MSXDappBanner> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {

    if(widget.imageUrls.isEmpty){
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        child: MSXRoundedNetworkImage(
          context: context,
          imageUrl: null,
          width: double.infinity,
          height: widget.height,
          borderRadius: 20,
          placeholder: SvgPicture.asset(
            width: double.infinity,
            height: widget.height,
            context.asset(MsximageAsset.assetSvgMsxWeb3BannerPlaceholderImg, noDark: true),
          ),
          errorWidget: SvgPicture.asset(
            width: double.infinity,
            height: widget.height,
            context.asset(MsximageAsset.assetSvgMsxWeb3BannerPlaceholderImg, noDark: true),
          ),
        ),
      );
    }

    return Column(
      children: [
        CarouselSlider.builder(
          itemCount: widget.imageUrls.length,
          options: CarouselOptions(
            // height: widget.height,
            // aspectRatio: 16 / 9,
            height: (MediaQuery.of(context).size.width - 32) / 2.46,
            viewportFraction: 1,
            autoPlay: widget.autoPlay,
            autoPlayInterval: widget.autoPlayInterval,
            enlargeCenterPage: true,
            onPageChanged: (index, reason) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
          itemBuilder: (context, index, realIndex) {
            return GestureDetector(
              onTap: () {
                if (widget.onImageTap != null) {
                  widget.onImageTap!(index);
                }
              },
              child:MSXRoundedNetworkImage(
                context: context,
                imageUrl: widget.imageUrls[index],
                width: MediaQuery.of(context).size.width - 32,
                height: (MediaQuery.of(context).size.width - 32) / 2.46,
                borderRadius: 20,
                placeholder: SvgPicture.asset(
                  width: double.infinity,
                  // height: widget.height,
                  context.asset(MsximageAsset.assetSvgMsxWeb3BannerPlaceholderImg, noDark: true),
                  // colorFilter: ColorFilter.mode(context.cvColors().bgSecond, BlendMode.srcATop),
                ),
                errorWidget: SvgPicture.asset(
                  width: double.infinity,
                  // height: widget.height,
                  context.asset(MsximageAsset.assetSvgMsxWeb3BannerPlaceholderImg, noDark: true),
                  // colorFilter: ColorFilter.mode(context.cvColors().bgSecond, BlendMode.srcATop),
                ),
              )

            );
          },
        ),
        const SizedBox(height: 12),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: widget.imageUrls.asMap().entries.map((entry) {
            final isSelected = _currentIndex == entry.key;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 1),
              child: SvgPicture.asset(
                  isSelected ?
                  context.asset(MsximageAsset.assetSvgMsxWeb3BannerSelectImg, noDark: true)
                 :  context.asset(MsximageAsset.assetSvgMsxWeb3BannerUnselectImg, noDark: true),
                colorFilter: ColorFilter.mode(
                    isSelected ? context.cvColors().textFirst : context.cvColors().textDisable,
                  BlendMode.srcIn,
                ),
                width: isSelected ? 20 : 10,
                height: 3,
              )
            );
          }).toList(),
        ),
      ],
    );
  }
}