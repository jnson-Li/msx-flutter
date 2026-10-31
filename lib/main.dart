import 'dart:async';
import 'dart:convert';

import 'package:msx/msx_common/logger.dart' as app_logging;

import 'package:msx/msx_widgets/msx_app_logo_name.dart';
import 'package:adjust_sdk/adjust_config.dart';
// import 'package:dio_opentelemetry/dio_opentelemetry.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_app_network_util.dart';
import 'package:msx/msx_common/msx_app_version_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_device_info_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_module_init_service.dart';
import 'package:msx/msx_pay/msx_pay/msx_service/msx_pay_service.dart';
import 'package:msx/msx_app.dart';
import 'package:msx/msx_local_auth/msx_local_auth_manger.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_static_data.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_database.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:msx/msx_common/msx_request/msx_debug_proxy.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:mmkv/mmkv.dart';
import 'package:rive/rive.dart' as rive;
import 'package:worker_manager/worker_manager.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool.dart';
import 'package:msx/msx_dev_tool/msx_mana_dio_localization.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch.dart';
import 'package:msx/msx_dev_tool/msx_environment_restart_app.dart';
import 'package:msx/msx_dev_tool/msx_vm_service_bridge.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_config/msx_current_user_api_city_code_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_limit_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_config_console.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:msx/msx_common/msx_app_lifecycle_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_native_sp_migrate.dart';
import 'package:msx/msx_widgets/msx_app_info_widget.dart';
import 'package:fvp/fvp.dart' as fvp;

late StateNotifierProvider<MSXAppInfoState, MSXAppInfo?> appInfoProvider;
late StateNotifierProvider<MSXUserInfoState, MSXUserInfoModel?>
    appUserInfoProvider;

String? hostUUID;
late MSXHostAppRepository hostAppRepository;

// 编译期开关：允许在 Release 内部包通过 --dart-define=ENABLE_DEVTOOL=true 开启 DevTool
const bool kEnableDevTool =
    bool.fromEnvironment('ENABLE_DEVTOOL', defaultValue: false);
const bool kIsStorePackage =
    String.fromEnvironment('MSX_PACKAGE_PURPOSE', defaultValue: '') == 'store';

// riverpod全局ref
late WidgetRef kGlobalRef;

class Global {
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey();
  static MSXChannelConfigModel? channelConfigModel;
}

