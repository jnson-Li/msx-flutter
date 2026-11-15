import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_domain_selector.dart';

import 'web_game_test_support.dart';

MSXWebGameDomainSelector buildSelector({
  required bool production,
  required Future<int> Function(String) probe,
}) {
  return MSXWebGameDomainSelector(
    probe: probe,
    isProduction: () => production,
    openPlatformBaseUrl: () => production
        ? 'https://x.msx.com/open-api'
        : 'https://test.test9529.xyz/open-api-dev',
  );
}

void main() {
  group('开放平台接口域名', () {
    test('取注入的 base 并去掉结尾斜杠，不论环境都不测速', () async {
      var probes = 0;
      for (final production in [true, false]) {
        final selector = MSXWebGameDomainSelector(
          probe: (_) async {
            probes++;
            return 1;
          },
          isProduction: () => production,
          openPlatformBaseUrl: () => 'https://app.line-host.com/open-api/',
        );
        expect(await selector.resolveOpenPlatformBaseUrl(),
            'https://app.line-host.com/open-api');
      }
      expect(probes, 0);
    });
  });

  group('镜像探测', () {
    test('2xx 与 4xx 视为可达并返回延迟', () async {
      for (final status in [200, 404]) {
        final latency = await MSXWebGameDomainSelector.probeBaseUrl(
          'https://m.test/',
          adapter: FakeHttpAdapter([FakeResponse(status, '')]),
        );
        expect(latency, greaterThanOrEqualTo(0));
      }
    });

    test('5xx 视为镜像故障：探测抛错，不会被选为最快镜像', () async {
      await expectLater(
        MSXWebGameDomainSelector.probeBaseUrl(
          'https://m.test/',
          adapter: FakeHttpAdapter([const FakeResponse(503, '')]),
        ),
        throwsA(isA<DioException>()),
      );
    });
  });

  group('H5 地址改写', () {
    test('正式环境把 agent.quantpic.com 换成最快镜像并保留路径、查询和锚点', () async {
      final selector = buildSelector(
        production: true,
        probe: (base) async => base.contains('msxmfed') ? 1 : 9,
      );
      expect(
        await selector
            .rewriteAccessibleH5Url('https://agent.quantpic.com/a/b?x=1#h'),
        'https://agent.msxmfed.click/a/b?x=1#h',
      );
      expect(
          await selector.rewriteAccessibleH5Url('https://agent.quantpic.com'),
          'https://agent.msxmfed.click/');
    });

    test('非正式环境、其他域名、非法地址原样返回', () async {
      final test = buildSelector(production: false, probe: (_) async => 1);
      expect(await test.rewriteAccessibleH5Url('https://agent.quantpic.com/'),
          'https://agent.quantpic.com/');
      final prod = buildSelector(production: true, probe: (_) async => 1);
      expect(await prod.rewriteAccessibleH5Url('https://other.com/'),
          'https://other.com/');
      expect(await prod.rewriteAccessibleH5Url('not a url'), 'not a url');
      expect(await prod.rewriteAccessibleH5Url(''), '');
    });

    test('resetSelection 后重新测速：已失效的镜像不会继续被复用', () async {
      var msxmfedDown = false;
      final selector = buildSelector(
        production: true,
        probe: (base) async {
          if (base.contains('msxmfed') && msxmfedDown) {
            throw StateError('down');
          }
          return base.contains('msxmfed') ? 1 : 9;
        },
      );
      const url = 'https://agent.quantpic.com/x';
      expect(await selector.rewriteAccessibleH5Url(url),
          'https://agent.msxmfed.click/x');

      // 镜像选中后失效：不重置时仍复用缓存结果。
      msxmfedDown = true;
      expect(await selector.rewriteAccessibleH5Url(url),
          'https://agent.msxmfed.click/x');

      selector.resetSelection();
      expect(await selector.rewriteAccessibleH5Url(url),
          'https://agent.msxnpci.click/x');
    });

    test('镜像全部探测失败时保留原地址', () async {
      final selector = buildSelector(
        production: true,
        probe: (_) async => throw StateError('down'),
      );
      expect(
          await selector.rewriteAccessibleH5Url('https://agent.quantpic.com/x'),
          'https://agent.quantpic.com/x');
    });
  });
}
