import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

/// 休市提醒结构化数据模型：
/// - [title] 用于顶部横幅完整展示标题；
/// - [content] 用于点击横幅后底部弹出层（Modal）完整展示。
class MSXKlineStockNoticeItem {
  const MSXKlineStockNoticeItem({
    this.id,
    required this.title,
    required this.content,
    this.startTimeMs,
    this.endTimeMs,
  });

  final int? id;
  final String title;
  final String content;
  final int? startTimeMs;
  final int? endTimeMs;

  /// 横幅展示文案：优先展示标题，标题缺失时回退为清洗后的正文首段。
  String get displayTitle {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isNotEmpty) {
      return trimmedTitle;
    }
    return normalizeStockNoticeContent(content);
  }

  /// 底部弹出层展示正文：优先展示清洗后的正文，正文缺失时回退为标题。
  String get displayContent {
    final normalizedContent = normalizeStockNoticeContent(content);
    if (normalizedContent.isNotEmpty) {
      return normalizedContent;
    }
    return title.trim();
  }

  bool get isEmpty => displayTitle.isEmpty && displayContent.isEmpty;
  bool get isNotEmpty => !isEmpty;

  /// 用于持久化记录用户已手动关闭的休市提醒唯一标识：
  /// 优先使用后台公告 [id]（跨语言一致），缺失 [id] 时回退使用 [displayTitle]。
  String get dismissKey {
    if (id != null) {
      return 'id:$id';
    }
    final text = displayTitle;
    return text.isNotEmpty ? 'title:$text' : '';
  }

  /// 将后台富文本 HTML 或多行纯文本统一转换为适合弹窗阅读的纯文本段落。
  static String normalizeStockNoticeContent(String? raw) {
    final input = (raw ?? '').trim();
    if (input.isEmpty) {
      return '';
    }
    var text = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    if (text.contains('<') && text.contains('>')) {
      text = text
          .replaceAll(
            RegExp(r'<!DOCTYPE[^>]*>', caseSensitive: false),
            '',
          )
          .replaceAll(
            RegExp(
              r'<(head|style|script)[^>]*>[\s\S]*?</\1>',
              caseSensitive: false,
            ),
            '',
          )
          .replaceAll(
            RegExp(r'<br\s*/?>', caseSensitive: false),
            '\n',
          )
          .replaceAll(
            RegExp(
              r'</(p|div|li|h[1-6]|tr|blockquote)>',
              caseSensitive: false,
            ),
            '\n',
          )
          .replaceAll(
            RegExp(r'<li[^>]*>', caseSensitive: false),
            '• ',
          )
          .replaceAll(RegExp(r'<[^>]+>'), '');
    }
    text = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&');
    final lines = text.split('\n').map((line) => line.trim()).toList();
    final buffer = StringBuffer();
    int consecutiveEmpty = 0;
    for (final line in lines) {
      if (line.isEmpty) {
        consecutiveEmpty++;
        if (buffer.isNotEmpty && consecutiveEmpty <= 1) {
          buffer.write('\n');
        }
        continue;
      }
      if (buffer.isNotEmpty && !buffer.toString().endsWith('\n')) {
        buffer.write('\n');
      }
      consecutiveEmpty = 0;
      buffer.write(line);
    }
    return buffer.toString().trim();
  }
}