void main() async {
  fvp.registerWith(); // 替换底层播放器兼容华为系设备解吗问题
  //ensureInitialized(); 必须在任何异步/依赖 Flutter 的初始化代码之前调用。
  WidgetsFlutterBinding.ensureInitialized();
  // 在任何业务网络请求之前完成系统代理与测试证书加载。
  await MSXDebugProxy.instance.initialize();
  MSXVMServiceBridge.start();
  // 初始化资源清单缓存，确保深色模式下缺失 _dark 资源时能够优雅降级使用 light 原始资源
  await MSXAssetCache.init();
  final splashDone = Completer<void>();
  runApp(SplashAnimeWidget(onFinish: () => splashDone.complete()));

  // 初始化 MMKV（必须在其他服务之前）
  await MSXMMKVUtil.initialize(
    logLevel: MMKVLogLevel.Debug,
  );

  await MSXDeviceInfoUtil().initDeviceInfo();
  await MSXAppNetworkUtil().initNetworkStatus();

  // 立即初始化必要的环境配置
  try {
    await loadJcEnv().timeout(const Duration(seconds: 30));
    if ((kDebugMode || kEnableDevTool) && !kIsStorePackage) {
      MSXDevToolConfig.initDevOpenConfig();
    } else {
      // 当前包禁用调试助手，不持久化为用户主动关闭，避免影响后续 Debug 包。
      MSXDevToolConfig.setDevOpenForCurrentRun(false);
    }
    // Debug 下保留 worker_manager 的初始化日志，用于区分 worker 池与其他 isolate。
    workerManager.log = kDebugMode;
  } catch (error) {
    // 清理失败或仅热重启时阻止账号恢复与业务初始化，保留事务供完整重启重试。
    logger.e('Environment startup blocked: ${error.runtimeType}');
    await initializeLocalizations();
    runApp(MSXEnvironmentRestartApp(
      failed: error is! MSXEnvironmentRestartRequired,
    ));
    return;
  }

  // 多线程 池管理
  // // VS Code Debug 下多个 isolate 会被 Dart 调试器分别暂停在 ENTRY，
  // // 导致启动时必须逐个点击继续。Debug 使用单 worker，Release 保持并发池。
  await workerManager.init(isolatesCount: kDebugMode ? 1 : 4);

  //用户行为追踪
  await MSXUserBehaviorTracker().initialize();
  // 加载线路列表 - 必须等待完成，确保线路信息正确
  await MSXLineSwitchManager().loadNetworkLineList();
  // 提前初始化Rive文件，增加动画文件加载速度
  await rive.RiveNative.init();

  var adJustEnvironment = AdjustEnvironment.production;
  // var adjustToke = "1kmzde07n6tc"; //（x1xme5rj6txc 是JuCoinTest 用于测试的token）
  if (kDebugMode || kEnableDevTool) {
    adJustEnvironment = AdjustEnvironment.sandbox;
  }

  // 初始化应用生命周期管理器
  MSXAppLifecycleManager().init();

  Global.channelConfigModel = await loadChannelConfig();

//Firebase
  await Firebase.initializeApp();
// Firebase Crashlytics 配置， Debug 模式下禁用自动收集
  await FirebaseCrashlytics.instance
      .setCrashlyticsCollectionEnabled(!kDebugMode);
// 捕获 Flutter 框架错误，统计到崩溃指标里面
  FlutterError.onError = (errorDetails) {
    logger.e(errorDetails);
    if (kDebugMode) {
    } else {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    }
  };

  // 捕获 Dart 异步错误，不统计到崩溃指标里面
  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) {
      return false; // 继续传递，让控制台继续报错提示
    } else {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
      return true;
    }
  };

  hostAppRepository = MSXHostAppRepository();
  MSXHostAppRepository.setup();
  final appInfo = await MSXAppInfoUtils().getAppInfo();
  // 暂时关闭 OpenTelemetry 链路上报，避免请求 collector-client-*.judata.online
  // OpenTelemetryConfig.configure(
  //   environment: appInfo?.envMode == 'dev'
  //       ? OpenTelemetryEnvironment.dev
  //       : appInfo?.envMode == 'test'
  //           ? OpenTelemetryEnvironment.test
  //           : appInfo?.envMode == 'pre'
  //               ? OpenTelemetryEnvironment.pre
  //               : OpenTelemetryEnvironment.prod,
  //   namespace: 'flutter',
  //   serviceName: 'msx',
  //   serviceVersion: appInfo?.versionCode,
  //   deviceName: appInfo?.deviceName,
  // );
  MSXRequest().appInfo = appInfo;
  MSXAppInfoManager().appInfo = appInfo;

  if (appInfo != null && appInfo.rootHost?.isNotEmpty == true) {
    // MSXRequest().baseHost = appInfo.rootHost!;
    // MSXRequest().apiEvn = appInfo.envMode ?? "pro";
  }
  appInfoProvider = StateNotifierProvider((ref) => MSXAppInfoState(appInfo));

  MSXNativeSpMigrate.setNativeCurrencyCache();
  final userInfo = await MSXNativeSpMigrate.getNativeUserInfoCache();
  MSXRequest().userInfo = userInfo;
  // // 更新缓存里的用户信息
  MSXUserInfoCase().setUserInfoCase = userInfo;

  appUserInfoProvider =
      StateNotifierProvider((ref) => MSXUserInfoState(userInfo));
  // hostUUID = await hostAppRepository.hostAppInfoApi.getHostUUID();
  ///从原生获取UUID 实际上是获取时间戳转换为字符串
  hostUUID = DateTime.now().millisecondsSinceEpoch.toString();
  // 异步初始化K线配置信息 从SP信息获取
  MSXKlineSettingsLocalRepository.initKLineConfiguration();
  // 更新现货市场配置
  MSXCurrentUserApiCityCodeRepository().initialize(); //获取当前城市code码
  MSXSpotLimitManager().initialize(); //获取现货黑白名单
  MSXSpotMarketConfigRepository().getSPMarketConfig();
  MSXLeverMarketConfigRepository().getSPMarketConfig();
  MSXCurrencyConfigRepository().getSPCurrencyConfig();
  MSXEtfMarketConfigRepository().getSPMarketConfig();
  MSXAssistPriceRepository().getSPSAssistPrice();
  MSXSpotMarketConfigRepository().updateMarketConfig();
  MSXLeverMarketConfigRepository().updateMarketConfig();
  MSXCurrencyConfigRepository().updateCurrencyConfig();
  MSXEtfMarketConfigRepository().updateMarketConfig();
  MSXAssistPriceRepository().updateAssistPrice();
  //u本位数据
  ///todo 合约先隐藏
  if (Global.channelConfigModel?.appConfig?.hideFutures == false) {
    MSXFuturesMarketConfigRepository().getSPMarketConfig(isUFutures: true);
    MSXFuturesMarketConfigRepository().updateMarketConfig(isUFutures: true);
  }
  // //b本位数据
  // MSXFuturesMarketConfigRepository().getSPMarketConfig(isUFutures: false);
  // MSXFuturesMarketConfigRepository().updateMarketConfig(isUFutures: false);
  if (Global.channelConfigModel?.appConfig?.hindLegalTender == false) {
    MSXP2pMarketConfigRepository().getSPP2pMarketConfig();
    MSXP2pMarketConfigRepository().updateMarketConfig();
  }

  MSXSpotTradeStaticData().getShowIndent();

  MSXWalletProvide.initWalletProvide();
  // 国家缓存
  MSXCountryCacheManager().refreshCountryCache();
  // 版本检测
  MSXAppVersionManager().checkAudit(isFirst: true);

  await MSXDateBase.initDataBase();
  //启动 JuPay 相关需要的资源服务
  MSXPayService.start();
  await MSXHomeModuleInitService.initHomeModule();

  // 本地化 delegate 由生成代码依赖 Lokalise 的消息代理；初始化为空的内存代理，
  // 只使用随包 ARB 生成的文案，不读取缓存译文，也不访问 Lokalise 远端。
  await initializeLocalizations();
  // // 神策初始化（并行，不阻塞）
  // unawaited(SensorsAnalyticsFlutterPlugin.init(
  //     serverUrl: (isDevelopEnv || isTestEnv)
  //         ? 'https://shence.jcwork.net/sa?project=default'
  //         : 'https://shence.jcwork.net/sa?project=production',
  //     enableLog: false,
  //     autoTrackTypes: <SAAutoTrackType>{
  //       SAAutoTrackType.APP_START,
  //       SAAutoTrackType.APP_VIEW_SCREEN,
  //       SAAutoTrackType.APP_CLICK,
  //       SAAutoTrackType.APP_END
  //     },
  //     android:
  //         AndroidConfig(maxCacheSize: 32 * 1024 * 1024, jellybean: true, subProcessFlush: true),
  //     ios: IOSConfig(maxCacheSize: 10000)));
  // SensorsAnalyticsFlutterPlugin.registerSuperProperties({
  //   'platform_name': 'APP',
  //   'product_version': appInfo?.versionName,
  //   'language_type': appInfo?.lang,
  // });

  //初始化adjust
  MSXAdjustManager().init(adJustEnvironment);

  MSXLocalAuthManager().init();

  await splashDone.future;

  // 延迟初始化调试工具，避免阻塞启动
  // 条件：(Debug 或 通过 dart-define 显式开启) 且 DevTool 开关为开
  if (MSXLineConfigConsole.shouldEnable(
    isDebug: kDebugMode,
    devToolEnabled: kEnableDevTool,
    isStorePackage: kIsStorePackage,
    devToolOpen: MSXDevToolConfig.devOpen,
  )) {
    Future.microtask(() {
      // 与日志查看器共用启用条件，将真实级别送入 Mana，并保留控制台输出。
      app_logging.logger = app_logging.createAppLogger(collectForMana: true);
      // 延迟初始化 ManaPluginManager
      ManaPluginManager.instance
        ..register(const MSXJCDevTool())
        ..register(const MSXJCDevTestPage())
        ..register(ManaLogger())
        ..register(const ManaDeviceInfo())
        ..register(const ManaColorSucker())
        ..register(ManaDio(
          // Mana Overlay 不含业务 Lt，文案从宿主导航树的本地 ARB 获取。
          failureLabelsBuilder: (context) => msxManaDioFailureLabels(
              Global.navigatorKey.currentContext ?? context),
        ))
        ..register(const ManaWidgetInfoInspector())
        ..register(const ManaFpsMonitor())
        ..register(const ManaSharedPreferencesViewer())
        ..register(const ManaAlignRuler());
      MSXLineSwitchManager.enableDebugConfigConsoleLogging();
      // 延迟初始化摇一摇监听（仅限 com.aiden 包）
      MSXShakeEnvSwitcher.init();
    });

    runApp(const ManaWidget(
        child: ProviderScope(
      child: MSXApp(),
    )));
  } else {
    // 非调试模式或调试工具关闭时，延迟初始化摇一摇监听
    // 仅限 com.aiden 包名，且 (Debug/Profile 或 通过 dart-define 显式开启)
    if ((kDebugMode || kEnableDevTool) && !kIsStorePackage) {
      Future.microtask(() {
        MSXShakeEnvSwitcher.init();
      });
    }

    runApp(const ProviderScope(
      child: MSXApp(),
    ));
  }

}

