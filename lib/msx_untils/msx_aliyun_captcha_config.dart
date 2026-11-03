import 'dart:convert';

import 'package:msx/main.dart' show kIsStorePackage;
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_env_config.dart';

/// 阿里云人机验证 2.0 客户端配置模型。
/// 沿用 RN 端身份标（1rc5jje）、新加坡接入点（sgp）及测试/生产场景 ID（aorlbwu10 / jx6dj16ih）。
class MSXAliyunCaptchaConfig {
  const MSXAliyunCaptchaConfig({
    required this.prefix,
    required this.region,
    required this.sceneId,
  });

  static const String defaultPrefix = '1rc5jje';
  static const String defaultRegion = 'sgp';
  static const String testSceneId = 'aorlbwu10';
  static const String prodSceneId = 'jx6dj16ih';
  static const String baseUrl = 'https://o.alicdn.com';
  static const String scriptUrl =
      'https://o.alicdn.com/captcha-frontend/aliyunCaptcha/AliyunCaptcha.js';

  final String prefix;
  final String region;
  final String sceneId;

  bool get isValid =>
      prefix.trim().isNotEmpty &&
      region.trim().isNotEmpty &&
      sceneId.trim().isNotEmpty;

  // 判断当前运行环境是否为生产环境：商店包固定按生产处理，DevTool/原生宿主标记为 dev/test/pre 时归为测试场景。
  static bool isCurrentEnvironmentProduction({
    MSXEnv? env,
    String? appEnvMode,
    bool? isStorePackage,
  }) {
    if (isStorePackage ?? kIsStorePackage) {
      return true;
    }
    final resolvedEnv = env ?? jcEnv;
    if (resolvedEnv != MSXEnv.prd) {
      return false;
    }
    final mode = (appEnvMode ?? MSXAppInfoManager().appInfo?.envMode ?? '')
        .trim()
        .toLowerCase();
    if (mode == 'dev' || mode == 'develop' || mode == 'test' || mode == 'pre') {
      return false;
    }
    return true;
  }

  // 解析最终生效的阿里云验证码配置：优先使用服务端 /apply?type=3 下发的非空 sceneId，
  // 缺失时回退至编译期覆盖参数或按环境匹配的 RN 生产/测试默认 sceneId。
  factory MSXAliyunCaptchaConfig.resolve({
    String? serverSceneId,
    bool? isProduction,
    String? prefixOverride,
    String? regionOverride,
    String? sceneIdOverride,
  }) {
    const definePrefix =
        String.fromEnvironment('ALIYUN_CAPTCHA_PREFIX', defaultValue: '');
    const defineRegion =
        String.fromEnvironment('ALIYUN_CAPTCHA_REGION', defaultValue: '');
    const defineSceneId =
        String.fromEnvironment('ALIYUN_CAPTCHA_SCENE_ID', defaultValue: '');

    final resolvedPrefix = prefixOverride != null
        ? prefixOverride.trim()
        : (definePrefix.trim().isNotEmpty
            ? definePrefix.trim()
            : defaultPrefix);
    final resolvedRegion = regionOverride != null
        ? regionOverride.trim()
        : (defineRegion.trim().isNotEmpty
            ? defineRegion.trim()
            : defaultRegion);

    final trimmedServerScene = serverSceneId?.trim() ?? '';
    final prod = isProduction ?? isCurrentEnvironmentProduction();
    final fallbackSceneId = sceneIdOverride != null
        ? sceneIdOverride.trim()
        : (defineSceneId.trim().isNotEmpty
            ? defineSceneId.trim()
            : (prod ? prodSceneId : testSceneId));
    final resolvedSceneId =
        trimmedServerScene.isNotEmpty ? trimmedServerScene : fallbackSceneId;

    return MSXAliyunCaptchaConfig(
      prefix: resolvedPrefix,
      region: resolvedRegion,
      sceneId: resolvedSceneId,
    );
  }
}

/// 将客户端语言代码归一化为阿里云验证码 2.0 Web SDK 支持的语种标识，保持与 RN 端一致。
/// 同时兼容 App 内 `zh_CN` / `zh_TW` 与接口侧/已归一化值 `cn` / `tw` / `hk`，确保重复调用幂等。
String normalizeAliyunCaptchaLang(String? lang) {
  final lowerLang = (lang ?? '').trim().toLowerCase();
  if (lowerLang == 'cn' || lowerLang == 'hans') {
    return 'cn';
  }
  if (lowerLang == 'tw' || lowerLang == 'hk' || lowerLang == 'hant') {
    return 'tw';
  }
  if (lowerLang.startsWith('zh')) {
    return (lowerLang.contains('tw') ||
            lowerLang.contains('hk') ||
            lowerLang.contains('hant'))
        ? 'tw'
        : 'cn';
  }
  if (lowerLang.startsWith('ja')) return 'ja';
  if (lowerLang.startsWith('ko')) return 'ko';
  if (lowerLang.startsWith('ru')) return 'ru';
  if (lowerLang.startsWith('pt')) return 'pt';
  if (lowerLang.startsWith('es')) return 'es';
  if (lowerLang.startsWith('fr')) return 'fr';
  if (lowerLang.startsWith('de')) return 'de';
  return 'en';
}

