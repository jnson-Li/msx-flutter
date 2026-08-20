import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:flick_video_player/flick_video_player.dart';
import 'package:video_player/video_player.dart';

class MSXHomeUnLoginTopView extends StatefulWidget {
  const MSXHomeUnLoginTopView({super.key});

  @override
  State<MSXHomeUnLoginTopView> createState() => MSXHomeUnLoginTopViewState();
}

class MSXHomeUnLoginTopViewState extends State<MSXHomeUnLoginTopView> {
  FlickManager? flickManager;
  VideoPlayerController videoPlayerController =
      VideoPlayerController.asset(MsximageAsset.assetVideoMsxHomeUnloginAmin);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackSignUpHintExposure();
      _trackGuidedTasksSignupExposure();
    });
    flickManager = FlickManager(
        videoPlayerController: videoPlayerController
          ..setLooping(true)
          ..setVolume(0));
    flickManager?.flickControlManager?.play();
  }

  @override
  void dispose() {
    flickManager?.dispose();
    super.dispose();
  }

  /// 注册提示曝光埋点
  void _trackSignUpHintExposure() {
    MSXHomeEventsTracker.trackSignUpHintShow();
  }

  /// 注册提示点击埋点
  void _trackSignUpHintClick() {
    MSXHomeEventsTracker.trackSignUpHintClick();
  }

  /// 引导注册任务曝光埋点
  void _trackGuidedTasksSignupExposure() {
    MSXHomeEventsTracker.trackGuidedTasksSignupShow();
  }

  /// 引导注册任务点击埋点
  void _trackGuidedTasksSignupClick(String buttonName) {
    MSXHomeEventsTracker.trackGuidedTasksSignupClick(buttonName: buttonName);
  }

  @override
  Widget build(BuildContext context) {
    final Color pageBg = context.cvColors().whiteBlack;
    return Stack(children: [
      ClipRect(
        child: SizedBox(
          width: kJCScreenUtil.screenWidth,
          height: 488,
          child: FlickVideoPlayer(
            flickManager: flickManager!,
            flickVideoWithControls: const FlickVideoWithControls(
              videoFit: BoxFit.cover,
              playerLoadingFallback: SizedBox(),
              playerErrorFallback: SizedBox(),
              controls: null,
            ),
          ),
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: Container(
          width: kJCScreenUtil.screenWidth,
          height: 192,
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                pageBg.withValues(alpha: 1),
                pageBg.withValues(alpha: 0.52),
                pageBg.withValues(alpha: 0)
              ])),
        ),
      ),
      Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  pageBg,
                  pageBg.withValues(alpha: 0.88),
                  pageBg.withValues(alpha: 0.4),
                  pageBg.withValues(alpha: 0),
                ],
                stops: const [0.0, 0.22, 0.62, 1.0],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 28, 0, 32),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 12),
                        Text(
                          context.l10n().home_your_crypto_journey_begins_here,
                          style: MSXColors.dark().textFirst.s18W600.copyWith(height: 28 / 20),
                          textAlign: TextAlign.center,
                        ),
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.black54,
                            ),
                            children: [
                              TextSpan(
                                  text: context.l10n().home_sign_up_to_get,
                                  style:
                                      MSXColors.dark().textFirst.s18W600.copyWith(height: 24 / 16)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 21),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () {
                                _trackGuidedTasksSignupClick('LogIn');
                                pushToLogin();
                              },
                              child: Container(
                                width: 157,
                                alignment: AlignmentDirectional.center,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: MSXColors.light().bgInput,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  context.l10n().partner_jc_login,
                                  style: context.cvColors().colorBlack.s14W500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 21),
                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () {
                                _trackSignUpHintClick();
                                _trackGuidedTasksSignupClick('SignUp');
                                MSXLoginRouters.startRegisterPage(context);
                              },
                              child: Container(
                                width: 157,
                                alignment: AlignmentDirectional.center,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: context.cvColors().main,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  context.l10n().jc_register,
                                  style: context.cvColors().colorBlack.s14W500,
                                ),
                              ),
                            )
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ))
    ]);
  }
}
