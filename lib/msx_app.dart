import 'package:msx/msx_widgets/msx_page_spacing.dart';
import 'package:flutter/scheduler.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/msx_supported_locales.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';
import 'package:msx/msx_widgets/msx_refresh_widget.dart';
import 'package:lottie/lottie.dart';
import 'package:showcaseview/showcaseview.dart';

import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_upgrade/msx_app_theme_utils.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';

class MSXApp extends ConsumerWidget {
  const MSXApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    kGlobalRef = ref;
    final appInfo = ref.watch(appInfoProvider);
    final upDownColorPreference = MSXMMKVUtil.getString(
      MSXMmkvKeyConstants.MSXUpDownColorSettingsPage,
      defaultValue: '',
    );
    return MSXAppTheme(
        initialGreenUpRedDown: upDownColorPreference == null ||
            upDownColorPreference.isEmpty ||
            upDownColorPreference.toBool(),
        theme: appInfo?.themeMode == "dark"
            ? MSXAppThemeData.dark()
            : MSXAppThemeData.light(),
        child: MSXJCApp(appInfo));
  }
}

class MSXJCApp extends ConsumerStatefulWidget {
  final MSXAppInfo? appInfo;

  const MSXJCApp(this.appInfo, {Key? key}) : super(key: key);

  @override
  ConsumerState<MSXJCApp> createState() => MSX_JCAppState();
}

