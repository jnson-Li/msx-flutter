import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/web_socket/jc_web_socket_v2.dart';
import 'package:msx/msx_apis/web_socket/owned_web_socket_client.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:web_socket_client/web_socket_client.dart' as ws;

class _Client implements io.HttpClient {
  _Client({this.delegate, this.failConfigure = false});
  final io.HttpClient? delegate;
  final bool failConfigure;
  int closes = 0;
  bool? forced;
  @override
  set connectionTimeout(Duration? value) {
    if (failConfigure) throw StateError('mock configuration failure');
    delegate?.connectionTimeout = value;
  }

  @override
  void close({bool force = false}) {
    closes++;
    forced = force;
    delegate?.close(force: force);
  }

  @override
  Future<io.HttpClientRequest> openUrl(String method, Uri url) =>
      delegate!.openUrl(method, url);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Connection extends Stream<ws.ConnectionState> implements ws.Connection {
  final controller = StreamController<ws.ConnectionState>.broadcast();
  @override
  ws.ConnectionState get state => const ws.Connecting();
  @override
  StreamSubscription<ws.ConnectionState> listen(
          void Function(ws.ConnectionState)? onData,
          {Function? onError,
          void Function()? onDone,
          bool? cancelOnError}) =>
      controller.stream.listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);
}

class _Socket implements ws.WebSocket {
  final states = _Connection();
  final incoming = StreamController<dynamic>.broadcast();
  bool failClose = false;
  int closes = 0;
  @override
  ws.Connection get connection => states;
  @override
  Stream<dynamic> get messages => incoming.stream;
  @override
  void close([int? code, String? reason]) {
    closes++;
    if (failClose) throw StateError('mock close failure');
  }

