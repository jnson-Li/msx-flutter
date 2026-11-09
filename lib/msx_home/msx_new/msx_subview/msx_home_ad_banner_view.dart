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
import 'package:get/get.dart';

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

  /// 卡片容器与页码胶囊的 Key，供布局测试定位
  static const cardKey = ValueKey('msx_home_ad_banner_card');
  static const pagerKey = ValueKey('msx_home_ad_banner_pager');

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

  /// 当前已挂载的横幅实例，用于判断何时可以释放共享 Controller
  static final Set<MSXtHomeAdBannerViewState> _mountedViews = {};

  @override
  void initState() {
    super.initState();
    _mountedViews.add(this);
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

  @override
  void dispose() {
    // 新 State 的 initState 会早于旧 State 的 dispose 执行（Widget 交接），
    // 仅当最后一个横幅实例销毁时才释放共享 Controller，避免误删新实例正在使用的 Controller
    _mountedViews.remove(this);
    if (_mountedViews.isEmpty) {
      Get.delete<MSXHomeBannerController>(force: true);
      MSXHomeAdBannerView.myController = null;
    }
    super.dispose();
  }

  _setup() {
    // 推迟到首帧后加载，避免在 build 阶段修改 Rx 状态触发 markNeedsBuild 异常
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      controller.loadNewsData();
    });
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
    const height = 120.0;
    // 广告卡片区域：圆角浅色背景，内部为轮播内容，右上角固定页码胶囊
    return Container(
          key: MSXHomeAdBannerView.cardKey,
          height: height,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: context.cvColors().layerCard,
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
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

              // 右上角页码胶囊：当前页高亮，总页数弱化
              Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    key: MSXHomeAdBannerView.pagerKey,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: context.cvColors().bgFirst,
                      borderRadius: BorderRadius.circular(10),
                    ),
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
                ),
              ],
            ));
  }

  Widget _buildCardView(
      BuildContext context, MSXHomeCardNewsModel news, int index) {
    return Container(
      child: InkWell(
        onTap: () {
          controller.handleNewsTap(index, context);
        },
        // 卡片内容：左侧 88x88 配图，右侧标题 + 两行描述，整体垂直居中
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              SizedBox(
                width: 88,
                height: 88,
                child: MSXJCNetWorkImage(
                  controller.newsList[index].banner ?? '',
                  fit: BoxFit.contain,
                  placeholderWidget: Container(
                    color: context.cvColors().bgIconBg,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.newsList[index].subTitle ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.cvColors().textFirst.s16W600,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      controller.newsList[index].content ?? '',
                      style: context.cvColors().textThird.s13W400,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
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
    const height = 120.0;
    return Container(
      height: height,
      width: width,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: height,
        width: width,
      ).intoShimmer(context),
    );
  }
}
