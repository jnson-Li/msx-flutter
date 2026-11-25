import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_itrace.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fixtureUid = '7b708a16-fb21-4521-92d3-d24a00df101a';
  const lineOrigins = [
    'https://h5.example.test',
    'https://app.example.test/',
    'http://insecure.example.test',
    'https://invalid.example.test/market',
  ];
  const channel = MethodChannel('msx/webview_itrace');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  test('iTrace 暂停时可信页面不读取标识或注册脚本', () async {
    var reads = 0;
    var channelCalls = 0;
    final monitor = MSXWebViewITrace(
      lineOrigins,
      installationId: MSXITraceInstallationId(
        read: () {
          reads++;
          return fixtureUid;
        },
        write: (_) => throw StateError('不应重新保存已有安装标识'),
      ),
    );
    messenger.setMockMethodCallHandler(channel, (_) async {
      channelCalls++;
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    for (final url in [
      'https://h5.example.test/preipo',
      'https://app.example.test/about',
    ]) {
      final target = Uri.parse(url);
      expect(monitor.matches(target), isFalse);
      expect(await monitor.install(14, target), isFalse);
    }
    expect(reads, 0);
    expect(channelCalls, 0);
  });

  test('首次生成并保存，重建读取器后复用同一安装标识', () {
    String? stored;
    var writes = 0;
    MSXITraceInstallationId openStore() => MSXITraceInstallationId(
          read: () => stored,
          write: (value) {
            stored = value;
            writes++;
            return true;
          },
        );
    final first = openStore().getOrCreate();
    expect(first, isNotNull);
    expect(first, stored);
    expect(openStore().getOrCreate(), first);
    expect(writes, 1);

    stored = null;
    expect(openStore().getOrCreate(), isNot(first));
    expect(writes, 2);
  });

  test('保存失败不返回临时标识', () {
    final unavailable = MSXITraceInstallationId(
      read: () => null,
      write: (_) => false,
    );
    expect(unavailable.getOrCreate(), isNull);
  });

  test('iTrace 脚本全部位于同一块注释内', () async {
    final script =
        await rootBundle.loadString('assets/webview/itrace_browser.js');
    final trimmed = script.trim();
    expect(trimmed, startsWith('/*'));
    expect(trimmed.indexOf('*/'), trimmed.length - 2);
    expect(
      trimmed,
      contains(
          "script.src = 'https://g.alicdn.com/woodpeckerx/jssdk??wpkReporter.js'"),
    );
  });
}