/// 交易页与 K 线详情页休市提醒（Stock Notice）数据仓库。
/// 请求新平台公开接口 `/ex/app/public/resource-placement/stock-notice/list`
/// （网关内部路由 `/public/resource-placement/stock-notice/list`），
/// 筛选处于上架状态且在生效时间窗口内的休市提醒配置。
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
  static const String dismissedNoticeStorageKey =
      'msx_kline_dismissed_stock_notice_keys';
  static const int _maxStoredDismissedKeys = 50;

  static final Set<String> _memoryDismissedKeys = <String>{};
  static bool _mmkvLoaded = false;
  static List<String>? Function(String key)? _customStorageReader;
  static void Function(String key, List<String> value)? _customStorageWriter;

  /// 已关闭休市提醒集合变更通知器，供 K 线页与交易页横幅跨页面实时同步关闭状态。
  static final ValueNotifier<int> dismissedNoticesVersion =
      ValueNotifier<int>(0);

  static String detailPath(Object id) =>
      '/ex/app/public/resource-placement/stock-notice/$id';
  static String internalDetailPath(Object id) =>
      '/public/resource-placement/stock-notice/$id';

  static void _ensureDismissedKeysLoaded() {
    if (_mmkvLoaded) return;
    _mmkvLoaded = true;
    try {
      final List<String>? persisted = _customStorageReader != null
          ? _customStorageReader!(dismissedNoticeStorageKey)
          : (MSXMMKVUtil.isInitialized
              ? MSXMMKVUtil.getStringList(dismissedNoticeStorageKey)
              : null);
      if (persisted != null) {
        for (final item in persisted) {
          final trimmed = item.trim();
          if (trimmed.isNotEmpty) {
            _memoryDismissedKeys.add(trimmed);
          }
        }
      }
    } catch (error) {
      logger.w(
        '[MSXKlineStockNoticeRepository] read dismissed keys failed: '
        'type=${error.runtimeType}',
      );
    }
  }

  /// 判断指定休市提醒是否已被用户手动关闭（K 线页与交易页共用状态）。
  static bool isNoticeDismissed(MSXKlineStockNoticeItem? notice) {
    if (notice == null) return false;
    final key = notice.dismissKey;
    if (key.isEmpty) return false;
    _ensureDismissedKeysLoaded();
    return _memoryDismissedKeys.contains(key);
  }

  /// 记录用户已手动关闭指定休市提醒，并同步持久化至本地存储。
  static void markNoticeDismissed(MSXKlineStockNoticeItem? notice) {
    if (notice == null) return;
    final key = notice.dismissKey;
    if (key.isEmpty) return;
    _ensureDismissedKeysLoaded();
    if (!_memoryDismissedKeys.add(key)) {
      return;
    }
    while (_memoryDismissedKeys.length > _maxStoredDismissedKeys) {
      _memoryDismissedKeys.remove(_memoryDismissedKeys.first);
    }
    try {
      final listToSave = _memoryDismissedKeys.toList(growable: false);
      if (_customStorageWriter != null) {
        _customStorageWriter!(dismissedNoticeStorageKey, listToSave);
      } else if (MSXMMKVUtil.isInitialized) {
        MSXMMKVUtil.setStringList(dismissedNoticeStorageKey, listToSave);
      }
    } catch (error) {
      logger.w(
        '[MSXKlineStockNoticeRepository] write dismissed keys failed: '
        'type=${error.runtimeType}',
      );
    }
    dismissedNoticesVersion.value++;
  }

  /// 仅供测试注入持久化读写回调或模拟 App 重启（清空内存缓存后重新从持久化层加载）。
  @visibleForTesting
  static void configureDismissStorageForTest({
    List<String>? Function(String key)? reader,
    void Function(String key, List<String> value)? writer,
    bool clearMemory = true,
  }) {
    _customStorageReader = reader;
    _customStorageWriter = writer;
    if (clearMemory) {
      _memoryDismissedKeys.clear();
      _mmkvLoaded = false;
    }
    dismissedNoticesVersion.value++;
  }

  final MSXRequest? _request;
  final Future<dynamic> Function()? _fetcher;

  /// 判断当前市场类型是否允许请求与展示休市提醒横幅：
  /// 休市提醒不再区分 RWA 与加密货币，全市场类型统一支持请求与展示。
  static bool supportsMarketType(MSXKlineMarketType marketType) {
    return true;
  }

  // 拉取并解析当前生效的休市提醒对象（含标题与完整正文）：
  // 1. 休市提醒不再区分 RWA 与加密货币，交易 Tab 与各 K 线详情页统一拉取；
  // 2. 静默调用公开列表接口（MSXRequest.get 已由 MSXDioWrapper.responseWrapper 解包返回 data/result）；
  // 3. 过滤在线状态与时间窗口，按当前语言提取标题与通知正文；
  // 4. 当后台返回空列表或接口异常时，返回 null 表示不展示横幅。
  Future<MSXKlineStockNoticeItem?> fetchActiveNotice({
    MSXKlineMarketType? marketType,
    String? languageCode,
    int? nowMs,
  }) async {
    if (marketType != null && !supportsMarketType(marketType)) {
      return null;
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
      final notice = parseActiveNotice(
        rawData,
        langKey: langKey,
        nowMs: nowMs ?? DateTime.now().millisecondsSinceEpoch,
      );
      if (notice != null && isNoticeDismissed(notice)) {
        return null;
      }
      return notice;
    } catch (error) {
      logger.w(
        '[MSXKlineStockNoticeRepository] fetch stock-notice failed '
        'path=$listPath, type=${error.runtimeType}',
      );
    }
    return null;
  }

  /// 拉取并解析当前生效的休市提醒横幅展示文案（优先返回单行展示所需的标题）。
  Future<String> fetchActiveNoticeText({
    MSXKlineMarketType? marketType,
    String? languageCode,
    int? nowMs,
  }) async {
    final notice = await fetchActiveNotice(
      marketType: marketType,
      languageCode: languageCode,
      nowMs: nowMs,
    );
    return notice?.displayTitle ?? '';
  }

  // 解析接口原始响应列表，筛选处于上架状态且在生效时间窗口内的首条休市提醒对象。
  static MSXKlineStockNoticeItem? parseActiveNotice(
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
      final resolved = _resolveLocalizedNoticeFields(
        i18nRaw,
        langKey: langKey,
        fallbackTitle: (map['title'] ?? map['noticeTitle'])?.toString(),
        fallbackContent:
            (map['content'] ?? map['noticeContent'] ?? map['desc'])?.toString(),
      );
      final notice = MSXKlineStockNoticeItem(
        id: _parseInt(map['id']),
        title: resolved.title,
        content: resolved.content,
        startTimeMs: startTime,
        endTimeMs: endTime,
      );
      if (notice.isNotEmpty) {
        return notice;
      }
    }
    return null;
  }

  // 解析接口原始响应列表，返回首条有效休市提醒的横幅标题文案。
  static String? parseActiveNoticeText(
    dynamic rawData, {
    String langKey = 'cn',
    int? nowMs,
  }) {
    final notice = parseActiveNotice(
      rawData,
      langKey: langKey,
      nowMs: nowMs,
    );
    final title = notice?.displayTitle ?? '';
    return title.isNotEmpty ? title : null;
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

  // 从 i18nContent JSON（或顶层回退字段）中按语言优先级同时提取休市提醒标题与正文。
  static _ResolvedNoticeFields _resolveLocalizedNoticeFields(
    dynamic rawI18n, {
    required String langKey,
    String? fallbackTitle,
    String? fallbackContent,
  }) {
    dynamic decoded = rawI18n;
    if (decoded is String && decoded.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(decoded.trim());
      } catch (_) {
        decoded = null;
      }
    }
    final defaultTitle = (fallbackTitle ?? '').trim();
    final defaultContent = (fallbackContent ?? '').trim();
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
          final nodeTitle =
              (node['title'] ?? node['noticeTitle'])?.toString().trim() ?? '';
          final nodeContent =
              (node['content'] ?? node['desc'] ?? node['noticeContent'])
                      ?.toString()
                      .trim() ??
                  '';
          if (nodeTitle.isNotEmpty || nodeContent.isNotEmpty) {
            return _ResolvedNoticeFields(
              title: nodeTitle.isNotEmpty ? nodeTitle : defaultTitle,
              content: nodeContent.isNotEmpty ? nodeContent : defaultContent,
            );
          }
        } else if (node is String && node.trim().isNotEmpty) {
          return _ResolvedNoticeFields(
            title: defaultTitle,
            content: node.trim(),
          );
        }
      }
    }
    return _ResolvedNoticeFields(
      title: defaultTitle,
      content: defaultContent,
    );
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

