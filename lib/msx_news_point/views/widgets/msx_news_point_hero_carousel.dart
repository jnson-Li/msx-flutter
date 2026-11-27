import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_banner_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_cover_image.dart';
import 'package:msx/msx_widgets/msx_carousel.dart';

/// 麦点顶部 Hero 轮播（纯图片展示，支持自动循环播放，参考 App 首页）
class MSXNewsPointHeroCarousel extends StatefulWidget {
  /// 设计系统指示器最多支持 5 段，超出部分不展示
  static const int maxBanners = 5;

  final List<MSXNewsPointBanner> banners;
  final ValueChanged<MSXNewsPointBanner> onTap;

  const MSXNewsPointHeroCarousel({
    super.key,
    required this.banners,
    required this.onTap,
  });

  @override
  State<MSXNewsPointHeroCarousel> createState() =>
      _MSXNewsPointHeroCarouselState();
}

class _MSXNewsPointHeroCarouselState extends State<MSXNewsPointHeroCarousel> {
  final CarouselSliderController _carouselController =
      CarouselSliderController();
  int _index = 0;
  bool _isAutoPlaying = true;

  @override
  void didUpdateWidget(covariant MSXNewsPointHeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_index >= widget.banners.length && widget.banners.isNotEmpty) {
      _index = 0;
    }
  }

  void _pauseAutoPlay() {
    if (_isAutoPlaying) {
      setState(() => _isAutoPlaying = false);
    }
  }

  void _resumeAutoPlay() {
    if (!_isAutoPlaying) {
      setState(() => _isAutoPlaying = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final banners =
        widget.banners.take(MSXNewsPointHeroCarousel.maxBanners).toList();
    if (banners.isEmpty) return const SizedBox.shrink();

    // 设计稿左右边距 20
    final width = MediaQuery.sizeOf(context).width - 40;
    final height = width * 0.46;
    final enableLoop = banners.length > 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        children: [
          SizedBox(
            height: height,
            width: width,
            child: GestureDetector(
              onPanDown: (_) => _pauseAutoPlay(),
              onPanCancel: () => _resumeAutoPlay(),
              onPanEnd: (_) => _resumeAutoPlay(),
              child: CarouselSlider.builder(
                carouselController: _carouselController,
                itemCount: banners.length,
                itemBuilder: (context, index, realIndex) => _HeroItem(
                  banner: banners[index],
                  width: width,
                  height: height,
                  onTap: () => widget.onTap(banners[index]),
                ),
                options: CarouselOptions(
                  height: height,
                  viewportFraction: 1.0,
                  enableInfiniteScroll: enableLoop,
                  autoPlay: _isAutoPlaying && enableLoop && TickerMode.of(context),
                  autoPlayInterval: const Duration(seconds: 4),
                  pauseAutoPlayOnTouch: false,
                  onPageChanged: (index, reason) {
                    setState(() => _index = index);
                  },
                ),
              ),
            ),
          ),
          if (enableLoop) ...[
            const SizedBox(height: 10),
            MSXCarousel(
              itemCount: banners.length,
              index: _index,
              onChanged: (newIndex) {
                _carouselController.animateToPage(newIndex);
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// 单张 Hero：纯图片展示，带圆角，无任何遮罩和文案
class _HeroItem extends StatelessWidget {
  final MSXNewsPointBanner banner;
  final double width;
  final double height;
  final VoidCallback onTap;

  const _HeroItem({
    required this.banner,
    required this.width,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 中文（简 / 繁）界面用中文图，其他语言用英文图，缺失时互相回退
    final imageUrl = banner.imageUrlFor(
        chinese: Localizations.localeOf(context).languageCode == 'zh');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: colors.layerCard,
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: MSXNewsPointCoverImage(
          url: imageUrl,
          width: width,
          height: height,
          radius: 12,
        ),
      ),
    );
  }
}
