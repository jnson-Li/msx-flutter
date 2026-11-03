import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// K 线详情页休市提醒（Stock Notice）数据仓库。
/// 请求新平台公开接口 `/ex/app/public/resource-placement/stock-notice/list`
/// （网关内部路由 `/public/resource-placement/stock-notice/list`），
/// 筛选处于上架状态且在生效时间窗口内的休市提醒文案。
class MSXKlineStockNoticeRepository {
  MSXKlineStockNoticeRepository({
    MSXRequest? request,
    Future<dynamic> Function()? fetcher,
  })  : _request = request,
        _fetcher = fetcher;

  static final MSXKlineStockNoticeRepository instance =
      MSXKlineStockNoticeRepository();

  static const String listPath =
      '/ex/app/public/resource-placement/stock-notice/list';
  static const String internalListPath =
      '/public/resource-placement/stock-notice/list';

  static String detailPath(Object id) =>
      '/ex/app/public/resource-placement/stock-notice/$id';
  static String internalDetailPath(Object id) =>
      '/public/resource-placement/stock-notice/$id';

  final MSXRequest? _request;
  final Future<dynamic> Function()? _fetcher;

  /// 判断当前 K 线市场类型是否允许请求与展示休市提醒横幅：
  /// 仅在 RWA 现货（stock）与 RWA 合约（rwaFutures）的 K 线详情页请求和展示，加密货币现货与合约不请求不展示。
  static bool supportsMarketType(MSXKlineMarketType marketType) {
    return marketType == MSXKlineMarketType.stock ||
        marketType == MSXKlineMarketType.rwaFutures;
  }

  // 拉取并解析当前生效的休市提醒文案：
  // 1. 校验市场类型，非 RWA 现货（stock）/ RWA 合约（rwaFutures）直接返回空字符串不发起请求；
  // 2. 静默调用公开列表接口（MSXRequest.get 已由 MSXDioWrapper.responseWrapper 解包返回 data/result）；
  // 3. 过滤在线状态与时间窗口，按当前语言提取多语言通知正文；
  // 4. 当后台返回空列表或接口异常时，返回空字符串表示不展示横幅。
  Future<String> fetchActiveNoticeText({
    MSXKlineMarketType? marketType,
    String? languageCode,
    int? nowMs,
  }) async {
    if (marketType != null && !supportsMarketType(marketType)) {
      return '';
    }
    final langKey = _normalizeLangKey(
      languageCode ?? MSXAppInfoManager().appInfo?.lang,
    );
    try {
      final fetcher = _fetcher;
      final dynamic rawData = fetcher != null
          ? await fetcher()
          : await (_request ?? MSXRequest()).get(
              path: listPath,
              showNetError: false,
              apiErrorHandler: (_) => true,
            );
      final parsed = parseActiveNoticeText(
        rawData,
        langKey: langKey,
        nowMs: nowMs ?? DateTime.now().millisecondsSinceEpoch,
      );
      if (parsed != null && parsed.isNotEmpty) {
        return parsed;
      }
    } catch (error) {
      logger.w(
        '[MSXKlineStockNoticeRepository] fetch stock-notice failed '
        'path=$listPath, type=${error.runtimeType}',
      );
    }
    return '';
  }

  // 解析接口原始响应列表，筛选处于上架状态且在生效时间窗口内的首条休市提醒文案。
  static String? parseActiveNoticeText(
    dynamic rawData, {
    String langKey = 'cn',
    int? nowMs,
  }) {
    final List<dynamic>? list = _extractList(rawData);
    if (list == null || list.isEmpty) {
      return null;
    }
    final int currentMs = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    for (final item in list) {
      if (item is! Map) {
        continue;
      }
      final map = Map<String, dynamic>.from(item);
      // 若包含 status 字段，仅保留 status == 1（上架）的记录
      final status = _parseInt(map['status']);
      if (status != null && status != 1) {
        continue;
      }
      final startTime = _parseEpochMs(map['startTime'] ?? map['start_time']);
      if (startTime != null && startTime > 0 && currentMs < startTime) {
        continue;
      }
      final endTime = _parseEpochMs(map['endTime'] ?? map['end_time']);
      if (endTime != null && endTime > 0 && currentMs > endTime) {
        continue;
      }
      final i18nRaw = map['i18nContent'] ?? map['i18n_content'];
      final text = _resolveLocalizedNoticeContent(
        i18nRaw,
        langKey: langKey,
        fallback: (map['content'] ?? map['noticeContent'] ?? map['title'])
            ?.toString(),
      ).trim();
      if (text.isNotEmpty) {
        return text;
      }
    }
    return null;
  }

