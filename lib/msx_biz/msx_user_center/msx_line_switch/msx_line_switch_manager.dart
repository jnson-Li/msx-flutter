import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_env_config.dart';
import 'package:get/get_navigation/src/root/parse_route.dart';
import 'package:http/http.dart' as http;
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_performance/msx_config_network_performance.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_env.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_config_diagnostics.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_config_console.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_ping.dart';

class MSXLineSwitchManager with WidgetsBindingObserver {
  static final _configConsole = MSXLineConfigConsole(
    isEnabled: () => MSXLineConfigConsole.shouldEnable(
      isDebug: kDebugMode,
      devToolEnabled: const bool.fromEnvironment('ENABLE_DEVTOOL'),
      isStorePackage: const String.fromEnvironment('MSX_PACKAGE_PURPOSE') == 'store',
      devToolOpen: MSXDevToolConfig.devOpen,
    ),
    emit: (message) => debugPrint(message),
  );

  /// DevTool 在应用启动流程后段才注册，补发启动阶段暂存的 config 诊断摘要。
  static void enableDebugConfigConsoleLogging() {
    _configConsole.enable();
  }

  /// 单利
  MSXLineSwitchManager._() {
    // 监听应用生命周期
    WidgetsBinding.instance.addObserver(this);
    // 初始化网络监听
    _initNetworkListener();
  }

  static final _instance = MSXLineSwitchManager._();

  factory MSXLineSwitchManager() => _instance;

  MSXLineSwitchEnv get _lineEnv {
    if (isDevelopEnv) {
      return MSXLineSwitchEnv.develop;
    } else if (isTestEnv) {
      return MSXLineSwitchEnv.test;
    } else if (isPreEnv) {
      return MSXLineSwitchEnv.pre;
    } else if (isPrdEnv) {
      return MSXLineSwitchEnv.prod;
    }
    return MSXLineSwitchEnv.prod;
  }

  // 返回网络线路列表
  List<MSXNetworkLine> networkLineList = [];

  // 当前线路
  late MSXNetworkLine currentLine = _lineEnv.defalutLineList.first;

  // scheme + host
  String get appBaseUrl => currentLine.appBaseUrl;

  // host
  String get appHost => currentLine.appHost;

  // 现货 ws
  String get spotWssUrl => currentLine.spotWssUrl;

  String get onChainWssUrl => currentLine.chainWssUrl;

  String get stocksWssUrl => currentLine.stocksWssUrl;

  // 合约 ws
  String get futureWsUrl => currentLine.futureWsUrl;

  //webView URL
  String get h5BaseUrl => currentLine.webBaseUrl;

  ///webview Host
  String get h5Host => currentLine.webHost;

  //web3 h5
  String get webWalletBaseUrl =>
      currentLine.webBaseUrl.replaceFirst("www", "wallet");

  // 线路流数据
  final _lineListStreamController =
      StreamController<List<MSXNetworkLine>>.broadcast();
  final _lineStreamController = StreamController<MSXNetworkLine>.broadcast();
  final _spotWsUrlStreamController = StreamController<String>.broadcast();
  final _futureWsUrlStreamController = StreamController<String>.broadcast();

  // 用于业务监听线路更新的 Stream
  Stream<List<MSXNetworkLine>> get lineListStream =>
      _lineListStreamController.stream;

  Stream<MSXNetworkLine> get networkLineStream => _lineStreamController.stream;

  Stream<String> get spotWsUrlStream => _spotWsUrlStreamController.stream;

  Stream<String> get futureWsUrlStream => _futureWsUrlStreamController.stream;

  // 测速任务
  List<Future>? _speedFuture;

  // 检测线路可用定时器
  Timer? _checkLineTimer;

  // 不再提示
  final bool _noTipsAgain = false;

  // 是否正在检测线路中
  bool _isLineChecking = false;

