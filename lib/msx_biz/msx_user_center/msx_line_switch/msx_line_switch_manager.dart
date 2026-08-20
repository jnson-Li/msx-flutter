import 'dart:async';
import 'dart:convert';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_env_config.dart';
import 'package:get/get_navigation/src/root/parse_route.dart';
import 'package:http/http.dart' as http;

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_widgets/msx_alert.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_env.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_ping.dart';

class MSXLineSwitchManager with WidgetsBindingObserver {
  /// 单利
  MSXLineSwitchManager._() {
    // 监听应用生命周期
    WidgetsBinding.instance.addObserver(this);
    // 初始化网络监听
    _initNetworkListener();
  }

  static late final _instance = MSXLineSwitchManager._();

  factory MSXLineSwitchManager() => _instance;

  MSXLineSwitchEnv get _lineEnv {
    if (isDevelopEnv) {
      return MSXLineSwitchEnv.develop;
    } else if (isTestEnv) {
      return MSXLineSwitchEnv.qa;
    } else if (isPreEnv) {
      return MSXLineSwitchEnv.pre;
    } else if (isPrdEnv) {
      return MSXLineSwitchEnv.line;
    }
    return MSXLineSwitchEnv.line;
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
  String get webWalletBaseUrl => currentLine.webBaseUrl.replaceFirst("www", "wallet");

  // 线路流数据
  final _lineListStreamController =
      StreamController<List<MSXNetworkLine>>.broadcast();
  final _lineStreamController = StreamController<MSXNetworkLine>.broadcast();
  final _spotWsUrlStreamController = StreamController<String>.broadcast();
  final _futureWsUrlStreamController = StreamController<String>.broadcast();

  // 用于业务监听线路更新的 Stream
  Stream<List<MSXNetworkLine>> get lineListStream =>
      _lineListStreamController.stream;

  Stream<MSXNetworkLine> get networkLineStream =>
      _lineStreamController.stream;

  Stream<String> get spotWsUrlStream => _spotWsUrlStreamController.stream;

  Stream<String> get futureWsUrlStream => _futureWsUrlStreamController.stream;

  // 是否在自动切换中
  bool _autoSwitching = false;

  // 测速任务
  List<Future>? _speedFuture;

  // 检测线路可用定时器
  Timer? _checkLineTimer;

  // 不再提示
  bool _noTipsAgain = false;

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
      ConnectivityResult? result = results.firstWhereOrNull((r) => r != ConnectivityResult.none);
      _lastNetworkStatus = result ?? ConnectivityResult.none;
    });

    // 监听网络状态变化
    _networkSubscription = Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      ConnectivityResult? currentResult = results.firstWhereOrNull((r) => r != ConnectivityResult.none);
      ConnectivityResult currentStatus = currentResult ?? ConnectivityResult.none;

      // 如果从无网络变为有网络，且还没有因为网络恢复而更新过
      if (_lastNetworkStatus == ConnectivityResult.none && 
          currentStatus != ConnectivityResult.none && 
          !_hasUpdatedOnNetworkRestore) {
        _hasUpdatedOnNetworkRestore = true;
        // 延迟一下，确保网络完全就绪
        Future.delayed(const Duration(seconds: 1), () {
          loadNetworkLineList();
        });
      }

      _lastNetworkStatus = currentStatus;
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
  Future<bool> loadNetworkLineList() async {
    void setDefault() {
      networkLineList = _lineEnv.defalutLineList;
      currentLine = networkLineList.first;
      tryAutoSwitch();
      startCheckLineTimer();
      _notifyNativeUpdateHost(currentLine.appHost);
    }

    // 检查网络是否可用
    final connectivityResults = await Connectivity().checkConnectivity();
    final hasNetwork = connectivityResults.any((result) => result != ConnectivityResult.none);
    
    if (!hasNetwork) {
      setDefault();
      return false;
    }

    var lineList = await _fetchNetworkLineList().timeout(
      const Duration(seconds: 15),
      onTimeout: () {
        setDefault();
        return null;
      },
    );
    if (null != lineList && lineList.isNotEmpty) {
      networkLineList = lineList;
      currentLine = networkLineList.first;
      tryAutoSwitch();
      startCheckLineTimer();
      _notifyNativeUpdateHost(currentLine.appHost);
      // 如果成功加载了接口数据，标记为已更新，避免网络恢复时重复更新
      _hasUpdatedOnNetworkRestore = true;
      return true;
    }
    setDefault();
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
    // _autoSwitching = true;
    final fastestLine = await _findFastestLine();
    if (null != fastestLine) {
      switchLine(fastestLine);
    }
    // _autoSwitching = false;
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

extension on MSXLineSwitchManager {
  /// 请求线路列表（并发请求多个地址，取最先成功的结果）
  Future<List<MSXNetworkLine>?> _fetchNetworkLineList() async {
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
      _fetchLineListFromUrl(url).then(onResult);
    }

    return completer.future;
  }

  /// 从单个地址请求并解析线路列表
  Future<List<MSXNetworkLine>?> _fetchLineListFromUrl(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final Map<dynamic, dynamic> jsonMap = jsonDecode(response.body);
        final dataJson = jsonMap['lineswitch'];
        if (dataJson is List) {
          return dataJson.map((e) => MSXNetworkLine.fromMap(e)).toList();
        }
      }
      return null;
    } catch (e) {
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
