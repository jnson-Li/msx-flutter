import 'package:flutter/foundation.dart';
import 'package:msx/main.dart' show kEnableDevTool, kIsStorePackage;
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_config_console.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_sp.dart';

class MSXDevToolConfig {

  static final ValueNotifier<bool> _devOpen = ValueNotifier(true);
  static final ValueNotifier<bool> _showWebViewArea = ValueNotifier(false);
  static final ValueNotifier<bool> _inspectUncompressedJson =
      ValueNotifier(false);

  static bool get devOpen => _devOpen.value;

  /// 工具入口和诊断能力共用包类型、构建参数及本次运行的开关。
  static bool get isAvailable => MSXLineConfigConsole.shouldEnable(
        isDebug: kDebugMode,
        devToolEnabled: kEnableDevTool,
        isStorePackage: kIsStorePackage,
        devToolOpen: true,
      );

  static bool get isEnabled => isAvailable && devOpen;

  static ValueListenable<bool> get devOpenListenable => _devOpen;

  static ValueListenable<bool> get showWebViewAreaListenable => _showWebViewArea;

  static void setShowWebViewArea(bool value) {
    _showWebViewArea.value = value && isEnabled;
  }

  static ValueListenable<bool> get inspectUncompressedJsonListenable =>
      _inspectUncompressedJson;

  static bool get inspectUncompressedJson =>
      isEnabled && _inspectUncompressedJson.value;

  static void setInspectUncompressedJson(bool value) {
    _inspectUncompressedJson.value = value && isEnabled;
  }

  static String _proxyIp = '';
  static String _proxyPort = '';
  static String _pipId = '';

  static String get pipId => _pipId;

  static String get proxyIp => _proxyIp;

  static String get proxyPort => _proxyPort;

  static set pipId(String value) {
    _pipId = value;
    savePipConfig();
  }

  static set proxyIp(String value) {
    _proxyIp = value;
    saveProxyConfig();
  }

  static set proxyPort(String value) {
    _proxyPort = value;
    saveProxyConfig();
  }

  static set devOpen(bool value) {
    setDevOpenForCurrentRun(value);
  }

  // 关闭仅影响当前进程，并通知根部工具层立即移除悬浮入口与已打开的面板。
  static void setDevOpenForCurrentRun(bool value) {
    if (!value) {
      setShowWebViewArea(false);
      setInspectUncompressedJson(false);
    }
    _devOpen.value = value;
  }

  static void initDevOpenConfig()  {
     loadDevOpenConfig();
     loadProxyConfig();
     loadPipConfig();
  }
}
