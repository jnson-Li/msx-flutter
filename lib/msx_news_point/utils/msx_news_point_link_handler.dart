import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_url_interceptor.dart';
import 'package:msx/msx_routers_host.dart';

/// App 内链分发入口，默认交给全局 [pushTo]；测试中可替换以断言分发结果
@visibleForTesting
void Function(BuildContext context, String uri) msxNewsPointAppRouteDispatcher =
    (context, uri) => pushTo(context, uri: uri);

/// 处理麦点 Banner 点击
///
/// 网页文章详情写法（`/news-details/23` 等）先转换为文章详情 App 内链
/// `msxpro://app.com/news_point/detail?id=23`，经 App 统一路由打开；
/// 其余链接与富文本正文共用 [msxNewsPointHandleLinkTap] 的同一套规则，Banner 不再单独兜底。
Future<void> msxNewsPointHandleBannerTap(
  BuildContext context,
  String? link, {
  String? title,
}) async {
  final raw = link?.trim() ?? '';
  if (raw.isEmpty) return;
  final target = MSXNewsPointRouters.convertLegacyDetailLink(raw) ?? raw;
  await msxNewsPointHandleLinkTap(context, target, title ?? '');
}

/// 处理麦点链接点击（Banner 与文章富文本正文共用）
///
/// - 文章详情进入原生详情页，现货/合约进入对应 K 线页；
/// - App 内链（`msxpro://app.com`、旧版 `jcappinternal://jcapp.com`）交给 App 统一路由；
/// - 其他 http/https 链接打开应用内 WebView；
/// - 危险/未知协议、带敏感占位符的站外链接、未识别的相对路径不跳转。
///
/// 返回 true 表示已处理，富文本组件不再走默认打开（url_launcher）；
/// 仅页内锚点（`#section`）返回 false，交给富文本组件滚动定位。
Future<bool> msxNewsPointHandleLinkTap(
    BuildContext context, String url, String title) async {
  final lineSwitch = MSXLineSwitchManager();
  final linkResult = MSXNewsPointUrlInterceptor.resolve(
    url,
    extraInternalHosts: msxNewsPointLineHosts(
      lineSwitch.currentLine,
      lineSwitch.networkLineList,
    ),
  );

  switch (linkResult.type) {
    case MSXNewsPointLinkType.spot:
      // K 线 symbol 统一转为 `xxx_usdt`（小写、截掉符号后缀），规则见 MSXNewsPointHelper.klineSymbol
      final stockSymbol =
          MSXNewsPointHelper.klineSymbol(linkResult.symbol ?? '');
      if (stockSymbol.isNotEmpty) {
        context.push(
          MSXRouterManifest.kLineMainPageV2(
            type: MSXKlineMarketType.stock,
            symbol: stockSymbol,
          ),
        );
        return true;
      }
      break;

    case MSXNewsPointLinkType.contract:
      // K 线 symbol 统一转为 `xxx_usdt`（小写、截掉符号后缀），规则见 MSXNewsPointHelper.klineSymbol
      final rwaFuturesSymbol =
          MSXNewsPointHelper.klineSymbol(linkResult.symbol ?? '');
      if (rwaFuturesSymbol.isNotEmpty) {
        context.push(
          MSXRouterManifest.kLineMainPageV2(
            type: MSXKlineMarketType.rwaFutures,
            symbol: rwaFuturesSymbol,
          ),
        );
        return true;
      }
      break;

    case MSXNewsPointLinkType.web:
      if (linkResult.rawUrl != null && linkResult.rawUrl!.isNotEmpty) {
        pushToWebView(url: linkResult.rawUrl, title: title);
        return true;
      }
      break;

    case MSXNewsPointLinkType.article:
      // 站内文章详情（Banner 下发的 /news-details/{id} 或同域名绝对地址）进入原生详情页
      if (linkResult.articleId != null && linkResult.articleId! > 0) {
        MSXNewsPointRouters.openDetail(context, linkResult.articleId!);
        return true;
      }
      break;

    case MSXNewsPointLinkType.appRoute:
      if (linkResult.rawUrl != null && linkResult.rawUrl!.isNotEmpty) {
        msxNewsPointAppRouteDispatcher(context, linkResult.rawUrl!);
        return true;
      }
      break;

    case MSXNewsPointLinkType.blocked:
      // 危险/未知协议或带敏感占位符的站外链接：视为已处理且不跳转，
      // 避免富文本组件再交给系统 url_launcher 打开。只记录协议和域名，不输出完整链接
      final blockedUri = Uri.tryParse(url.trim());
      logger.w('[NewsPoint] 拦截不允许打开的链接, '
          'scheme=${blockedUri?.scheme ?? 'unknown'}, '
          'host=${blockedUri?.host ?? 'unknown'}');
      return true;

    case MSXNewsPointLinkType.invalid:
      break;
  }
  // 页内锚点交给富文本组件定位；其余未识别链接（空链接、/about-us 等相对路径）不做跳转
  return !url.trim().startsWith('#');
}

/// 收集当前线路与可切换线路的站内域名（API 域名与 H5 域名），供链接拦截器识别备用线路下的站内链接
List<String> msxNewsPointLineHosts(
  MSXNetworkLine? currentLine,
  Iterable<MSXNetworkLine> lines,
) {
  final hosts = <String>{};
  for (final line in [if (currentLine != null) currentLine, ...lines]) {
    for (final candidate in [line.mainHost, line.h5BaseUrl]) {
      final host = MSXNewsPointUrlInterceptor.normalizeHost(candidate);
      if (host != null) hosts.add(host);
    }
  }
  return hosts.toList();
}
