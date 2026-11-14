import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// 网页授权域名校验与链接分流。
///
/// 对应 RN 项目的 `webAuthDomain.ts` 与 `linkNavigation.ts`，规则保持一致：
/// 开放平台 `extraInfo.webAuthDomain` 用英文逗号分隔多个域名，
/// 未配置时不做限制；域名命中规则为"完全相同"或"是其子域名"。

/// 域名校验失败原因。
enum MSXWebAuthDomainError { invalidUrl, domainUnauthorized }

/// 域名校验结果，[ok] 为 false 时 [error] 一定非空。
class MSXWebAuthDomainCheck {
  const MSXWebAuthDomainCheck.ok()
      : ok = true,
        error = null,
        hostname = null;

  const MSXWebAuthDomainCheck.fail(this.error, {this.hostname}) : ok = false;

  final bool ok;
  final MSXWebAuthDomainError? error;
  final String? hostname;
}

/// 解析逗号分隔的授权域名，统一小写并去掉空项。
List<String> parseWebAuthDomains(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  return raw
      .split(',')
      .map((d) => d.trim().toLowerCase())
      .where((d) => d.isNotEmpty)
      .toList();
}

/// 提取 URL 的 host（小写）。缺少协议、host 为空或无法解析时返回 null。
String? extractHostname(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
  return uri.host.toLowerCase();
}

/// host 是否在授权列表内；列表为空表示不限制。
bool isHostnameAllowed(String hostname, List<String> allowedDomains) {
  if (allowedDomains.isEmpty) return true;
  final host = hostname.toLowerCase();
  return allowedDomains
      .any((domain) => host == domain || host.endsWith('.$domain'));
}

/// 按 `webAuthDomain` 校验 [url]。
MSXWebAuthDomainCheck validateUrlAgainstWebAuthDomain(
  String url,
  String? webAuthDomain,
) {
  final allowed = parseWebAuthDomains(webAuthDomain);
  if (allowed.isEmpty) return const MSXWebAuthDomainCheck.ok();

  final hostname = extractHostname(url);
  if (hostname == null) {
    return const MSXWebAuthDomainCheck.fail(MSXWebAuthDomainError.invalidUrl);
  }
  if (!isHostnameAllowed(hostname, allowed)) {
    return MSXWebAuthDomainCheck.fail(
      MSXWebAuthDomainError.domainUnauthorized,
      hostname: hostname,
    );
  }
  return const MSXWebAuthDomainCheck.ok();
}

/// 从应用 `extraInfo` 读取 `webAuthDomain`，非字符串或空白时返回 null。
String? getWebAuthDomain(Map<String, dynamic>? extraInfo) {
  final value = extraInfo?['webAuthDomain'];
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return null;
}

/// 链接处理动作：allow 在 WebView 内跳转，external 交给系统，block 拦截。
enum MSXLinkNavigationAction { allow, external, block }

/// 链接分流结果。
class MSXLinkNavigationDecision {
  const MSXLinkNavigationDecision(this.action, {this.hostname});

  final MSXLinkNavigationAction action;
  final String? hostname;
}

/// window.open 中间态、blob 预览等内联导航，不做域名校验。
const _inlineNavigationPrefixes = ['about:', 'blob:', 'data:'];

bool isInlineNavigationUrl(String url) {
  final lower = url.trim().toLowerCase();
  return _inlineNavigationPrefixes.any(lower.startsWith);
}

/// 决定 H5 发起的链接如何处理：
/// 授权域名内留在 WebView，域名外和非 http(s) 协议交给系统，空或非法地址拦截。
MSXLinkNavigationDecision resolveLinkNavigationAction(
  String? url,
  String? webAuthDomain,
) {
  final trimmed = url?.trim() ?? '';
  if (trimmed.isEmpty) {
    return const MSXLinkNavigationDecision(MSXLinkNavigationAction.block);
  }
  if (isInlineNavigationUrl(trimmed)) {
    return const MSXLinkNavigationDecision(MSXLinkNavigationAction.allow);
  }

  final parsed = Uri.tryParse(trimmed);
  if (parsed == null || !parsed.hasScheme) {
    return const MSXLinkNavigationDecision(MSXLinkNavigationAction.block);
  }

  final scheme = parsed.scheme.toLowerCase();
  if (scheme == 'http' || scheme == 'https') {
    final check = validateUrlAgainstWebAuthDomain(trimmed, webAuthDomain);
    if (check.ok) {
      return const MSXLinkNavigationDecision(MSXLinkNavigationAction.allow);
    }
    // 不在白名单：不阻止访问，改由系统浏览器打开。
    return MSXLinkNavigationDecision(
      MSXLinkNavigationAction.external,
      hostname: check.hostname,
    );
  }

  // tel / mailto / sms 及其他协议统一交给系统处理。
  return const MSXLinkNavigationDecision(MSXLinkNavigationAction.external);
}

/// 用系统能力打开外部链接，无法打开或抛出异常时返回 false。
Future<bool> openExternalUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  try {
    if (!await canLaunchUrl(uri)) return false;
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (error) {
    // 与 RN 一致：任何系统调用异常都视为"无法打开"，由调用方给用户提示；
    // 日志只记录异常类型，避免带出链接中的参数。
    debugPrint('[WebGame] 外部链接打开失败: ${error.runtimeType}');
    return false;
  }
}