  static String _normalizeLangKey(String? rawLang) {
    final lower = (rawLang ?? '').trim().toLowerCase().replaceAll('-', '_');
    if (lower.contains('tw') ||
        lower.contains('hk') ||
        lower.contains('hant')) {
      return 'tc';
    }
    if (lower.startsWith('en')) {
      return 'en';
    }
    return 'cn';
  }

  // 从 i18nContent JSON（支持对象字典或数组结构）中按语言优先级提取休市提醒正文。
  static String _resolveLocalizedNoticeContent(
    dynamic rawI18n, {
    required String langKey,
    String? fallback,
  }) {
    dynamic decoded = rawI18n;
    if (decoded is String && decoded.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(decoded.trim());
      } catch (_) {
        decoded = null;
      }
    }
    if (decoded is Map) {
      final candidates = <String>[
        langKey,
        if (langKey == 'tc') ...['zh_tw', 'zh_hk', 'zh_hant', 'cn', 'zh_cn'],
        if (langKey == 'cn') ...['zh_cn', 'zh', 'tc', 'zh_tw'],
        'en',
        'en_us',
        'cn',
      ];
      for (final key in candidates) {
        final node = decoded[key];
        if (node is Map) {
          final content = (node['content'] ?? node['desc'] ?? node['title'])
                  ?.toString()
                  .trim() ??
              '';
          if (content.isNotEmpty) {
            return content;
          }
        } else if (node is String && node.trim().isNotEmpty) {
          return node.trim();
        }
      }
    }
    return (fallback ?? '').trim();
  }

  static List<dynamic>? _extractList(dynamic rawData) {
    if (rawData is List) {
      return rawData;
    }
    if (rawData is Map) {
      final inner = rawData['list'] ?? rawData['records'] ?? rawData['data'];
      if (inner is List) {
        return inner;
      }
    }
    return null;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  static int? _parseEpochMs(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    final raw = value.toString().trim();
    if (raw.isEmpty) return null;
    final asInt = int.tryParse(raw);
    if (asInt != null) return asInt;
    final parsedDate = DateTime.tryParse(raw);
    return parsedDate?.millisecondsSinceEpoch;
  }
}

/// K 线详情页顶部休市提醒横幅组件。
/// 样式规范：
/// - 背景色：Light 模式 `#FFFAEB`，Dark 模式 `#361B06`
/// - 文字：12px、常规字重（不加粗 `FontWeight.w400`），Light 模式纯黑 `#000000`，Dark 模式纯白 `#FFFFFF`
/// - 左侧图标：16x16 橙黄实心感叹号 `#FDB022`
/// - 右侧关闭按钮：16x16 关闭叉号，颜色与文字一致，点击后触发 [onClose] 隐藏横幅
class MSXKlineStockNoticeBanner extends StatelessWidget {
  const MSXKlineStockNoticeBanner({
    super.key,
    required this.message,
    this.onClose,
    this.isDarkOverride,
  });

  /// 休市提醒展示文案
  final String message;

  /// 点击右侧关闭按钮回调
  final VoidCallback? onClose;

  /// 测试或外部显式指定亮/暗色模式的覆盖参数
  final bool? isDarkOverride;

  static const Color lightBackgroundColor = Color(0xFFFFFAEB);
  static const Color darkBackgroundColor = Color(0xFF361B06);
  static const Color lightTextColor = Color(0xFF000000);
  static const Color darkTextColor = Color(0xFFFFFFFF);
  static const Color warningIconColor = Color(0xFFFDB022);

  bool _resolveIsDark(BuildContext context) {
    if (isDarkOverride != null) {
      return isDarkOverride!;
    }
    final appThemeMode = MSXAppInfoManager().appInfo?.themeMode;
    if (appThemeMode == 'dark') {
      return true;
    }
    if (appThemeMode == 'light') {
      return false;
    }
    return Theme.of(context).brightness == Brightness.dark;
  }

  @override
  Widget build(BuildContext context) {
    if (message.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    final bool isDark = _resolveIsDark(context);
    final Color backgroundColor =
        isDark ? darkBackgroundColor : lightBackgroundColor;
    final Color foregroundColor = isDark ? darkTextColor : lightTextColor;

    // 休市提醒横幅容器：全宽圆角背景条，内部按左警告图标、中多行文案、右关闭按钮三列排布
    return Container(
      key: const ValueKey('msx_kline_stock_notice_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: SvgPicture.asset(
              ImagesIconAsset.assetSvgCircleFilledWarning,
              width: 16,
              height: 16,
              colorFilter: const ColorFilter.mode(
                warningIconColor,
                BlendMode.srcIn,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              key: const ValueKey('msx_kline_stock_notice_text'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                height: 18 / 12,
                color: foregroundColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            key: const ValueKey('msx_kline_stock_notice_close_button'),
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: SvgPicture.asset(
                ImagesIconAsset.assetSvgClose,
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                  foregroundColor,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
