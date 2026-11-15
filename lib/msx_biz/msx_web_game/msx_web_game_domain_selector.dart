import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'msx_web_game_config.dart';

/// 探测一个域名，返回延迟（毫秒）；网络失败或超时抛出异常。
typedef MSXDomainProbe = Future<int> Function(String baseUrl);

/// 一组互为镜像的域名，选中结果缓存在进程内，避免每次打开页面重复测速。
class _MirrorRule {
  _MirrorRule(this.pool);

  final List<String> pool;
  String selected = '';
  Future<String>? selecting;
}

/// 正式环境免翻墙域名选择，对应 RN `agentDomainSelector.js`。
///
/// - 开放平台接口：非正式环境用测试开放平台，正式环境用当前项目线路域名；
/// - H5 地址：正式环境把 `agent.quantpic.com` 换成延迟最低的镜像域名。
///
/// 非正式环境、非目标域名、镜像全部探测失败时，都原样使用原地址。
class MSXWebGameDomainSelector {
  MSXWebGameDomainSelector({
    MSXDomainProbe? probe,
    bool Function()? isProduction,
    String Function()? openPlatformBaseUrl,
  })  : _probe = probe ?? _defaultProbe,
        _isProduction = isProduction ?? isWebGameProductionEnv,
        _openPlatformBaseUrl =
            openPlatformBaseUrl ?? resolveWebGameOpenPlatformBaseUrl;

  /// 正式环境全局共用的实例，镜像选择结果在 App 运行期内复用。
  static final MSXWebGameDomainSelector shared = MSXWebGameDomainSelector();

  static const Duration probeTimeout = Duration(seconds: 5);
  static const String quantpicHost = 'agent.quantpic.com';

  final MSXDomainProbe _probe;
  final bool Function() _isProduction;
  final String Function() _openPlatformBaseUrl;

  final _MirrorRule _agentRule = _MirrorRule([
    'https://agent.msxnpci.click',
    'https://agent.msxmfed.click',
  ]);

  static String _normalize(String value) =>
      value.replaceAll(RegExp(r'/+$'), '');

  static Future<int> _defaultProbe(String baseUrl) => probeBaseUrl(baseUrl);

  /// 探测镜像延迟（毫秒）；5xx、超时和网络错误都会抛出，由调用方视为探测失败。
  /// [adapter] 仅用于测试注入，避免真实网络请求。
  @visibleForTesting
  static Future<int> probeBaseUrl(
    String baseUrl, {
    HttpClientAdapter? adapter,
  }) async {
    final startedAt = DateTime.now();
    final dio = Dio(BaseOptions(
      connectTimeout: probeTimeout,
      receiveTimeout: probeTimeout,
      sendTimeout: probeTimeout,
      // 4xx 说明服务可达（探测根路径可能无页面）；5xx 代表镜像故障，按失败处理，
      // 超时和网络错误同样算测速失败。
      validateStatus: (status) => status != null && status < 500,
    ));
    if (adapter != null) dio.httpClientAdapter = adapter;
    try {
      await dio.get<void>(
        _normalize(baseUrl),
        options: Options(headers: {'Cache-Control': 'no-cache'}),
      );
      return DateTime.now().difference(startedAt).inMilliseconds;
    } finally {
      dio.close(force: true);
    }
  }

  /// 并发探测镜像池，返回延迟最低者；已有结果直接复用，探测中的请求共享同一个 Future。
  Future<String> _selectFastest(_MirrorRule rule) {
    if (rule.selected.isNotEmpty) return Future.value(rule.selected);
    final inflight = rule.selecting;
    if (inflight != null) return inflight;

    final future = () async {
      final results = await Future.wait(rule.pool.map((domain) async {
        final normalized = _normalize(domain);
        try {
          return _MirrorProbeResult(normalized, await _probe(domain));
        } catch (error) {
          // 单个镜像探测失败不影响其他镜像；日志只记录域名与异常类型。
          debugPrint('[WebGame] 镜像探测失败 $normalized: ${error.runtimeType}');
          return null;
        }
      }));

      // 取延迟最低者，延迟相同时保持镜像池顺序。
      _MirrorProbeResult? fastest;
      for (final item in results) {
        if (item == null) continue;
        if (fastest == null || item.latency < fastest.latency) fastest = item;
      }
      if (fastest == null) return '';
      rule.selected = fastest.baseUrl;
      return rule.selected;
    }()
        .whenComplete(() => rule.selecting = null);

    rule.selecting = future;
    return future;
  }

  /// 清除已缓存的镜像选择，下次改写时重新测速；用于选中的镜像后来失效的场景。
  void resetSelection() {
    _agentRule.selected = '';
  }

  /// 开放平台 API base（含路径前缀）：按环境取固定地址或当前线路域名，不做镜像测速。
  Future<String> resolveOpenPlatformBaseUrl() async =>
      _normalize(_openPlatformBaseUrl());

  /// 正式免翻墙下把 `agent.quantpic.com` 换成更快的镜像。
  /// 非正式、非目标 host、探测全部失败或地址非法时，原样返回。
  Future<String> rewriteAccessibleH5Url(String url) async {
    if (url.isEmpty || !_isProduction()) return url;

    final parsed = Uri.tryParse(url);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) return url;
    if (parsed.host.toLowerCase() != quantpicHost) return url;

    final baseUrl = await _selectFastest(_agentRule);
    if (baseUrl.isEmpty) return url;

    final path = parsed.path.isEmpty ? '/' : parsed.path;
    final search =
        parsed.hasQuery && parsed.query.isNotEmpty ? '?${parsed.query}' : '';
    final hash = parsed.hasFragment && parsed.fragment.isNotEmpty
        ? '#${parsed.fragment}'
        : '';
    return '$baseUrl$path$search$hash';
  }
}

/// 单个镜像的探测结果：规范化后的 base 与延迟。
class _MirrorProbeResult {
  const _MirrorProbeResult(this.baseUrl, this.latency);

  final String baseUrl;
  final int latency;
}
