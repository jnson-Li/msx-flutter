import 'dart:async';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:flutter_svg/svg.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:text_scroll/text_scroll.dart';

class MSXNotificationPopularActivityModel {
  String? id;
  String? title;
  String? content;
  int? time;
  String? appClickUrl;
  MSXNotificationType? type;

  MSXNotificationPopularActivityModel({
    this.title,
    this.content,
    this.time,
    this.appClickUrl,
    this.type,
  });

  MSXNotificationPopularActivityModel.fromLetter(MSXUserLetterModel model) {
    id = model.id;
    title = model.title;
    content = model.content;
    time = model.createTime;
    appClickUrl = model.appClickUrl;
    type = model.type;
  }
}

class MSXNotificationPopularActivityWidget extends StatefulWidget {
  const MSXNotificationPopularActivityWidget(
      {super.key, required this.datas, this.onClose});

  final List<MSXNotificationPopularActivityModel> datas;
  final VoidCallback? onClose;

  @override
  State<MSXNotificationPopularActivityWidget> createState() =>
      MSXNotificationPopularActivityWidgetState();
}

class MSXNotificationPopularActivityWidgetState
    extends State<MSXNotificationPopularActivityWidget>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<int> _valueNotifier = ValueNotifier<int>(0);

  final CarouselSliderController _carouselController =
      CarouselSliderController();

  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

  Timer? _timer;

  // 手指移动的位置
  double _lastMoveY = 0;
  // 手指按下的位置
  double _downY = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        duration: const Duration(milliseconds: 500), vsync: this);
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, -2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.ease));
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _offsetAnimation,
      child: Listener(
        onPointerDown: (event) {
          _downY = event.position.dy;
        },
        onPointerMove: (event) {
          var position = event.position.dy;
          var detal = position - _lastMoveY;
          if (detal > 0) {
            // 向下移动
          } else {
            // 向上移动
            double pos = (position - _downY);
            if (pos < -20) {
              hide();
            }
          }
          _lastMoveY = position;
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(5),
            boxShadow: [
              BoxShadow(
                color: context.cvColors().blackWhiteA8,
                offset: const Offset(0, 2),
                blurRadius: 8,
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 48,
                child: CarouselSlider(
                  carouselController: _carouselController,
                  options: CarouselOptions(
                    viewportFraction: 1,
                    enableInfiniteScroll: false,
                    autoPlay: true,
                    autoPlayInterval: const Duration(seconds: 15),
                    onPageChanged: (index, reason) {
                      _valueNotifier.value = index;
                      if (index == widget.datas.length - 1) {
                        _startCloseTimer();
                      } else {
                        _stopCloseTimer();
                      }
                    },
                  ),
                  items: _carouselItems(),
                ),
              ),
              Offstage(
                offstage: widget.datas.length == 1,
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    children: [
                      ValueListenableBuilder<int>(
                        valueListenable: _valueNotifier,
                        builder:
                            (BuildContext context, int index, Widget? child) =>
                                AnimatedSmoothIndicator(
                          activeIndex: index,
                          axisDirection: Axis.horizontal,
                          count: widget.datas.length,
                          onDotClicked: _carouselController.animateToPage,
                          effect: CustomizableEffect(
                            activeDotDecoration: DotDecoration(
                              width: 4,
                              height: 4,
                              color: context.cvColors().main,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            dotDecoration: DotDecoration(
                              width: 4,
                              height: 4,
                              color: context.cvColors().textIconCommonAuxiliary,
                              borderRadius: BorderRadius.circular(2),
                              verticalOffset: 0,
                            ),
                            spacing: 4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _carouselItems() {
    return List.generate(widget.datas.length, (index) {
      final model = widget.datas[index];
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            pushTo(context, uri: model.appClickUrl);
          },
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      // SvgPicture.asset(
                      //   context.asset(
                      //       MsximageAsset.assetSvgMsxIconsNotificationPopularActivityLogo,
                      //       noDark: true),
                      //   width: 20,
                      //   height: 20,
                      // ),
                      // const SizedBox(width: 1),
                      Text(
                        model.type?.name(context) ??
                            context.l10n().notification_popular_activity,
                        style: context.font16().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: hide,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2, left: 5, bottom: 2),
                      // child: Image(
                      //   image: AssetImage(
                      //       context.asset(MsximageAsset.assetPngMsxIconsClosePopup)),
                      //   width: 16,
                      //   height: 16,
                      // ),
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsClose, noDark: true),
                        width: 16,
                        height: 16,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor, BlendMode.srcIn),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: 2,
              ),
              Container(
                height: 26,
                alignment: Alignment.center,
                padding: const EdgeInsets.only(left: 0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextScroll(
                        model.title ?? '',
                        pauseBetween: const Duration(seconds: 1),
                        velocity:
                            const Velocity(pixelsPerSecond: Offset(30, 0)),
                        intervalSpaces: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  void show() {
    _carouselController.jumpToPage(0);
    _carouselController.startAutoPlay();
    _controller.forward();
    if (widget.datas.length == 1) {
      _startCloseTimer();
    }
  }

  void hide() {
    _controller.reverse();
    _stopCloseTimer();
    _carouselController.stopAutoPlay();
    widget.onClose?.call();
  }

  _startCloseTimer() {
    _carouselController.stopAutoPlay();
    _timer = Timer.periodic(const Duration(seconds: 15), (timer) {
      hide();
    });
  }

  _stopCloseTimer() {
    _carouselController.startAutoPlay();
    _timer?.cancel();
    _timer = null;
  }
}