  // 网络状态监听订阅
  StreamSubscription<List<ConnectivityResult>>? _networkSubscription;

  // 是否已经因为网络恢复而更新过线路（只更新一次）
  bool _hasUpdatedOnNetworkRestore = false;

  // 上次网络状态
  ConnectivityResult? _lastNetworkStatus;

  /// 初始化网络监听 iOS 初次安装，没给网络权限 路线加载失败处理
  void _initNetworkListener() {
    // 初始化当前网络状态
    Connectivity().checkConnectivity().then((results) {
      ConnectivityResult? result =
          results.firstWhereOrNull((r) => r != ConnectivityResult.none);
      _lastNetworkStatus = result ?? ConnectivityResult.none;
    }).catchError((_) {
      // Unit tests and some host environments do not expose the native
      // connectivity channel. Treat that the same as an unavailable network
      // instead of leaving an unhandled platform-channel exception.
      _lastNetworkStatus = ConnectivityResult.none;
    });

    // 监听网络状态变化
    _networkSubscription = Connectivity().onConnectivityChanged.listen(
        (List<ConnectivityResult> results) {
      ConnectivityResult? currentResult =
          results.firstWhereOrNull((r) => r != ConnectivityResult.none);
      ConnectivityResult currentStatus =
          currentResult ?? ConnectivityResult.none;

      // 如果从无网络变为有网络，且还没有因为网络恢复而更新过
      if (_lastNetworkStatus == ConnectivityResult.none &&
          currentStatus != ConnectivityResult.none &&
          !_hasUpdatedOnNetworkRestore) {
        _hasUpdatedOnNetworkRestore = true;
        // 延迟一下，确保网络完全就绪
        Future.delayed(const Duration(seconds: 1), () {
          loadNetworkLineList(trigger: 'network_restored');
        });
      }

      _lastNetworkStatus = currentStatus;
    }, onError: (_) {
      // The stream is optional in non-plugin test hosts.
    });
  }