/// 生成承载阿里云弹出式（popup）人机验证的 WebView HTML。
/// 提前注入 AliyunCaptchaConfig，并缓存桥接消息直至 flutterInAppWebViewPlatformReady 就绪，防止首帧丢消息。
String buildAliyunCaptchaHtml({
  required MSXAliyunCaptchaConfig config,
  required String language,
}) {
  final regionJson = jsonEncode(config.region);
  final prefixJson = jsonEncode(config.prefix);
  final sceneIdJson = jsonEncode(config.sceneId);
  final langJson = jsonEncode(normalizeAliyunCaptchaLang(language));

  return '''
<!doctype html>
<html>
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no" />
<style>
  html, body, #captcha-element {
    width: 100%;
    height: 100%;
    margin: 0;
    background: transparent;
    font-size: 14px;
  }
  #captcha-button {
    position: fixed;
    left: -9999px;
    top: -9999px;
    width: 1px;
    height: 1px;
    opacity: 0;
    font-size: 14px;
  }
  #aliyunCaptcha-sliding-body #aliyunCaptcha-sliding-text-box .aliyunCaptcha-sliding-text {
    font-size: 14px;
  }
</style>
<script>
  window.AliyunCaptchaConfig = {
    region: $regionJson,
    prefix: $prefixJson
  };
</script>
<script src="${MSXAliyunCaptchaConfig.scriptUrl}" onerror="window.__msxCaptchaScriptError = true;"></script>
</head>
<body>
<div id="captcha-element"></div>
<button id="captcha-button" type="button">verify</button>
<script>
  (function () {
    var clicked = false;
    var pendingMessages = [];
    var bridgeReady = false;

    function flushPending() {
      if (!window.flutter_inappwebview || typeof window.flutter_inappwebview.callHandler !== 'function') {
        return false;
      }
      bridgeReady = true;
      while (pendingMessages.length > 0) {
        var msg = pendingMessages.shift();
        window.flutter_inappwebview.callHandler('msxAliyunCaptcha', msg);
      }
      return true;
    }

    window.addEventListener('flutterInAppWebViewPlatformReady', function () {
      flushPending();
    });

    function post(type, payload) {
      var message = JSON.stringify({ type: type, payload: payload || {} });
      if (bridgeReady || flushPending()) {
        window.flutter_inappwebview.callHandler('msxAliyunCaptcha', message);
      } else {
        pendingMessages.push(message);
      }
    }

    function openCaptcha(instance) {
      if (clicked) return;
      clicked = true;
      if (instance && typeof instance.show === 'function') {
        instance.show();
        return;
      }
      var button = document.getElementById('captcha-button');
      if (button) button.click();
    }

    function boot() {
      if (window.__msxCaptchaScriptError || !window.initAliyunCaptcha) {
        post('error', { message: 'Aliyun CAPTCHA script failed to load' });
        return;
      }

      try {
        window.initAliyunCaptcha({
          SceneId: $sceneIdJson,
          prefix: $prefixJson,
          mode: 'popup',
          element: '#captcha-element',
          button: '#captcha-button',
          language: $langJson,
          slideStyle: {
            width: 320,
            height: 40
          },
          success: function (captchaVerifyParam) {
            if (!captchaVerifyParam) {
              post('fail', { message: 'Aliyun CAPTCHA success callback missing captchaVerifyParam' });
              return;
            }
            post('success', {
              captchaVerifyParam: captchaVerifyParam,
              sceneId: $sceneIdJson
            });
          },
          fail: function (error) {
            post('fail', error || {});
          },
          onError: function (error) {
            post('error', error || {});
          },
          onClose: function () {
            post('close');
          },
          getInstance: function (instance) {
            post('ready');
            setTimeout(function () {
              openCaptcha(instance);
            }, 0);
          }
        });
      } catch (e) {
        post('error', { message: String(e) });
      }
    }

    if (document.readyState === 'loading') {
      document.addEventListener('DOMContentLoaded', boot);
    } else {
      boot();
    }
  })();
</script>
</body>
</html>
''';
}

class _TrackedCertificate {
  _TrackedCertificate({
    required this.issuedAt,
    required this.remainingUses,
  });

  final DateTime issuedAt;
  int remainingUses;
}

