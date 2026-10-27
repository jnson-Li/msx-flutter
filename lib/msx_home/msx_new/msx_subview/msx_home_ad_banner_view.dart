import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_banner_controller.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

/// News 卡片数据模型
class MSXHomeCardNewsModel {
  String? banner;
  String? link;
  int? isNeedLogin;
  String? title;
  String? subTitle;
  String? content;

  MSXHomeCardNewsModel(
      {this.banner,
      this.isNeedLogin,
      this.link,
      this.title,
      this.subTitle,
      this.content});

  MSXHomeCardNewsModel.fromBanner(MSXHomeBannerModel model) {
    try {
      final appInfo = MSXAppInfoManager().appInfo;
      final isDark = appInfo?.themeMode == 'dark';
      banner = isDark ? model.nightBannerWide : model.dayBannerWid;
      isNeedLogin = model.isNeedLogin;
      link = model.link;
      title = model.title;
      subTitle = model.subTitle;
      content = model.content;
    } catch (e) {
      // 使用默认值
      banner = model.dayBannerWid;
      isNeedLogin = model.isNeedLogin;
      link = model.link;
      title = model.title;
      subTitle = model.subTitle;
      content = model.content;
    }
  }
}

class MSXHomeAdBannerView extends StatefulWidget {
  static MSXHomeBannerController? myController;

  const MSXHomeAdBannerView({
    super.key,
  });

  @override
  State<MSXHomeAdBannerView> createState() => MSXtHomeAdBannerViewState();
}

class MSXtHomeAdBannerViewState extends State<MSXHomeAdBannerView> {
  late MSXHomeBannerController controller;
  final CarouselSliderController _carouselController =
      CarouselSliderController();
  bool _isAutoPlaying = true;

  @override
  void initState() {
    super.initState();
    try {
      if (!Get.isRegistered<MSXHomeBannerController>()) {
        controller = Get.put(MSXHomeBannerController(), permanent: true);
      } else {
        controller = Get.find<MSXHomeBannerController>();
      }
    } catch (e) {
      controller = Get.put(MSXHomeBannerController(), permanent: true);
    }
    MSXHomeAdBannerView.myController = controller;
    _setup();
    
    // 首次加载时曝光第一个横幅
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackSingleBannerExposure(0);
    });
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
    Get.delete<MSXHomeBannerController>(force: true);
    MSXHomeAdBannerView.myController = null;
    super.dispose();
  }

  _setup() {
    controller.loadNewsData();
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
    return Obx(() {
      if (controller.isLoading.value) {
        return const MSXHomeAdBannerViewLoadingView();
      }
      if (controller.newsList.isEmpty) {
        return const SizedBox.shrink();
      }

      return _getBody(context);
    });
  }

  Widget _getBody(BuildContext context) {
    // final screenWidth = MediaQuery.of(context).size.width;
    // final width = screenWidth - 32;
    final height = 120.0;
    return Column(children: [
      MSXCommonDividerLine(color: context.cvColors().borderSubtle),
      Container(
          height: 120,
          // width: width,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
          ),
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
                    return _buildCardView(
                        context, news, index);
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
                      // 滚动到新横幅时触发曝光埋点
                      _trackSingleBannerExposure(index);
                    },
                  ),
                ),
              ),

              // 右下角页码指示
              Positioned(
                  right: 0,
                  bottom: 20,
                  child: Row(children: [
                    Obx(
                      () => Text(
                        '${controller.currentIndex.value + 1}',
                        style: context.cvColors().textFirst.s12W500,
                      ),
                    ),
                    Obx(
                      () => Text(
                        '/${controller.newsList.length}',
                        style: context.cvColors().textDisable.s12W500,
                      ),
                    ),
                  ]),
                ),
              ],
            )),
      MSXCommonDividerLine(color: context.cvColors().borderSubtle),
    ],);
  }

  Widget _buildCardView(
      BuildContext context, MSXHomeCardNewsModel news, int index) {
    return Container(
      child: InkWell(
        onTap: () {
          controller.handleNewsTap(index, context);
        },
        child: Container(
          // margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            // crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 图片
              Container(
                width: 88,
                height: 88,
                child: MSXJCNetWorkImage(
                  controller.newsList[index].banner ?? '',
                  fit: BoxFit.fill,
                  placeholderWidget: Container(
                    color: context.cvColors().bgIconBg,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // 文本内容
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    height: 76,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.newsList[index].subTitle ?? '',
                          maxLines: 1,
                          style: context
                              .cvColors()
                              .textThird
                              .s12W500,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          controller.newsList[index].content ?? '',
                          style: context
                              .cvColors()
                              .textFirst
                              .s14W500,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Text(
                              context.l10n().view_more,
                              style: context.cvColors().textFirst.s12W500,
                            ),
                            const SizedBox(width: 4),
                            SvgPicture.asset(
                              width: 14,
                              height: 14,
                              context.asset(MsximageAsset.assetSvgMsxHomeSafetyTipRightArrow),
                              colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcIn,
                              ),
                            )
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              ),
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
