import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http_proxy/http_proxy.dart';

const msxDebugProxyEnabled =
    kDebugMode || bool.fromEnvironment('ENABLE_DEVTOOL', defaultValue: false);

/// 系统代理与证书作为同一快照更新，避免网络切换时混用新旧配置。
class MSXProxySnapshot {
  MSXProxySnapshot({this.proxy, this.context});

  final Uri? proxy;
  final SecurityContext? context;
}

Uri? msxParseProxy(String? host, String? port) {
  final name = host?.trim() ?? '';
  final number = int.tryParse(port ?? '');
  if (name.isEmpty ||
      number == null ||
      number < 1 ||
      number > 65535 ||
      RegExp(r'[\s;/@?#]').hasMatch(name)) {
    return null;
  }
  try {
    return Uri(scheme: 'http', host: name, port: number);
  } on FormatException {
    // 非法 IPv6 或主机格式不能进入 Dio 回调导致所有请求失败。
    return null;
  }
}

Future<MSXProxySnapshot> _loadSystemProxy() async {
  final value = await HttpProxy.createHttpProxy();
  final context =
      msxCreateProxySecurityContext(value.certs?.values ?? <Uint8List>[]);
  return MSXProxySnapshot(
    proxy: msxParseProxy(value.host, value.port),
    context: context,
  );
}

/// Android 插件返回 DER；转换为 PEM 导入独立上下文，不修改共享 defaultContext。
SecurityContext msxCreateProxySecurityContext(
    Iterable<List<int>> certificates) {
  final context = SecurityContext(withTrustedRoots: true);
  for (final certificate in certificates) {
    final pem =
        '-----BEGIN CERTIFICATE-----\n${base64Encode(certificate)}\n-----END CERTIFICATE-----\n';
    context.setTrustedCertificatesBytes(utf8.encode(pem));
  }
  return context;
}

/// 应用级调试网络配置：首次请求前初始化，前台/网络变化时刷新。
/// 与应用同寿命；dispose 负责解除监听并恢复原来的 HttpOverrides。
class MSXDebugProxy extends HttpOverrides with WidgetsBindingObserver {
  MSXDebugProxy({
    this.enabled = msxDebugProxyEnabled,
    Future<MSXProxySnapshot> Function()? loader,
  }) : _loader = loader ?? _loadSystemProxy;

  static final instance = MSXDebugProxy();
  final bool enabled;
  final Future<MSXProxySnapshot> Function() _loader;
  MSXProxySnapshot _snapshot = MSXProxySnapshot();
  int revision = 0;
  int _generation = 0;
  bool _started = false;
  HttpOverrides? _previous;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Uri? get proxy => enabled ? _snapshot.proxy : null;

  Future<void> initialize() async {
    if (!enabled || _started) return;
    _started = true;
    _previous = HttpOverrides.current;
    await refresh();
    if (!_started) return;
    HttpOverrides.global = this;
    WidgetsBinding.instance.addObserver(this);
    _subscription = Connectivity().onConnectivityChanged.listen(
      (_) => unawaited(refresh()),
      onError: (Object error) {
        debugPrint('Debug proxy network listener failed: ${error.runtimeType}');
      },
    );
  }

