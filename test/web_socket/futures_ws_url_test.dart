import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_env.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';

void main() {
  // 校验 develop（原 demo 环境）远程线路配置入口与默认 API、H5、各 WebSocket 源站保持一致。
  test('develop bootstrap keeps the API, H5 and WebSocket origins aligned', () {
    const env = MSXLineSwitchEnv.develop;
    final line = env.defalutLineList.single;
    expect(env.networkLineListUrls,
        ['https://dev.msxzcun.click/public/app/config.json']);
    expect(line.mainHost, 'https://dev.msxzcun.click');
    expect(line.h5BaseUrl, line.mainHost);
    expect(line.onChainWs, 'wss://dev.msxzcun.click');
    expect(line.spotWs, 'wss://sws-dev.msxzcun.click');
    expect(line.futureWs, 'wss://fws-dev.msxzcun.click');
  });

  test('QA bootstrap keeps the API, H5 and WebSocket origins aligned', () {
    const env = MSXLineSwitchEnv.test;
    final line = env.defalutLineList.single;
    expect(env.networkLineListUrls,
        ['https://qa.msxzcun.click/public/app/config.json']);
    expect(line.mainHost, 'https://qa.msxzcun.click');
    expect(line.h5BaseUrl, line.mainHost);
    expect(line.onChainWs, 'wss://qa.msxzcun.click');
    expect(line.spotWs, 'wss://sws-qa.msxzcun.click');
    expect(line.futureWs, 'wss://fws-qa.msxzcun.click');
  });


  // 线路可以来自默认值、接口或旧缓存；连接器追加端点时不能再次拼接行情路径。
  for (final value in [
    'wss://fws-pre.msxzcun.click',
    'wss://fws-pre.msxzcun.click/',
    'wss://fws-pre.msxzcun.click/market',
    'wss://fws-pre.msxzcun.click/market/',
    'fws-pre.msxzcun.click/market',
  ]) {
    test('normalizes futures root from $value', () {
      final line = MSXNetworkLine(futureWs: value);
      expect(
          '${line.futureWsUrl}/market', 'wss://fws-pre.msxzcun.click/market');
      expect('${line.futureWsUrl}/user', 'wss://fws-pre.msxzcun.click/user');
    });
  }
  test('origin normalization keeps scheme and port and removes configured paths', () {
    expect(MSXNetworkLine(futureWs: 'ws://localhost:8080/market/').futureWsUrl,
        'ws://localhost:8080');
    expect(
        MSXNetworkLine(futureWs: 'wss://fixture.invalid/gateway/market')
            .futureWsUrl,
        'wss://fixture.invalid');
    expect(
        MSXNetworkLine(futureWs: 'wss://fixture.invalid/fws-mock').futureWsUrl,
        'wss://fixture.invalid');
  });
  test('default environments build a single futures market endpoint', () {
    for (final env in MSXLineSwitchEnv.values) {
      final line = env.defalutLineList.first;
      expect(Uri.parse('${line.futureWsUrl}/market').path, '/market');
      expect(Uri.parse('${line.futureWsUrl}/user').path, '/user');
    }
  });
  test('default environments append spot endpoints directly to the origin', () {
    for (final env in MSXLineSwitchEnv.values) {
      final line = env.defalutLineList.first;
      final origin = wsOrigin(line.spotWs);
      expect(line.spotWssUrl, origin);
      expect(Uri.parse('$origin/public').path, '/public');
      expect(Uri.parse('$origin/private').path, '/private');
    }
  });

  // 原有接口约定只使用源站；配置路径交由连接器按实际频道重新拼接。
  // 同时验证现货、合约、IM 和模拟盘，避免为了旧断言改变线上连接地址。
  for (final path in ['market', 'market/public', 'market/private', 'market/user',
    'market/market', 'user/']) {
    test('normalizes complete channel /gateway/$path', () {
      final line = MSXNetworkLine(
        spotWs: 'wss://fixture.invalid/gateway/$path',
        futureWs: 'wss://fixture.invalid/gateway/$path',
      );
      expect(line.futureWsUrl, 'wss://fixture.invalid');
      expect(line.spotWssUrl, 'wss://fixture.invalid');
      expect('${line.spotWssUrl}/public', 'wss://fixture.invalid/public');
      expect('${line.spotWssUrl}/private', 'wss://fixture.invalid/private');
      expect('${line.spotWssUrl}/im', 'wss://fixture.invalid/im');
      expect('${line.spotWssUrl}/fws-mock/market',
          'wss://fixture.invalid/fws-mock/market');
    });
  }

  test('keeps port while removing configured paths, query and fragment', () {
    final line = MSXNetworkLine(
      futureWs: 'ws://localhost:8080/gateway/fws-mock/market?channel=old#old',
    );
    expect('${line.futureWsUrl}/market',
        'ws://localhost:8080/market');
  });

  test('blank configuration stays empty', () {
    for (final raw in [null, '', '   ']) {
      final line = MSXNetworkLine(spotWs: raw, futureWs: raw);
      expect(wsOrigin(raw), isEmpty);
      expect(line.spotWssUrl, isEmpty);
      expect(line.futureWsUrl, isEmpty);
    }
  });

  // 归一化仅用于连接地址，原始配置及持久化数据继续保留服务端下发的完整值。
  test('normalization does not rewrite raw line configuration or its cache', () {
    const raw = 'ws://localhost:8080/gateway/market?channel=old#old';
    final line = MSXNetworkLine(spotWs: raw, futureWs: raw);
    expect(line.spotWssUrl, 'ws://localhost:8080');
    expect(line.futureWsUrl, 'ws://localhost:8080');
    expect(line.spotWs, raw);
    expect(line.futureWs, raw);
    expect(line.toMap()['spotWs'], raw);
    expect(line.toMap()['futureWs'], raw);
  });
}
