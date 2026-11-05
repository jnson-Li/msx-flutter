

import 'package:flutter_animate/flutter_animate.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_main/msx_controller/msx_pay_main_controller.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXPayDiscoverLandingPage extends StatefulWidget {
  final int? index;

  const MSXPayDiscoverLandingPage({super.key, this.index});

  @override
  State<StatefulWidget> createState() => MSXPayDiscoverLandingPageState();
}

class MSXPayDiscoverLandingPageState extends State<MSXPayDiscoverLandingPage> {

  AnimationController? _shakeControllerForDiscoverMic;
  AnimationController? _shakeControllerForDiscoverMovie;
  AnimationController? _shakeControllerForDiscoverCake;

  @override
  void dispose() {
    _shakeControllerForDiscoverMic?.dispose();
    _shakeControllerForDiscoverMovie?.dispose();
    _shakeControllerForDiscoverCake?.dispose();
    super.dispose();
  }


  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<MSXPayMainController>() == true) {
        ever(Get.find<MSXPayMainController>().currentIndex, (index) {
          if (index == widget.index) {
            _shakeControllerForDiscoverMic?.forward();
            _shakeControllerForDiscoverMovie?.forward();
            _shakeControllerForDiscoverCake?.forward();
          }
        });
      }
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: context
          .cvColors()
          .bgFirst,
      body: SingleChildScrollView(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 564,
            color: context
                .cvColors()
                .main,
            child: Stack(
              children: [
                Center(
                  child: Image(
                    fit: BoxFit.fill,
                    height: 290,
                    width: 588,
                    image: AssetImage(context.asset(
                        MsximageAsset.assetPngMsxJupayJcDiscoverLine,
                        noDark: true)),
                  ),
                ),

                Positioned(
                  left: 17,
                  bottom: 12,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(context
                          .l10n()
                          .msx_pay_discover, style: context
                          .cvColors()
                          .white
                          .s48W600.copyWith(height: 1.4),),

                      Container(
                        margin: const EdgeInsets.only(bottom: 18),
                        child: SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxJupayJcDescoverCrown,
                              noDark: true),
                          height: 38,
                          width: 38,
                          colorFilter: ColorFilter.mode(
                            context
                                .cvColors()
                                .white,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ],
                  ),),


                Positioned(
                      left: 40,
                      bottom: 317,
                      child: Transform.rotate(
                        angle: 0.3, // 旋转角度(弧度)，负值为逆时针旋转
                        child: _buildItem(
                            context,
                            MsximageAsset.assetSvgMsxJupayJcDiscoverMic,
                            context.l10n().msx_pay_discover_entertatement),
                      ).animate(onInit: (controller) {
                        _shakeControllerForDiscoverMic = controller;
                      })
                    //       .scale(
                    //   // 用 Offset 表示 x,y 缩放
                    //   begin: const Offset(0.5, 0.5),
                    //   end: const Offset(1, 1),
                    //   duration: 800.ms,
                    //   curve: Curves.easeInOut,
                    // ),
                    //       .scale(
                    //       begin: const Offset(1.0, 1.0),
                    //       end: const Offset(1.04, 1.04),
                    //       duration: 1400.ms,
                    //       curve: Curves.easeInOut,
                    //     )
                    //     .move(
                    //       begin: const Offset(0, -6),
                    //       end: const Offset(0, 6),
                    //       duration: 2000.ms,
                    //       curve: Curves.easeInOut,
                    //     ),
                          .shake(duration: 800.ms, hz: 4, offset: const Offset(8, 0))
                  ),
                          // .shake(duration: 800.ms, hz: 4, offset: Offset(8, 0))),
                  Positioned(
                      right: 21,
                      bottom: 289,
                      child: Transform.rotate(
                        angle: -0.3, // 旋转角度(弧度)，负值为逆时针旋转
                        child: _buildItem(
                            context,
                            MsximageAsset.assetSvgMsxJupayJcDiscoverMovie,
                            context.l10n().msx_pay_discover_performance),
                      ).animate(onInit: (controller) {
                        _shakeControllerForDiscoverMovie = controller;
                      })
                    //       .scale(
                    //   // 用 Offset 表示 x,y 缩放
                    //   begin: const Offset(0.5, 0.5),
                    //   end: const Offset(1, 1),
                    //   duration: 800.ms,
                    //   curve: Curves.easeInOut,
                    // ),
                    //       .scale(
                    //     begin: const Offset(1.0, 1.0),
                    //     end: const Offset(1.04, 1.04),
                    //     duration: 1400.ms,
                    //     curve: Curves.easeInOut,
                    //   )
                    //       .move(
                    //     begin: const Offset(0, -6),
                    //     end: const Offset(0, 6),
                    //     duration: 2000.ms,
                    //     curve: Curves.easeInOut,
                    //   ),
                          .shake(duration: 800.ms, hz: 4, offset: const Offset(8, 0))
                  ),
                  Positioned(
                      left: 90,
                      bottom: 128,
                      child: Transform.rotate(
                        angle: -0.3, // 旋转角度(弧度)，负值为逆时针旋转
                        child: _buildItem(
                            context,
                            MsximageAsset.assetSvgMsxJupayJcDiscoverCake,
                            context.l10n().msx_pay_discover_performance),
                      ).animate(onInit: (controller) {
                        _shakeControllerForDiscoverCake = controller;
                      })
                    //       .scale(
                    //   // 用 Offset 表示 x,y 缩放
                    //   begin: const Offset(0.5, 0.5),
                    //   end: const Offset(1, 1),
                    //   duration: 800.ms,
                    //   curve: Curves.easeInOut,
                    // ),
                    //       .scale(
                    //     begin: const Offset(1.0, 1.0),
                    //     end: const Offset(1.04, 1.04),
                    //     duration: 1400.ms,
                    //     curve: Curves.easeInOut,
                    //   )
                    //       .move(
                    //     begin: const Offset(0, -6),
                    //     end: const Offset(0, 6),
                    //     duration: 2000.ms,
                    //     curve: Curves.easeInOut,
                    //   ),
                          .shake(duration: 800.ms, hz: 4, offset: const Offset(8, 0))
                  )
                ],
            ),
          ),

          const SizedBox(height: 14,),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17),
            child: Text(context.l10n().msx_pay_discover_coming_soon,style: context.cvColors().textFirst.s36W600.copyWith(height: 1.4),),
          ),
          const SizedBox(height: 12,),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17),
            child: Text(context
                .l10n()
                .msx_pay_discover_coming_soon_desc, style: context
                .cvColors()
                .textSecond
                .s16W400,),
          ),
          const SizedBox(
            height: MSXUIConstants.px_56,
          ),
          const SizedBox(
            height: MSXUIConstants.px_20,
          ),
        ],
      ),),
    );
  }


  Widget _buildItem(BuildContext context,String icon,String title){
    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: context.cvColors().white,
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(vertical: 2,),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 4,),
          SvgPicture.asset(
            context.asset(icon,
                noDark: true),
            height: 28,
            width: 28,
          ),

          const SizedBox(width: 4,),
          Text(title,style: context.cvColors().black.s12W500,),
          const SizedBox(width: 8,),
        ],
      ),
    );
  }

}
