import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_sp.dart';

class MSXDevToolConfig {

  static bool _devOpen = true;

  static bool get devOpen => _devOpen;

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
    _devOpen = value;
    saveDevOpenConfig();
  }

  static void initDevOpenConfig()  {
     loadDevOpenConfig();
     loadProxyConfig();
     loadPipConfig();
  }
}