  Future<void> refresh() async {
    if (!enabled) return;
    final generation = ++_generation;
    try {
      final next = await _loader().timeout(const Duration(seconds: 3));
      if (generation != _generation) return;
      _snapshot = next;
      revision++;
    } catch (error) {
      if (generation != _generation) return;
      // 无法读取系统配置时清除旧代理，保留正常 TLS 校验，并只记录异常类型。
      _snapshot = MSXProxySnapshot();
      revision++;
      debugPrint('Debug proxy refresh failed: ${error.runtimeType}');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(
      context ?? (enabled ? _snapshot.context : null),
    );
    if (enabled) client.findProxy = (_) => proxyDirective(proxy);
    return client;
  }

  static String proxyDirective(Uri? proxy) =>
      proxy == null ? 'DIRECT' : 'PROXY ${proxy.authority}';

  HttpClient createClient(Uri? manualProxy) {
    // 保留调用方的 zone HttpOverrides（例如测试隔离），同时使用独立测试 CA。
    final client = HttpClient(context: enabled ? _snapshot.context : null);
    if (enabled) {
      client.findProxy = (_) => proxyDirective(manualProxy ?? proxy);
    }
    return client;
  }

  /// HTTP/2 直接建立 Socket，必须显式传入代理和独立的证书上下文。
  void configureHttp2(ClientSetting settings, Uri? manualProxy) {
    if (!enabled) return;
    settings.proxy = manualProxy ?? proxy;
    settings.context = _snapshot.context;
  }

  Future<void> dispose() async {
    ++_generation;
    if (!_started) return;
    _started = false;
    WidgetsBinding.instance.removeObserver(this);
    await _subscription?.cancel();
    _subscription = null;
    if (identical(HttpOverrides.current, this)) {
      HttpOverrides.global = _previous;
    }
  }
}

HttpClientAdapter msxCreateNetworkAdapter({
  MSXDebugProxy? service,
  Uri? Function()? manualProxy,
}) {
  final proxy = service ?? MSXDebugProxy.instance;
  if (!proxy.enabled) {
    return Http2Adapter(
      ConnectionManager(idleTimeout: const Duration(seconds: 100)),
    );
  }
  return MSXDebugProxyAdapter(proxy, manualProxy: manualProxy);
}

/// 快照或手动配置变化后新请求切换连接池，旧请求（含重定向和流式响应）完成后再释放。
class MSXDebugProxyAdapter implements HttpClientAdapter {
  MSXDebugProxyAdapter(this.service, {this.manualProxy});

  final MSXDebugProxy service;
  final Uri? Function()? manualProxy;
  final Set<_ProxyPool> _pools = {};
  _ProxyPool? _pool;
  int _revision = -1;
  Uri? _manual;
  bool _closed = false;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (_closed) throw StateError('Debug proxy adapter is closed');
    final manual = manualProxy?.call();
    if (_pool == null || _revision != service.revision || manual != _manual) {
      if (_pool != null) _retire(_pool!);
      _revision = service.revision;
      _manual = manual;
      final settings = ClientSetting();
      service.configureHttp2(settings, manual);
      // 保留 HTTP/2 协商；仅服务端不支持 h2 时使用依赖原有的协议回退。
      // 同一连接池的 h2 和回退客户端共享固定快照，避免刷新时混用代理和证书。
      _pool = _ProxyPool(Http2Adapter(
        ConnectionManager(
          idleTimeout: const Duration(seconds: 100),
          supportedProtocols: const ['h2', 'http/1.1'],
          onClientCreate: (_, target) {
            target.proxy = settings.proxy;
            target.context = settings.context;
          },
        ),
        fallbackAdapter: IOHttpClientAdapter(createHttpClient: () {
          final client = HttpClient(context: settings.context);
          client.findProxy =
              (_) => MSXDebugProxy.proxyDirective(settings.proxy);
          return client;
        }),
      ));
      _pools.add(_pool!);
    }
    final pool = _pool!;
    pool.users++;
    try {
      final response =
          await pool.adapter.fetch(options, requestStream, cancelFuture);
      response.stream = _releaseAfter(response.stream, pool);
      return response;
    } catch (_) {
      _release(pool);
      rethrow;
    }
  }

  Stream<Uint8List> _releaseAfter(
      Stream<Uint8List> stream, _ProxyPool pool) async* {
    try {
      yield* stream;
    } finally {
      _release(pool);
    }
  }

  void _release(_ProxyPool pool) {
    pool.users--;
    if (pool.retired && pool.users == 0) _disposePool(pool);
  }

  void _retire(_ProxyPool pool) {
    pool.retired = true;
    if (pool.users == 0) _disposePool(pool);
  }

  void _disposePool(_ProxyPool pool) {
    if (!_pools.remove(pool)) return;
    // 当前依赖的 Http2Adapter.close 只释放 HTTP/2 池，回退池需要显式关闭。
    pool.adapter.close(force: true);
    pool.adapter.fallbackAdapter.close(force: true);
  }

  @override
  void close({bool force = false}) {
    _closed = true;
    for (final pool in _pools.toList()) {
      if (force) {
        _disposePool(pool);
      } else {
        _retire(pool);
      }
    }
  }
}

class _ProxyPool {
  _ProxyPool(this.adapter);

  final Http2Adapter adapter;
  int users = 0;
  bool retired = false;
}