class _ResolvedNoticeFields {
  const _ResolvedNoticeFields({
    required this.title,
    required this.content,
  });

  final String title;
  final String content;
}

/// 交易 Tab 与 K 线详情页顶部休市提醒横幅组件。
/// 样式与交互规范：
/// - 背景色：Light 模式 `#FFFAEB`，Dark 模式 `#361B06`
/// - 文字：完整展示标题，自动换行不使用 `...` 省略（`softWrap: true`），
///   12px、常规字重（`FontWeight.w400`），Light 模式 `#000000`，Dark 模式 `#FFFFFF`
/// - 左侧图标：16x16 橙黄实心感叹号 `#FDB022`
/// - 点击横幅主体：触发 [onTap] 或默认弹出底部 [MSXKlineStockNoticeModal] 展示完整通知内容
/// - 右侧关闭区：覆盖横幅整行高度，点击后触发 [onClose] 隐藏横幅
class MSXKlineStockNoticeBanner extends StatelessWidget {
  const MSXKlineStockNoticeBanner({
    super.key,
    required this.message,
    this.content,
    this.modalTitle,
    this.notice,
    this.onTap,
    this.onClose,
    this.isDarkOverride,
  });

  /// 休市提醒横幅展示标题（为空时回退读取 [notice.displayTitle]）
  final String message;