// 生成的本地化 delegate 需要初始化消息代理；空内存代理保证文案只来自本地 ARB。
Future<void> initializeLocalizations({Future<void> Function()? initializer}) async {
  final init = initializer ??
      () async {
        await Lokalise.initMock();
      };
  await init();
}

/// 初始化配置项
Future<MSXChannelConfigModel?> loadChannelConfig() async {
  const path = 'assets/msxImage/msx_config_app_config.json';
  try {
    final jsonString = await rootBundle.loadString(path);
    final Map<String, dynamic> jsonMap = json.decode(jsonString);
    return MSXChannelConfigModel.fromJson(jsonMap);
  } on FlutterError catch (_) {
    return null;
  } catch (e) {
    return null;
  }
}

class SplashAnimeWidget extends StatefulWidget {
  final VoidCallback? onFinish;

  const SplashAnimeWidget({super.key, this.onFinish});

  @override
  State<SplashAnimeWidget> createState() => _SplashAnimeWidgetState();
}

class _SplashAnimeWidgetState extends State<SplashAnimeWidget>
    with SingleTickerProviderStateMixin {
  static const double _animationSpeedMultiplier = 1.3;
  // late final AnimationController _controller;
  Timer? _loadTimeoutTimer;
  Timer? _playbackTimeoutTimer;
  bool _finished = false;

  void _cancelTimers() {
    _loadTimeoutTimer?.cancel();
    // _playbackTimeoutTimer?.cancel();
    _loadTimeoutTimer = null;
    // _playbackTimeoutTimer = null;
  }

  void _finishOnce() {
    if (_finished) return;
    _finished = true;
    _cancelTimers();
    widget.onFinish?.call();
  }

  @override
  void initState() {
    super.initState();
    // _controller = AnimationController(vsync: this);
    // _controller.addStatusListener((status) {
    //   if (status == AnimationStatus.completed) {
    //     _finishOnce();
    //   }
    // });
    // 资源加载兜底超时（例如资产解析失败或卡住）
    // MSX 初版没有动画暂时改为显示两秒logo跳转
    _loadTimeoutTimer = Timer(const Duration(seconds: 2), _finishOnce);
  }

  @override
  void dispose() {
    _cancelTimers();
    // _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Container(
          alignment: Alignment.center,
          child:
              // RepaintBoundary(
              //   child: Lottie.asset(
              //     MsximageAsset.assetJsonMsxLoginAppLaunchLottie,
              //     fit: BoxFit.fitWidth,
              //     repeat: false,
              //     controller: _controller,
              //     onLoaded: (composition) {
              //       // 取消加载超时，并为播放增加兜底超时
              //       _loadTimeoutTimer?.cancel();
              //       final adjustedDuration = Duration(
              //           milliseconds: (_animationSpeedMultiplier == 0
              //               ? composition.duration.inMilliseconds
              //               : (composition.duration.inMilliseconds / _animationSpeedMultiplier).round()));
              //       _controller
              //         ..duration = adjustedDuration
              //         ..forward(from: 0);
              //       _playbackTimeoutTimer =
              //           Timer(adjustedDuration + const Duration(seconds: 2), _finishOnce);
              //     },
              //     errorBuilder: (context, error, stackTrace) {
              //       _finishOnce();
              //       return const SizedBox.shrink();
              //     },
              //   ),
              // ),
              const MSXAppLogoName(darkBackground: true)),
    );
  }
}