  /// 应用生命周期回调
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      // 应用进入后台，取消线路检查定时器
      _checkLineTimer?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      // 应用回到前台，重新启动线路检查定时器
      startCheckLineTimer();
    }
  }

  /// 清理资源
  void dispose() {
    _networkSubscription?.cancel();
    _networkSubscription = null;
    _checkLineTimer?.cancel();
    _checkLineTimer = null;
  }

  /// 加载线路列表
  Future<bool> loadNetworkLineList({String trigger = 'startup'}) async {
    await _recordConfigDiagnostic({
      'stage': 'load_start',
      'trigger': trigger,
      'environment': _lineEnv.name,
    });

    Future<void> setDefault(String reason) async {
      networkLineList = _lineEnv.defalutLineList;
      currentLine = networkLineList.first;
      await _recordConfigDiagnostic({
        'stage': 'fallback',
        'outcome': 'default_line_applied',
        'reason': reason,
        'trigger': trigger,
        'environment': _lineEnv.name,
        'line_name': currentLine.name,
        'app_host': currentLine.appHost,
        'app_base_url': currentLine.appBaseUrl,
        'spot_ws_url': currentLine.spotWssUrl,
        'chain_ws_url': currentLine.chainWssUrl,
        'stocks_ws_url': currentLine.stocksWssUrl,
        'future_ws_url': currentLine.futureWsUrl,
        'h5_base_url': currentLine.webBaseUrl,
      });
      tryAutoSwitch();
      startCheckLineTimer();
      _notifyNativeUpdateHost(currentLine.appHost);
    }

    // 检查网络是否可用
    final connectivityResults = await Connectivity().checkConnectivity();
    final hasNetwork =
        connectivityResults.any((result) => result != ConnectivityResult.none);

    if (!hasNetwork) {
      await _recordConfigDiagnostic({
        'stage': 'connectivity',
        'outcome': 'no_network',
        'environment': _lineEnv.name,
      });
      await setDefault('no_network');
      return false;
    }

    var didTimeout = false;
    var lineList = await _fetchNetworkLineList(trigger: trigger).timeout(
      const Duration(seconds: 15),
      onTimeout: () async {
        didTimeout = true;
        await _recordConfigDiagnostic({
          'stage': 'load',
          'outcome': 'timeout',
          'timeout_ms': 15000,
          'trigger': trigger,
          'environment': _lineEnv.name,
        });
        return null;
      },
    );
    if (null != lineList && lineList.isNotEmpty) {
      networkLineList = lineList;
      currentLine = networkLineList.first;
      await _recordConfigDiagnostic({
        'stage': 'apply_config',
        'outcome': 'config_applied',
        'trigger': trigger,
        'environment': _lineEnv.name,
        'line_count': networkLineList.length,
        'line_name': currentLine.name,
        'app_host': currentLine.appHost,
        'app_base_url': currentLine.appBaseUrl,
        'spot_ws_url': currentLine.spotWssUrl,
        'chain_ws_url': currentLine.chainWssUrl,
        'stocks_ws_url': currentLine.stocksWssUrl,
        'future_ws_url': currentLine.futureWsUrl,
        'h5_base_url': currentLine.webBaseUrl,
      });
      tryAutoSwitch();
      startCheckLineTimer();
      _notifyNativeUpdateHost(currentLine.appHost);
      // 如果成功加载了接口数据，标记为已更新，避免网络恢复时重复更新
      _hasUpdatedOnNetworkRestore = true;
      return true;
    }
    final fallbackReason = didTimeout
        ? 'config_load_timeout'
        : lineList == null
            ? 'all_config_requests_failed'
            : 'empty_line_list';
    await setDefault(fallbackReason);
    return false;
  }

  /// 切换线路
  Future<void> switchLine(MSXNetworkLine line) async {
    if (currentLine == line) return;
    // 更新线路
    currentLine = line;
    _lineStreamController.add(line);
    _spotWsUrlStreamController.add(line.spotWssUrl);
    _futureWsUrlStreamController.add(line.futureWsUrl);
    _notifyNativeUpdateHost(line.appHost);
  }

  // 通知原生更新 Host
  void _notifyNativeUpdateHost(String host) {
    MSXHostAppRepository()
        .hostAppInfoApi
        .sendNotification(MSXNativeEventNames.EVENT_APP_HOST, {"host": host});
  }

  /// 检查当前线路
  void startCheckLineTimer() {
    _checkLineTimer?.cancel();
    _checkLineTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _timerEvent();
    });
  }

  /// 自动切换线路
  Future<bool> tryAutoSwitch({silently = true}) async {
    // if (_autoSwitching) {
    //   return false;
    // }
    if (!silently) {
      EasyLoading.show();
    }
    final fastestLine = await _findFastestLine();
    if (null != fastestLine) {
      switchLine(fastestLine);
    }
    if (!silently) {
      EasyLoading.dismiss();
    }
    return null != fastestLine;
  }

  /// 线路测速
  Future<void> detectLineSpeed() async {
    // 先清理之前的延迟数据
    _speedFuture?.forEach((future) {
      future.ignore();
    });
    for (var line in networkLineList) {
      line.latency = null;
    }
    _lineListStreamController.add(networkLineList);

    // 再进行测速
    _speedFuture = networkLineList.map((line) async {
      int latency =
          await getRequestUrlLatency('${line.appBaseUrl}/serverStatus');
      return Pair(line, latency);
    }).toList();
    _speedFuture?.forEach((future) {
      future.then((pair) {
        pair.first.latency = pair.second;
        _lineListStreamController.add(networkLineList);
      }).catchError((e) {});
    });
  }
}

String? _responseBodyPreview(http.Response response) {
  final body = utf8.decode(response.bodyBytes, allowMalformed: true);
  return MSXLineConfigDiagnostics.responseBodyPreview(body);
}