  /// 点击横幅后底部弹窗展示的正文内容（为空时回退读取 [notice.displayContent] 或 [message]）
  final String? content;

  /// 底部弹窗顶部标题覆盖值（为空时默认展示本地化「休市提醒」）
  final String? modalTitle;

  /// 结构化休市提醒对象
  final MSXKlineStockNoticeItem? notice;

  /// 点击横幅主体回调；未传时默认弹出底部详情弹框
  final VoidCallback? onTap;

  /// 点击右侧关闭按钮回调
  final VoidCallback? onClose;

  /// 测试或外部显式指定亮/暗色模式的覆盖参数
  final bool? isDarkOverride;

  static const Color lightBackgroundColor = Color(0xFFFFFAEB);
  static const Color darkBackgroundColor = Color(0xFF361B06);
  static const Color lightTextColor = Color(0xFF000000);
  static const Color darkTextColor = Color(0xFFFFFFFF);
  static const Color warningIconColor = Color(0xFFFDB022);

  String get _resolvedTitle {
    final trimmed = message.trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    return notice?.displayTitle ?? '';
  }

  String get _resolvedModalContent {
    final explicitContent =
        MSXKlineStockNoticeItem.normalizeStockNoticeContent(content);
    if (explicitContent.isNotEmpty) {
      return explicitContent;
    }
    final noticeContent = notice?.displayContent ?? '';
    if (noticeContent.isNotEmpty) {
      return noticeContent;
    }
    return _resolvedTitle;
  }

  static bool resolveIsDark(BuildContext context, {bool? isDarkOverride}) {
    if (isDarkOverride != null) {
      return isDarkOverride;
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

  bool _resolveIsDark(BuildContext context) {
    return resolveIsDark(context, isDarkOverride: isDarkOverride);
  }

  void _handleBannerTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    final modalBody = _resolvedModalContent;
    if (modalBody.isEmpty) {
      return;
    }
    showMSXKlineStockNoticeModal(
      context,
      title: modalTitle,
      content: modalBody,
    );
  }

  void _handleCloseTap() {
    if (notice != null) {
      MSXKlineStockNoticeRepository.markNoticeDismissed(notice);
    }
    onClose?.call();
  }

  @override
  Widget build(BuildContext context) {
    final displayTitle = _resolvedTitle;
    if (displayTitle.isEmpty) {
      return const SizedBox.shrink();
    }
    final bool isDark = _resolveIsDark(context);
    final Color backgroundColor =
        isDark ? darkBackgroundColor : lightBackgroundColor;
    final Color foregroundColor = isDark ? darkTextColor : lightTextColor;

    const closeWidth = 44.0;
    const verticalPadding = 12.0;
    final bannerChild = Container(
      key: const ValueKey('msx_kline_stock_notice_banner'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: closeWidth),
            child: GestureDetector(
              key: const ValueKey('msx_kline_stock_notice_tap_area'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _handleBannerTap(context),
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 14,
                  top: verticalPadding,
                  bottom: verticalPadding,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      key: const ValueKey('msx_kline_stock_notice_warning_icon'),
                      height: 18,
                      child: Center(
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
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        displayTitle,
                        key: const ValueKey('msx_kline_stock_notice_text'),
                        softWrap: true,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          height: 18 / 12,
                          color: foregroundColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // 右侧留白和换行后的下方区域都归关闭区，标题区域单独处理详情点击。
          Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            width: closeWidth,
            child: GestureDetector(
              key: const ValueKey('msx_kline_stock_notice_close_button'),
              behavior: HitTestBehavior.opaque,
              onTap: _handleCloseTap,
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: verticalPadding + 1),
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
            ),
          ),
        ],
      ),
    );
    if (notice == null) {
      return bannerChild;
    }
    return ValueListenableBuilder<int>(
      valueListenable: MSXKlineStockNoticeRepository.dismissedNoticesVersion,
      builder: (context, _, __) {
        if (MSXKlineStockNoticeRepository.isNoticeDismissed(notice)) {
          return const SizedBox.shrink();
        }
        return bannerChild;
      },
    );
  }
}