/// 服务端人机验证凭证（certificate）生命周期追踪器。
/// 依据后端契约：单个 certificate 有效期为 300 秒，且最多可被业务接口核实 2 次，用满或超时即作废。
class MSXCaptchaCertificateTracker {
  MSXCaptchaCertificateTracker({
    DateTime Function()? now,
    this.maxAge = defaultMaxAge,
  }) : _now = now ?? DateTime.now;

  static const Duration defaultMaxAge = Duration(seconds: 300);
  static const int defaultMaxUses = 2;

  static final MSXCaptchaCertificateTracker instance =
      MSXCaptchaCertificateTracker();

  final DateTime Function() _now;
  final Duration maxAge;
  final Map<String, _TrackedCertificate> _entries =
      <String, _TrackedCertificate>{};

  static String? _normalize(String? certificate) {
    final trimmed = certificate?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
      return null;
    }
    return trimmed;
  }

  /// 判断业务异常是否为服务端人机验证凭证失效/不通过（错误码 104）。
  static bool isCaptchaInvalidError(Object? error) {
    if (error is! MSXJCBizError) return false;
    return error.code.trim() == '104' ||
        error.mc.trim() == '104' ||
        error.message.trim() == '104';
  }

  /// 判断业务异常是否为服务端人机验证服务内部异常（错误码 901）。
  static bool isCaptchaServiceError(Object? error) {
    if (error is! MSXJCBizError) return false;
    return error.code.trim() == '901' ||
        error.mc.trim() == '901' ||
        error.message.trim() == '901';
  }

  // 记录新签发的凭证（初始剩余可用次数为 2），同时清理已过期的历史记录防止内存堆积。
  void recordIssued(String? certificate, {int maxUses = defaultMaxUses}) {
    _pruneExpired();
    final key = _normalize(certificate);
    if (key == null) return;
    _entries[key] = _TrackedCertificate(
      issuedAt: _now(),
      remainingUses: maxUses,
    );
  }

  /// 若凭证尚未纳入追踪（如跨路由直接恢复或独立页面测试），按指定剩余次数登记，不覆盖已有追踪记录。
  void ensureTracked(
    String? certificate, {
    int remainingUses = 1,
  }) {
    _pruneExpired();
    final key = _normalize(certificate);
    if (key == null || _entries.containsKey(key)) return;
    _entries[key] = _TrackedCertificate(
      issuedAt: _now(),
      remainingUses: remainingUses,
    );
  }

  /// 判断给定凭证当前是否仍可免滑复用（未满 300 秒且剩余核实次数大于 0）。
  bool canReuse(String? certificate) {
    final key = _normalize(certificate);
    if (key == null) return false;
    final entry = _entries[key];
    if (entry == null) return false;
    if (_isExpired(entry)) return false;
    return entry.remainingUses > 0;
  }

  /// 判断非空且已追踪的凭证是否已过期或次数耗尽，提交业务请求前需重新触发滑块换取新凭证。
  bool needsRefresh(String? certificate) {
    final key = _normalize(certificate);
    if (key == null) return false;
    final entry = _entries[key];
    if (entry == null) return false;
    return _isExpired(entry) || entry.remainingUses <= 0;
  }

  /// 若凭证仍可复用则扣减 1 次可用额度并返回 true；不可复用时返回 false。
  bool consumeIfReusable(String? certificate) {
    if (!canReuse(certificate)) return false;
    final key = _normalize(certificate)!;
    _entries[key]!.remainingUses -= 1;
    return true;
  }

  /// 业务接口提交时扣减 1 次额度；若凭证来自测试替身尚未登记，则按默认 2 次初始化并扣减 1 次。
  void consumeOnSubmit(String? certificate) {
    final key = _normalize(certificate);
    if (key == null) return;
    final entry = _entries[key];
    if (entry == null) {
      _entries[key] = _TrackedCertificate(
        issuedAt: _now(),
        remainingUses: defaultMaxUses - 1,
      );
      return;
    }
    if (entry.remainingUses > 0) {
      entry.remainingUses -= 1;
    }
  }

  /// 服务端返回 104 或明确作废时立即将剩余次数清零，防止后续请求继续复用失效凭证。
  void invalidate(String? certificate) {
    final key = _normalize(certificate);
    if (key == null) return;
    final entry = _entries[key];
    if (entry != null) {
      entry.remainingUses = 0;
    } else {
      _entries[key] = _TrackedCertificate(
        issuedAt: _now(),
        remainingUses: 0,
      );
    }
  }

  void clear() => _entries.clear();

  bool _isExpired(_TrackedCertificate entry) {
    final elapsed = _now().difference(entry.issuedAt);
    return elapsed >= maxAge;
  }

  void _pruneExpired() {
    if (_entries.length <= 32) return;
    _entries.removeWhere((_, entry) => _isExpired(entry));
  }
}
