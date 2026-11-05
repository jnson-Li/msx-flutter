import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

void main() {
  // MSXLineSwitchManager 单例初始化依赖 WidgetsBinding 与网络监听，
  // 测试环境需先初始化绑定；Connectivity 平台通道异常已被内部 catchError 兜底
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MSXAppInfoManager h5Host 跟随线路切换接口', () {
    setUp(() {
      // 每个用例显式指定当前线路，避免依赖运行环境的默认线路
      MSXLineSwitchManager().currentLine = MSXNetworkLine(
        name: 'line-test',
        mainHost: 'https://api.example.com',
        h5BaseUrl: 'https://h5.example.com',
      );
    });

    test('getBaseH5 使用当前线路的 h5 host 拼接链接', () {
      final url = MSXAppInfoManager().getBaseH5('rate');
      expect(url, 'https://h5.example.com/en/rate');
    });

    test('切换线路后 getBaseH5 使用新线路的 h5 host', () {
      MSXLineSwitchManager().currentLine = MSXNetworkLine(
        name: 'line-test-2',
        mainHost: 'https://api2.example.com',
        h5BaseUrl: 'https://h5-2.example.com',
      );
      final url = MSXAppInfoManager().getBaseH5('affiliate/console');
      expect(url, 'https://h5-2.example.com/en/affiliate/console');
    });

    test('getFixedBaseH5 始终使用 msx.tech，不随当前线路切换', () {
      final url = MSXAppInfoManager().getFixedBaseH5('futures/hash-rate');
      expect(url, 'https://msx.tech/en/futures/hash-rate');

      MSXLineSwitchManager().currentLine = MSXNetworkLine(
        name: 'line-test-2',
        mainHost: 'https://api2.example.com',
        h5BaseUrl: 'https://h5-2.example.com',
      );
      expect(
        MSXAppInfoManager().getFixedBaseH5('futures/hash-rate'),
        'https://msx.tech/en/futures/hash-rate',
      );
    });

    test('getBaseH5JuPayGateway 同样跟随线路 h5 host', () {
      final url = MSXAppInfoManager().getBaseH5MSXPayGateway('scanPayOrder');
      expect(url, 'https://h5.example.com/scanPayOrder');
    });

    test('线路缺失 h5BaseUrl 时回退默认域名，避免拼出非法链接', () {
      MSXLineSwitchManager().currentLine = MSXNetworkLine(name: 'line-no-h5');
      final url = MSXAppInfoManager().getBaseH5('rate');
      expect(url, 'https://msx.tech/en/rate');
    });
  });
}