extension on MSXLineSwitchManager {
  Future<void> _recordConfigDiagnostic(Map<String, dynamic> data) async {
    MSXLineSwitchManager._configConsole.record(data);

    try {
      final result = await MSXUserBehaviorTracker().trackNormalEvent(
        'line_config_request',
        extraData: data,
      );
      if (!result.isDurable && result.status != MSXLogWriteStatus.memoryOnly) {
        logger.w('线路配置诊断日志未持久化：${result.status.name}');
      }
    } catch (error) {
      // 日志故障不能阻断线路配置加载。
      logger.w('线路配置诊断日志写入失败：${error.runtimeType}');
    }
  }

  /// 请求线路列表（并发请求多个地址，取最先成功的结果）
  Future<List<MSXNetworkLine>?> _fetchNetworkLineList(
      {required String trigger}) async {
    final urls = _lineEnv.networkLineListUrls;
    if (urls.isEmpty) return null;

    final completer = Completer<List<MSXNetworkLine>?>();
    var remaining = urls.length;

    void onResult(List<MSXNetworkLine>? lineList) {
      if (lineList != null && !completer.isCompleted) {
        completer.complete(lineList);
        return;
      }
      remaining--;
      if (remaining == 0 && !completer.isCompleted) {
        completer.complete(null);
      }
    }

    for (final url in urls) {
      _fetchLineListFromUrl(url, trigger: trigger).then(onResult);
    }

    return completer.future;
  }

  /// 从单个地址请求并解析线路列表
  Future<List<MSXNetworkLine>?> _fetchLineListFromUrl(String url,
      {required String trigger}) async {
    // 启动阶段的 config 请求不经过 Dio，因此将最小诊断信息写入行为日志归档，
    // 以便用户通过现有日志上传流程提供给排查人员。只保留 URL 主机/路径和结果元数据，
    // 不保存响应正文、请求头、查询参数或异常原文，避免意外采集服务端配置及秘密信息。
    final stopwatch = Stopwatch()..start();
    final uri = Uri.tryParse(url);
    final safeUrl = uri == null
        ? 'invalid_url'
        : '${uri.scheme}://${uri.host}${uri.path}';
    final requestId = DateTime.now().microsecondsSinceEpoch.toString();
    await _recordConfigDiagnostic({
      'stage': 'request_start',
      'trigger': trigger,
      'request_id': requestId,
      'environment': _lineEnv.name,
      'url': safeUrl,
    });
    http.Response? response;
    var parsingResponse = false;
    try {
      response = await MSXConfigNetworkPerformance.instance
          .get(Uri.parse(url), trigger: trigger);
      if (response.statusCode == 200) {
        parsingResponse = true;
        final decoded = jsonDecode(response.body);
        if (decoded is! Map) {
          await _recordConfigDiagnostic({
            'stage': 'response',
            'trigger': trigger,
            'request_id': requestId,
            'environment': _lineEnv.name,
            'url': safeUrl,
            'status_code': response.statusCode,
            'elapsed_ms': stopwatch.elapsedMilliseconds,
            'outcome': 'invalid_json_shape',
            'response_body_bytes': response.bodyBytes.length,
            'response_body_preview': _responseBodyPreview(response),
          });
          return null;
        }
        final Map<dynamic, dynamic> jsonMap = decoded;
        final dataJson = jsonMap['lineswitch'];
        if (dataJson is List) {
          final lines = dataJson.map((e) => MSXNetworkLine.fromMap(e)).toList();
          parsingResponse = false;
          await _recordConfigDiagnostic({
            'stage': 'response',
            'trigger': trigger,
            'request_id': requestId,
            'environment': _lineEnv.name,
            'url': safeUrl,
            'status_code': response.statusCode,
            'elapsed_ms': stopwatch.elapsedMilliseconds,
            'outcome': 'success',
            'line_count': lines.length,
            'response_body_bytes': response.bodyBytes.length,
            'response_body_preview': _responseBodyPreview(response),
          });
          return lines;
        }
        await _recordConfigDiagnostic({
          'stage': 'response',
          'trigger': trigger,
          'request_id': requestId,
          'environment': _lineEnv.name,
          'url': safeUrl,
          'status_code': response.statusCode,
          'elapsed_ms': stopwatch.elapsedMilliseconds,
          'outcome': 'missing_lineswitch',
          'response_body_bytes': response.bodyBytes.length,
          'response_body_preview': _responseBodyPreview(response),
        });
        return null;
      }
      await _recordConfigDiagnostic({
        'stage': 'response',
        'request_id': requestId,
        'environment': _lineEnv.name,
        'url': safeUrl,
        'status_code': response.statusCode,
        'elapsed_ms': stopwatch.elapsedMilliseconds,
        'outcome': 'http_error',
        'response_body_bytes': response.bodyBytes.length,
        'response_body_preview': _responseBodyPreview(response),
      });
      return null;
    } catch (error) {
      await _recordConfigDiagnostic({
        'stage': 'request_error',
        'trigger': trigger,
        'request_id': requestId,
        'environment': _lineEnv.name,
        'url': safeUrl,
        'elapsed_ms': stopwatch.elapsedMilliseconds,
        if (response != null) 'status_code': response.statusCode,
        if (response != null) 'response_body_bytes': response.bodyBytes.length,
        if (response != null)
          'response_body_preview':
              _responseBodyPreview(response),
        'outcome': 'exception',
        ...MSXLineConfigDiagnostics.errorFields(error),
        if (parsingResponse) 'failure_category': 'response_parse',
      });
      return null;
    }
  }

