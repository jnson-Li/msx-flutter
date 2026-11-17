import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

/// 已知的 H5 语言路径段（小写）。链接路径第一段命中即视为已带语言，
/// 包含 [MSXAppInfoManager.getWebLang] 的全部输出以及 H5 历史使用过的写法。
const Set<String> _knownH5LangSegments = {
  'en',
  'zh-cn',
  'zh-hk',
  'zh-tw',
  'zh-hans',
  'zh-hant',
  'id',
  'ko',
  'ja',
  'es',
  'th',
  'vi',
  'tr',
  'hi',
  'ms',
};

/// 匹配 query 中的语言参数（lang / language），用于检测与替换其取值。
final RegExp _h5LangQueryPattern =
    RegExp(r'([?&])(lang|language)=[^&]*', caseSensitive: false);

/// 让本站 H5 链接的多语言与 App 当前语言保持一致，例如 App 为简体中文时
/// `https://h5.x.com/market/a` 变为 `https://h5.x.com/zh-CN/market/a`。
///
/// 规则：
/// - 仅处理 host 等于当前线路 `h5Host` 或 `appHost` 的 http(s) 链接；
///   第三方域名、`msxpro://` 原生路由、`vajra/more` 等伪链接和空值原样返回；
/// - 语言取 [MSXAppInfoManager.getWebLang]，与 `getBaseH5` 保持一致；
/// - 路径第一段已是语言：与 App 不一致（含大小写不同）时替换为 App 语言；
/// - query 已有 `lang`/`language`：取值同样替换为 App 语言，参数名保持不变；
/// - 路径和 query 都没有语言时，在域名后插入语言路径段；
/// - 保留原有其余 path、query 与 `#` 片段，不对原链接重新编码。
String? ensureH5Lang(String? link) {
  final raw = link?.trim();
  if (raw == null || raw.isEmpty) return link;

  final uri = Uri.tryParse(raw);
  if (uri == null || !uri.hasAuthority) return link;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return link;
  if (!_isSiteHost(uri)) return link;

  // 拆成 域名 / 路径 / query（含 ?）/ 片段（含 #）四段，便于分别处理。
  final match =
      RegExp(r'^(https?://[^/?#]+)([^?#]*)([^#]*)(.*)$', caseSensitive: false)
          .firstMatch(raw);
  if (match == null) return link;
  final origin = match.group(1)!;
  var path = match.group(2)!;
  var query = match.group(3)!;
  final fragment = match.group(4)!;
  final lang = MSXAppInfoManager().getWebLang();

  // 路径第一段已是语言：统一替换为 App 当前语言。
  final segmentMatch = RegExp(r'^/([^/]+)(.*)$').firstMatch(path);
  // 识别集合额外包含 App 当前语言，保证 getWebLang 返回集合外的新语言时
  // 也不会被重复插入（例如 /pt/pt/a）。
  final firstSegment = segmentMatch?.group(1)?.toLowerCase();
  final hasLangSegment = firstSegment != null &&
      (_knownH5LangSegments.contains(firstSegment) ||
          firstSegment == lang.toLowerCase());
  if (hasLangSegment) {
    path = '/$lang${segmentMatch!.group(2)}';
  }

  // query 已有语言参数：取值替换为 App 当前语言。
  final hasLangQuery = _h5LangQueryPattern.hasMatch(query);
  if (hasLangQuery) {
    query = query.replaceAllMapped(
      _h5LangQueryPattern,
      (m) => '${m.group(1)}${m.group(2)}=${Uri.encodeQueryComponent(lang)}',
    );
  }

  // 路径和 query 都没有语言时，在域名后补充语言路径段。
  if (!hasLangSegment && !hasLangQuery) {
    path = '/$lang$path';
  }
  return '$origin$path$query$fragment';
}

/// 判断链接 host 是否属于本站：当前线路的 H5 域名或接口域名。
bool _isSiteHost(Uri uri) {
  final host = uri.host.toLowerCase();
  final authority = uri.authority.toLowerCase();
  final lineManager = MSXLineSwitchManager();
  // 线路配置可能带尾部斜杠（如 h5.x.com/），比较前去掉，避免本站链接漏判。
  final siteHosts = <String>{
    _normalizeHost(MSXAppInfoManager().h5Host),
    _normalizeHost(lineManager.appHost),
  }..remove('');
  return siteHosts.contains(host) || siteHosts.contains(authority);
}

String _normalizeHost(String host) =>
    host.trim().toLowerCase().replaceAll(RegExp(r'/+$'), '');
