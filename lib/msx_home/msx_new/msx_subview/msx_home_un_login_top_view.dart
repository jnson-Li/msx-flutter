import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

class MSXHomeUnLoginTopView extends StatefulWidget {
  const MSXHomeUnLoginTopView({super.key});

  @override
  State<MSXHomeUnLoginTopView> createState() => MSXHomeUnLoginTopViewState();
}

class MSXHomeUnLoginTopViewState extends State<MSXHomeUnLoginTopView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackSignUpHintExposure();
      _trackGuidedTasksSignupExposure();
    });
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
    // 礼盒、文案和操作区纵向排列，高度由内容和间距自然撑开。
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        Center(
          child: Image.asset(
            'assets/msxImage/msx_home_unlogin_gift_static.png',
            width: 156,
            height: 155,
            fit: BoxFit.contain,
          ),
        ),
        DecoratedBox(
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 文案单独保留左右留白，按钮继续使用原有横向布局。
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 8),
                      Text(
                        context.l10n().home_your_crypto_journey_begins_here,
                        style: context.cvColors()
                            .textFirst
                            .s18W600
                            .copyWith(height: 28 / 20),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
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
                                style: context.cvColors()
                                    .textFirst
                                    .s18W600
                                    .copyWith(height: 24 / 16)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 21),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: InkWell(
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
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            context.l10n().partner_jc_login,
                            style: context.cvColors().colorBlack.s14W500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 21),
                    Flexible(
                      child: InkWell(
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
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            context.l10n().jc_register,
                            style: context.cvColors().colorBlack.s14W500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
