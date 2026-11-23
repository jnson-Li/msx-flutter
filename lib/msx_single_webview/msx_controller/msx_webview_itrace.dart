import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:uuid/uuid.dart';

// 复用 iOS 与 Android 已注册的文档起始注入通道。
Future<bool> installWebViewDocumentStartScript({
  required int webViewIdentifier,
  required List<String> origins,
  required String script,
}) async =>
    await const MethodChannel('msx/webview_itrace').invokeMethod<bool>('install', {
      'webViewIdentifier': webViewIdentifier,
      'origins': origins,
      'script': script,
    }) ??
    false;

class MSXITraceInstallationId {
  const MSXITraceInstallationId({
    required this.read,
    required this.write,
  });

  static const _storage = 'msx_itrace_installation';
  static const _key = 'uid_v1';
  static final _uuidV4 = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  static const persisted = MSXITraceInstallationId(
    read: _readPersisted,
    write: _writePersisted,
  );

  final String? Function() read;
  final bool Function(String) write;

  static String? _readPersisted() =>
      MSXMMKVUtil.getString(_key, instanceId: _storage);

  static bool _writePersisted(String value) =>
      MSXMMKVUtil.setString(_key, value, instanceId: _storage);

  String? getOrCreate() {
    final stored = read();
    if (stored != null && _uuidV4.hasMatch(stored)) return stored;
    final generated = const Uuid().v4();
    return write(generated) ? generated : null;
  }
}

class MSXWebViewITrace {
  /// 暂停所有打包用途的 H5 iTrace 统计。
  static const enabled = false;

  MSXWebViewITrace(
    Iterable<String> lineOrigins, {
    MSXITraceInstallationId installationId = MSXITraceInstallationId.persisted,
  })  : _installationId = installationId,
        _origins = lineOrigins.map(_httpsOrigin).whereType<String>().toSet();

  static const _asset = 'assets/webview/itrace_browser.js';
  final Set<String> _origins;
  final MSXITraceInstallationId _installationId;

  static String? _httpsOrigin(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    return uri.origin;
  }

  bool matches(Uri target) =>
      enabled &&
      target.scheme == 'https' &&
      target.host.isNotEmpty &&
      target.userInfo.isEmpty &&
      _origins.contains(target.origin);

  Future<bool> install(int webViewIdentifier, Uri target) async {
    if (!matches(target)) return false;
    final uid = _installationId.getOrCreate();
    if (uid == null) return false;
    final origins = _origins.toList();
    final agent = await rootBundle.loadString(_asset);
    final script = '''
(() => {
  if (window.top !== window ||
      !${jsonEncode(origins)}.includes(location.origin) ||
      window.__wpk) return;
  const __msxITraceInstallationUid = ${jsonEncode(uid)};
  $agent
})();
''';
    return installWebViewDocumentStartScript(
      webViewIdentifier: webViewIdentifier,
      origins: origins,
      script: script,
    );
  }
}