class MSX_JCAppState extends ConsumerState<MSXJCApp>
    with MSXAppInfoEventObserver, WidgetsBindingObserver {
  //
  final _navigatorKey = GlobalKey<NavigatorState>();

  LottieBuilder _lottie =
      Lottie.asset(MsximageAsset.assetJsonMsxWeb3SwitchExchange, repeat: false);

  bool _showLottie = false;
  // bool _showPreheat = true;

  @override
  void initState() {
    super.initState();
    hostAppRepository.addAppInfoObserver(this);
    // 添加系统亮度监听器（用于跟随系统主题）
    WidgetsBinding.instance.addObserver(this);
    MSXLoading.config(widget.appInfo?.themeMode == "dark");
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      hostAppRepository.syncNativeThemeAndStatusBar(widget.appInfo?.themeMode);
    });
    eventBus.on<MSXWeb3SwitchEvent>().listen((event) {
      startLottieAnim(event.fromWeb3, event.goJuPay);
    });

    /// 用户登录状态
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!event.isLogin) {
        if (!event.resetRoute) {
          // 认证流内后台确认旧会话失效：触发方已完成本地清态，
          // 保留事件让各业务订阅者清理内存态，但不重置路由栈、不复位登录防重标识。
          return;
        }
        // 用户退出登录：先复位登录防重标识，确保需要跳登录页时不会被尚未完成销毁的旧路由拦截
        MSXLoginRouters.hasInLoginPage = false;
        MSXUserCenterRepository().logoutClearData();
        MSXUserInfoManager().clearUserInfo();
        Global.navigatorKey.currentState?.context.go('/');
        if (event.toLoginPage == true) {
          Global.navigatorKey.currentState?.context.let((self) {
            MSXLoginRouters.startLoginPage(self);
          });
        }
      }
    });

    // 初始化 URI 路由桥接器 - 延迟初始化确保 GoRouter 已就绪
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 延迟一点时间确保 GoRouter 完全初始化
      Future.delayed(const Duration(milliseconds: 100), () {
        MSXUriRouterBridge.initialize();
      });
    });
  }

  @override
  void appInfoChanged(MSXAppInfo appInfo) {
    ref.read(appInfoProvider.notifier).update(appInfo);
  }

  @override
  Widget build(BuildContext context) {
    // 添加 Directionality 在最外层
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: routers,
            localizationsDelegates: MSXLocalizations.localizationsDelegates,
            supportedLocales: MSXLocalizations.supported,
            locale: MSXLocalizations.getLocale(widget.appInfo?.lang ?? "en"),
            key: _navigatorKey,
            darkTheme: MSXJCThemeData.dark,
            themeMode: widget.appInfo?.themeMode == "dark"
                ? ThemeMode.dark
                : ThemeMode.light,
            theme: MSXJCThemeData.light,
            builder: (context, child) {
              // 在页面与弹层消费安全区前记录当前窗口侧边信息，不改变业务组件及其状态。
              return MSXPageSpacingScope(
                child: MSXAppRefreshWidget(
                  child: FlutterEasyLoading(
                    child: MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.noScaling),
                      child: ShowCaseWidget(builder: (context) {
                        return Stack(
                          children: [
                            child ?? Container(),
                            Visibility(
                              visible: _showLottie,
                              child: Container(
                                alignment: Alignment.centerLeft,
                                color: context.cvColors().bgFirst,
                                child: _lottie,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              );
            },
          ),
          // IgnorePointer(
          //   ignoring: !_showPreheat,
          //   child: AnimatedOpacity(
          //     opacity: _showPreheat ? 1.0 : 0.0,
          //     duration: const Duration(milliseconds: 220),
          //     curve: Curves.easeOut,
          //     child: MSXPreheatWidget(
          //       color: Colors.black,
          //       onFinish: () {
          //         if (mounted) {
          //           setState(() {
          //             _showPreheat = false;
          //           });
          //         }
          //       },
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }

  void startLottieAnim(bool fromWeb3, bool goJuPay) {
    bool dark = MSXAppInfoManager().isDark();
    bool cn = MSXAppInfoManager().languageIsChinese();
    if (goJuPay) {
      // 增加支持切换juPay动画
      _lottie = Lottie.asset(
          dark
              ? cn
                  ? MsximageAsset.assetJsonMsxWeb3SwitchPayCnDark
                  : MsximageAsset.assetJsonMsxWeb3SwitchPayDark
              : cn
                  ? MsximageAsset.assetJsonMsxWeb3SwitchPayCn
                  : MsximageAsset.assetJsonMsxWeb3SwitchPay,
          repeat: false, onLoaded: (composition) {
        Future.delayed(composition.duration).then((value) {
          setState(() {
            _showLottie = false;
          });
        });
      });
    } else {
      _lottie = Lottie.asset(
          dark
              ? fromWeb3
                  ? cn
                      ? MsximageAsset.assetJsonMsxWeb3SwitchExchangeCnDark
                      : MsximageAsset.assetJsonMsxWeb3SwitchExchangeDark
                  : cn
                      ? MsximageAsset.assetJsonMsxWeb3SwitchWalletCnDark
                      : MsximageAsset.assetJsonMsxWeb3SwitchWalletDark
              : fromWeb3
                  ? cn
                      ? MsximageAsset.assetJsonMsxWeb3SwitchExchangeCn
                      : MsximageAsset.assetJsonMsxWeb3SwitchExchange
                  : cn
                      ? MsximageAsset.assetJsonMsxWeb3SwitchWalletCn
                      : MsximageAsset.assetJsonMsxWeb3SwitchWallet,
          repeat: false, onLoaded: (composition) {
        Future.delayed(composition.duration).then((value) {
          setState(() {
            _showLottie = false;
          });
        });
      });
    }
    setState(() {
      _showLottie = true;
    });
  }

  @override
  void dispose() {
    super.dispose();
    // 移除系统亮度监听器
    WidgetsBinding.instance.removeObserver(this);
    hostAppRepository.removeAppInfoObserver(this);
    // try{
    // MSXUserBehaviorTracker().dispose();
    // }catch(e){}
  }

  /// 监听系统亮度变化（用于跟随系统主题）
  @override
  void didChangePlatformBrightness() {
    super.didChangePlatformBrightness();
    // appInfo 保存实际主题；只有 MMKV 偏好为 system 时才响应系统亮度变化。
    MSXAppThemeUtils().getAppTheme().then((savedTheme) {
      if (!mounted || savedTheme != MSXAppThemeUtils.system) {
        return;
      }
      final actualTheme = MSXAppThemeUtils.resolveThemeMode(
        savedTheme,
        platformBrightness:
            SchedulerBinding.instance.platformDispatcher.platformBrightness,
      );
      hostAppRepository.themeChanged(
        actualTheme == MSXAppThemeUtils.dark ? 1 : 0,
      );
    });
  }
}

class MSXPreheatWidget extends StatelessWidget {
  final VoidCallback? onFinish;
  final Color? color;

  const MSXPreheatWidget({super.key, this.onFinish, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      color: color ?? Colors.black,
      child: Lottie.asset(
        MsximageAsset.assetJsonMsxLoginAppLaunchLottie,
        fit: BoxFit.fitWidth,
        repeat: false,
        // 使用常量动画把帧定格在 1.0（最后一帧）
        controller: const AlwaysStoppedAnimation<double>(1.0),
        onLoaded: (_) {
          Future.delayed(const Duration(milliseconds: 1000), () {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              onFinish?.call();
            });
          });
        },
        errorBuilder: (context, error, stack) {
          Future.delayed(const Duration(milliseconds: 1000), () {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              onFinish?.call();
            });
          });
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
