import 'package:carousel_slider/carousel_slider.dart';
import 'package:dartx/dartx.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';

// 是否关闭了合约广告
bool? _isClosedFuturesBanner;

class MSXFuturesBannerWidget extends ConsumerStatefulWidget {
  const MSXFuturesBannerWidget({super.key});

  @override
  ConsumerState createState() => MSX_FuturesBannerWidgetState();
}

class MSX_FuturesBannerWidgetState extends ConsumerState<MSXFuturesBannerWidget> {
  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Widget _body() {
    return Consumer(builder: (context, ref, child) {
      final ad = ref.watch(futuresAdProvider);
      bool isShow = ad?.link.isNotNullOrEmpty ?? false;
      List<MSXHomeAppFloatAd?> list = [];
      if (isShow) {
        list.add(ad);
      }
      return Visibility(
        visible: _isClosedFuturesBanner != true && isShow,
        child: Container(
          margin: const EdgeInsetsDirectional.only(start: 16, end: 16, top: 12, bottom: 12),
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: context.cvColors().bgInputBoxBg,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Stack(
            children: [
              CarouselSlider.builder(
                options: CarouselOptions(
                  viewportFraction: 1,
                  aspectRatio: 343 / 68,
                  autoPlay: list.length > 1,
                  enableInfiniteScroll: list.length > 1,
                  autoPlayInterval: const Duration(seconds: 6),
                ),
                itemCount: list.length,
                disableGesture: true,
                itemBuilder: (context, index, realIndex) {
                  return _itemBanner(index, ad: list[index]);
                },
              ),
              PositionedDirectional(
                top: 0,
                end: 0,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _isClosedFuturesBanner = true;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(6),
                    child: Image.asset(
                      width: 12,
                      height: 12,
                      context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
    );
  }

  Widget _itemBanner(
    int index, {
    required MSXHomeAppFloatAd? ad,
  }) {
    return InkWell(
      onTap: () {
        pushTo(context, uri: ad?.link);
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: double.infinity,
            child: MSXJCNetWorkImage(
              ad?.imgFormatUrl ?? '',
              fit: BoxFit.fitWidth,
              placeholderWidget: Container(
                color: context.cvColors().bgInputBoxBg,
              ),
            ),
          ),
          // Positioned(
          //   right: 6,
          //   bottom: 6,
          //   child: Text.rich(
          //     TextSpan(
          //       children: [
          //         TextSpan(text: '${index + 1}', style: context.h3().copyWith(color: context.cvColors().textWhite, fontWeight: MSXFontWeightXT.medium)),
          //         TextSpan(text: '/${items.length}', style: context.h6().copyWith(color: context.cvColors().textWhite, fontWeight: MSXFontWeightXT.medium)),
          //       ],
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }
}