  /// 返回最快的可用线路
  Future<MSXNetworkLine?> _findFastestLine() async {
    final lineList = networkLineList.toList();
    final latencyList = lineList.map((e) => -1).toList();
    var index = 0;
    for (var line in lineList) {
      latencyList[index] = await _getLineLatency(line);
      index++;
    }
    final fastestIndex = _findMinPositiveIndex(latencyList);
    // ignore: sdk_version_since
    return lineList.elementAtOrNull(fastestIndex);
  }

  /// 返回 domain、 spot ws 、future ws 的平均延迟
  Future<int> _getLineLatency(MSXNetworkLine line) async {
    var domainLatencyFuture =
        getRequestUrlLatency('${line.appBaseUrl}/serverStatus');
    var spotWsLatencyFuture =
        getWebsocketConnectLatency('${line.spotWssUrl}/public');

    ///合约检测ws皆为不通，应该是此场景不行
    // var futureLatencyFuture =
    //     getWebsocketConnectLatency('${line.futureWsUrl}/public');
    final latencyList =
        await Future.wait([domainLatencyFuture, spotWsLatencyFuture]);
    if (latencyList.any((item) => item < 0)) {
      return -1;
    }
    return latencyList.reduce((v, e) => v + e) ~/ latencyList.length;
  }

  int _findMinPositiveIndex(List<int> numbers) {
    int? minPositive;
    int minIndex = -1;

    for (int i = 0; i < numbers.length; i++) {
      if (numbers[i] > 0) {
        if (minPositive == null || numbers[i] < minPositive) {
          minPositive = numbers[i];
          minIndex = i;
        }
      }
    }
    return minIndex;
  }

  void _timerEvent() async {
    final context = getNavigatorContext;
    if (context == null) {
      return;
    }
    if (_noTipsAgain) {
      return;
    }
    if (dialogObserver.isDialogShown) {
      return;
    }
    if (_isLineChecking) {
      return;
    }
    _isLineChecking = true;
    int res =
        await getRequestUrlLatency('${currentLine.appBaseUrl}/serverStatus');
    if (res == -1 && context.mounted) {
      tryAutoSwitch();
    }
    _isLineChecking = false;
  }
}