  Future<void> finish() async {
    await states.controller.close();
    await incoming.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Listener extends WebSocketListenerV2 {
  int changes = 0;
  @override
  String get key => 'fixture';
  @override
  List<String> get method => [];
  @override
  bool distributePacket(JCWebSocketV2 service, Map<String, dynamic> data) =>
      true;
  @override
  void connectionDidChanged(JCWebSocketV2 service) {
    changes++;
  }
}

class _NativeHttp extends io.HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late io.Directory directory;
  final tracker = MSXUserBehaviorTracker();
  final services = <JCWebSocketV2>[];
  final sockets = <_Socket>[];
  setUp(() async {
    directory =
        await io.Directory.systemTemp.createTemp('ws_client_lifecycle_');
    tracker.setArchiveKeyForTest(List.filled(64, 'a').join());
    tracker.setLogDatabaseFactory(databaseFactoryFfi);
    tracker.setApplicationDocumentsDirectoryProvider(() async => directory);
    await tracker.initialize();
  });
  tearDown(() async {
    for (final service in services) {
      service.dispose();
    }
    for (final socket in sockets) {
      await socket.finish();
    }
    services.clear();
    sockets.clear();
    await tracker.dispose();
    tracker.setArchiveKeyForTest(null);
    await tracker.debugOverrideLogRootDirectory(null);
    tracker.setApplicationDocumentsDirectoryProvider(null);
    await directory.delete(recursive: true);
  });
  JCWebSocketV2 makeService(List<_Client> clients,
      {bool failConstruct = false,
      _Listener? listener,
      List<ws.Backoff>? backoffs,
      ReconnectConfig reconnectConfig = const ReconnectConfig()}) {
    final service =
        JCWebSocketV2(() => 'ws://fixture.invalid', listener ?? _Listener(),
            reconnectConfig: reconnectConfig,
            customClientFactory: () {
      final client = _Client();
      clients.add(client);
      return client;
    }, socketFactory: (_, backoff, client) {
      backoffs?.add(backoff);
      if (failConstruct) throw StateError('mock constructor failure');
      expect(client, same(clients.last));
      final socket = _Socket();
      sockets.add(socket);
      return socket;
    });
    services.add(service);
    return service;
  }

  test('真实连接实例合并重复后台诊断，不减少业务生命周期回调，释放时汇总', () async {
    final listener = _Listener();
    final clients = <_Client>[];
    final service = makeService(clients, listener: listener);
    for (var i = 0; i < 100; i++) {
      service.onAppLifecycleChanged(true);
    }
    service.dispose();
    service.dispose();
    await tracker.flushLogs();
    final events = <Map<String, dynamic>>[];
    await for (final file in directory.list(recursive: true)) {
      if (file is io.File && file.path.endsWith('.json')) {
        events.addAll((jsonDecode(await file.readAsString()) as List)
            .cast<Map<String, dynamic>>());
      }
    }
    final extras = events.map((e) => e['extra_data']).whereType<Map>();
    final pauses = extras.where((e) => e['action'] == 'app_paused');
    final summaries = extras.where((e) =>
        e['action'] == 'diagnostic_suppressed' && e['source_action'] == 'app_paused');
    expect(pauses.length, lessThan(100));
    expect(summaries, hasLength(1));
    expect(pauses.length + (summaries.single['suppressed_count'] as int), 100);
    expect(listener.changes, 100);
    expect(clients, isEmpty);
  });

  test('重试等待按配置增长并保持在 60 秒上限，成功后可重置', () {
    final backoff = const ReconnectConfig().createBackoff();
    expect(List.generate(9, (_) => backoff.next().inSeconds),
        [1, 2, 4, 8, 16, 32, 60, 60, 60]);
    backoff.reset();
    expect(backoff.next(), const Duration(seconds: 1));
  });

  test('重试使用配置的倍率和非二次幂上限', () {
    final backoff = const ReconnectConfig(
      initialInterval: 2,
      maxInterval: 5,
      backoffMultiplier: 1.5,
    ).createBackoff();
    expect(List.generate(5, (_) => backoff.next().inMilliseconds),
        [2000, 3000, 4500, 5000, 5000]);
  });

  test('单次握手失败和配置异常均释放专用客户端', () async {
    final client = _Client();
    await expectLater(
        connectWithOwnedHttpClient('ws://fixture.invalid',
            clientFactory: () => client,
            connector: (_, __) async => throw const io.SocketException('mock')),
        throwsA(isA<io.SocketException>()));
    expect(client.closes, 1);
    expect(client.forced, isTrue);
    final invalid = _Client(failConfigure: true);
    await expectLater(
        connectWithOwnedHttpClient('ws://fixture.invalid',
            clientFactory: () => invalid),
        throwsStateError);
    expect(invalid.closes, 1);
  });

  // 使用本机临时端口，服务由测试自身创建；不访问外部网络或依赖可用的业务服务。
  test('真实握手后关闭 HttpClient，WebSocket 仍可双向收发', () async {
    final server = await io.HttpServer.bind(io.InternetAddress.loopbackIPv4, 0);
    io.WebSocket? peer;
    final subscription = server.listen((request) async {
      peer = await io.WebSocketTransformer.upgrade(request);
      peer!.listen((event) {
        peer!.add('echo:$event');
      });
    });
    final client = _Client(
        delegate: io.HttpOverrides.runWithHttpOverrides(
            () => io.HttpClient(), _NativeHttp()));
    io.WebSocket? socket;
    try {
      socket = await connectWithOwnedHttpClient('ws://127.0.0.1:${server.port}',
          clientFactory: () => client);
      expect(client.closes, 1);
      expect(client.forced, isTrue);
      final reply = socket.first;
      socket.add('fixture');
      expect(await reply.timeout(const Duration(seconds: 3)), 'echo:fixture');
    } finally {
      await socket?.close();
      await peer?.close();
      await subscription.cancel();
      await server.close(force: true);
    }
  });

  test('V2 未填写手动代理也向连接组件传入专用 HttpClient', () async {
    final service = JCWebSocketV2(() => 'ws://fixture.invalid', _Listener(),
        socketFactory: (_, __, client) {
      expect(client, isNotNull);
      final socket = _Socket();
      sockets.add(socket);
      return socket;
    });
    services.add(service);
    expect(await service.connect(), isTrue);
  });

  test('V2 自动重连期间保留客户端，主动断开和重复释放只关闭一次', () async {
    final clients = <_Client>[];
    final service = makeService(clients);
    expect(await service.connect(), isTrue);
    sockets.single.states.controller.add(const ws.Reconnecting());
    await Future<void>.delayed(Duration.zero);
    expect(clients.single.closes, 0);
    service.disconnect();
    service.dispose();
    expect(clients.single.closes, 1);
    expect(clients.single.forced, isTrue);
  });

  test('V2 替换连接释放旧客户端，并发 connect 不创建重复组件', () async {
    final clients = <_Client>[];
    final service = makeService(clients);
    await service.connect();
    final first = service.connect();
    final second = service.connect();
    expect(identical(first, second), isTrue);
    expect(await first, isTrue);
    expect(clients.length, 2);
    expect(clients.first.closes, 1);
    expect(clients.last.closes, 0);
    service.dispose();
    expect(clients.last.closes, 1);
  });

  test('V2 后台释放，前台重新创建；等待替换时销毁不复活连接', () async {
    final clients = <_Client>[];
    final listener = _Listener();
    final service = makeService(clients, listener: listener);
    await service.connect();
    final previousChanges = listener.changes;
    service.onAppLifecycleChanged(true);
    expect(listener.changes, previousChanges + 1);
    expect(service.connectStatus, WSConnectStatus.disconnected);
    expect(clients.single.closes, 1);
    expect(await service.connect(), isFalse);
    service.onAppLifecycleChanged(false);
    await service.connect();
    expect(clients.length, 2);
    final replacement = service.connect();
    service.dispose();
    expect(await replacement, isFalse);
    expect(clients.length, 2);
    expect(clients.every((c) => c.closes == 1), isTrue);
  });

  test('V2 替换等待中切换后台再回前台，旧任务不阻止新连接', () async {
    final clients = <_Client>[];
    final service = makeService(clients);
    await service.connect();
    final obsolete = service.connect();
    service.onAppLifecycleChanged(true);
    service.onAppLifecycleChanged(false);
    expect(await service.connect(), isTrue);
    expect(await obsolete, isFalse);
    expect(clients.length, 2);
    expect(clients.first.closes, 1);
    expect(clients.last.closes, 0);
  });

  test('V2 构造失败及 socket.close 抛错仍释放客户端', () async {
    final failedClients = <_Client>[];
    expect(await makeService(failedClients, failConstruct: true).connect(),
        isFalse);
    expect(failedClients.single.closes, 1);
    final clients = <_Client>[];
    final service = makeService(clients);
    await service.connect();
    sockets.last.failClose = true;
    service.dispose();
    expect(clients.single.closes, 1);
  });

  test('V2 自动重连组件终止后释放客户端并重新创建连接', () async {
    // 模拟底层耗尽一轮重试：组件必须重新创建，并延续失败前的等待进度。
    final clients = <_Client>[];
    final backoffs = <ws.Backoff>[];
    final service = makeService(
      clients,
      backoffs: backoffs,
    );
    await service.connect();
    await sockets.single.states.controller.close();
    expect(clients.single.closes, 1);
    expect(service.connectStatus, WSConnectStatus.connectFailed);
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(clients.length, 2);
    expect(clients.last.closes, 0);
    expect(backoffs.last, same(backoffs.first));
    expect(backoffs.last.next(), const Duration(seconds: 2));
    sockets.last.states.controller.add(const ws.Connected());
    await Future<void>.delayed(Duration.zero);
    expect(backoffs.last.next(), const Duration(seconds: 1));
    service.dispose();
    expect(clients.last.closes, 1);
  });

  test('V2 等待重新创建连接时，后台、主动断开和销毁均停止重试', () async {
    // 三种结束路径均在重试定时器触发前执行，不能因旧任务再次建立连接。
    final clients = <_Client>[];
    for (final action in ['background', 'disconnect', 'dispose']) {
      final service = makeService(clients);
      await service.connect();
      await sockets.last.states.controller.close();
      if (action == 'background') {
        service.onAppLifecycleChanged(true);
      } else if (action == 'disconnect') {
        service.disconnect();
      } else {
        service.dispose();
      }
    }
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(clients.length, 3);
    expect(clients.every((client) => client.closes == 1), isTrue);
  });
}
