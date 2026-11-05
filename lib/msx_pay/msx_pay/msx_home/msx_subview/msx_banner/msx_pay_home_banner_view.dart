import 'package:auto_size_text/auto_size_text.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:get/get.dart';

import 'package:msx/msx_home/msx_new/msx_subview/msx_home_ad_banner_view.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_subview/msx_banner/msx_pay_home_banner_controller.dart';

class MSXPayHomeBannerView extends StatefulWidget {
  static MSXPayHomeBannerController? myController;

  const MSXPayHomeBannerView({
    super.key,
  });

  @override
  State<MSXPayHomeBannerView> createState() => MSX_JuPayHomeBannerViewState();
}

class MSX_JuPayHomeBannerViewState extends State<MSXPayHomeBannerView> {
  late MSXPayHomeBannerController controller;
  final CarouselSliderController _carouselController = CarouselSliderController();
  bool _isAutoPlaying = true;

  @override
  void initState() {
    try {
      if (!Get.isRegistered<MSXPayHomeBannerController>()) {
        controller = Get.put(MSXPayHomeBannerController());
      } else {
        controller = Get.find<MSXPayHomeBannerController>();
      }
    } catch (e) {
      controller = Get.put(MSXPayHomeBannerController());
    }
    MSXPayHomeBannerView.myController = controller;
    super.initState();
  }

  /// 单个广告横幅曝光埋点
  void _trackSingleBannerExposure(int index) {
    if (controller.newsList.isNotEmpty && index < controller.newsList.length) {
      final news = controller.newsList[index];
      MSXHomeEventsTracker.trackEventsBannerShow(
        bannerName: news.subTitle ?? '',
      );
    }
  }

  void dispose() {
    Get.delete<MSXPayHomeBannerController>(force: true);
    MSXPayHomeBannerView.myController = null;
    super.dispose();
  }

  void _pauseAutoPlay() {
    if (_isAutoPlaying) {
      setState(() {
        _isAutoPlaying = false;
      });
    }
  }

  void _resumeAutoPlay() {
    if (!_isAutoPlaying) {
      setState(() {
        _isAutoPlaying = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (controller.newsList.isEmpty) {
      controller.loadNewsData(context);
    }

    // super.build(context);
    return Obx(() {
      if (controller.isLoading.value) {
        return const MSXHomeAdBannerViewLoadingView();
      }
      if (controller.newsList.isEmpty) {
        return Container();
      }
      return _getBody(context);
    });
  }

  Widget _getBody(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final width = screenWidth - 32;
    final height = 98.0;
    return Container(
        color: context.cvColors().bgFirst,
        width: double.infinity,
        child: Container(
            height: height,
            width: width,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              border: Border.all(
                color: context.cvColors().borderSubtle,
                width: 1.0,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            // 必须加

            child: Stack(
              children: [
                // 用 GestureDetector 监听触摸事件，控制自动播放暂停和恢复
                GestureDetector(
                  onPanDown: (_) => _pauseAutoPlay(),
                  onPanCancel: () => _resumeAutoPlay(),
                  onPanEnd: (_) => _resumeAutoPlay(),
                  child: CarouselSlider.builder(
                    carouselController: _carouselController,
                    itemCount: controller.newsList.length,
                    itemBuilder: (context, index, realIndex) {
                      final news = controller.newsList[index];
                      return _buildCardView(context, news, index, Size(width, height));
                    },
                    options: CarouselOptions(
                      height: height,
                      viewportFraction: 1.0,
                      enableInfiniteScroll: controller.newsList.length > 1,
                      autoPlay: _isAutoPlaying && controller.newsList.length > 1,
                      autoPlayInterval: const Duration(seconds: 5),
                      pauseAutoPlayOnTouch: false,
                      // 自己控制暂停恢复逻辑
                      onPageChanged: (index, reason) {
                        controller.currentIndex.value = index;
                      },
                    ),
                  ),
                ),

                // 右上角页码指示
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                      height: 14,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(19),
                        color: context.cvColors().bgSecond,
                      ),
                      child: Obx(
                        () => Text(
                          '${controller.currentIndex.value + 1}/${controller.newsList.length}',
                          style: context.cvColors().textFirst.s10W400,
                        ),
                      )),
                ),
              ],
            )));
  }

  Widget _buildCardView(BuildContext context, MSXHomeCardNewsModel news, int index, Size size) {
    return Container(
      width: size.width,
      height: size.height,
      child: InkWell(
        onTap: () {
          controller.handleNewsTap(index, context);
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 文本内容
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    height: 56,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.newsList[index].subTitle ?? '',
                          maxLines: 1,
                          style: context.cvColors().textThird.s12W400.copyWith(height: 16 / 12),
                        ),
                        const SizedBox(height: 8),
                        AutoSizeText(
                          controller.newsList[index].content ?? '',
                          style: context.cvColors().textFirst.s14W500.copyWith(height: 16 / 14),
                          maxLines: 2,
                          minFontSize: 10,
                          // 最小缩到多小
                          stepGranularity: 0.5,
                          // 缩小步长，越小越平滑
                          overflow: TextOverflow.ellipsis,
                        )
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // 图片
              Container(
                width: 80,
                height: 80,
                child: Image.asset(
                  controller.newsList[index].banner ?? '',
                  fit: BoxFit.fill,
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class MSXHomeAdBannerViewLoadingView extends StatelessWidget {
  const MSXHomeAdBannerViewLoadingView({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final width = screenWidth - 32;
    final height = 88 / 343 * width;
    return Container(
      height: height,
      width: width,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        height: height,
        width: width,
      ).intoShimmer(context),
    );
  }
}