/// 弹出休市提醒底部详情弹框（对齐 `Modal 弹出层 h5.png` 设计规范）：
/// - 顶栏：左侧「休市提醒」标题 + 右侧 `×` 关闭按钮
/// - 内容区：可滚动的多段落休市通知正文
/// - 底栏：全宽胶囊主按钮「确定」，点击关闭弹框
Future<void> showMSXKlineStockNoticeModal(
  BuildContext context, {
  String? title,
  required String content,
  String? confirmText,
  VoidCallback? onConfirm,
  VoidCallback? onClose,
}) {
  final resolvedTitle = (title != null && title.trim().isNotEmpty)
      ? title.trim()
      : MSXKlineStockNoticeModal.resolveDefaultTitle(context);
  final resolvedConfirm = (confirmText != null && confirmText.trim().isNotEmpty)
      ? confirmText.trim()
      : MSXKlineStockNoticeModal.resolveConfirmText(context);
  final normalizedContent =
      MSXKlineStockNoticeItem.normalizeStockNoticeContent(content);

  return showMSXModal(
    context,
    title: resolvedTitle,
    showClose: true,
    showFooter: true,
    showDragHandle: false,
    confirmText: resolvedConfirm,
    onConfirm: onConfirm,
    onClose: onClose,
    bodyPadding: const EdgeInsets.fromLTRB(
      MSXUIConstants.spacing16,
      MSXUIConstants.spacing12,
      MSXUIConstants.spacing16,
      MSXUIConstants.spacing8,
    ),
    child: MSXKlineStockNoticeModalBody(
      content: normalizedContent,
    ),
  );
}

/// 休市提醒底部弹窗正文内容组件。
class MSXKlineStockNoticeModalBody extends StatelessWidget {
  const MSXKlineStockNoticeModalBody({
    super.key,
    required this.content,
  });

  final String content;

  static const contentKey = ValueKey('msx_stock_notice_modal_content');
  static const scrollKey = ValueKey('msx_stock_notice_modal_scroll');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final maxBodyHeight = MediaQuery.sizeOf(context).height * 0.55;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: maxBodyHeight < 180 ? 180 : maxBodyHeight,
      ),
      child: SingleChildScrollView(
        key: scrollKey,
        child: SizedBox(
          width: double.infinity,
          child: Text(
            content,
            key: contentKey,
            style: colors.textFirst.s14W400.copyWith(height: 1.5),
          ),
        ),
      ),
    );
  }
}

/// 休市提醒弹窗多语言标题与按钮文案辅助工具。
class MSXKlineStockNoticeModal {
  const MSXKlineStockNoticeModal._();

  static String resolveDefaultTitle(BuildContext context) {
    final rawLang = (MSXAppInfoManager().appInfo?.lang ?? '').toLowerCase();
    if (rawLang.startsWith('en')) {
      return 'Market Closure Notice';
    }
    final l10n = Localizations.of<Lt>(context, Lt);
    if (l10n != null && l10n.confirm.toLowerCase() == 'confirm') {
      return 'Market Closure Notice';
    }
    return '休市提醒';
  }

  static String resolveConfirmText(BuildContext context) {
    final l10n = Localizations.of<Lt>(context, Lt);
    if (l10n != null && l10n.confirm.trim().isNotEmpty) {
      return l10n.confirm;
    }
    final rawLang = (MSXAppInfoManager().appInfo?.lang ?? '').toLowerCase();
    if (rawLang.startsWith('en')) {
      return 'Confirm';
    }
    if (rawLang.contains('tw') ||
        rawLang.contains('hk') ||
        rawLang.contains('hant')) {
      return '確定';
    }
    return '确定';
  }
}
