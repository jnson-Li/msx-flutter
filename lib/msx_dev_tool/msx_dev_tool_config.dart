import 'package:flutter/foundation.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_sp.dart';

class MSXDevToolConfig {

  static final ValueNotifier<bool> _devOpen = ValueNotifier(true);
  static final ValueNotifier<bool> _showWebViewArea = ValueNotifier(false);

  static bool get devOpen => _devOpen.value;

  static ValueListenable<bool> get devOpenListenable => _devOpen;

  static ValueListenable<bool> get showWebViewAreaListenable => _showWebViewArea;

  static void setShowWebViewArea(bool value) {
    _showWebViewArea.value = kDebugMode && value;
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
    if (!value) setShowWebViewArea(false);
    _devOpen.value = value;
  }

  static void initDevOpenConfig()  {
     loadDevOpenConfig();
     loadProxyConfig();
     loadPipConfig();
  }
}
