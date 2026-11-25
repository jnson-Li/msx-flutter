import 'dart:convert';

/// 资源位投放平台枚举值（1: Web, 2: Mobile App, 3: Web+App 双端）
const int kResourcePlatformWeb = 1;
const int kResourcePlatformMobile = 2;
const int kResourcePlatformBoth = 3;

/// 新老用户分界窗口（注册不足 7 天为新用户，满 7 天及以上为老用户）
const int kNewUserWindowDays = 7;

/// 悬浮球用户主动关闭后的正式冷却重现时长（8 小时）
const int kFloatingCloseCooldownHours = 8;
const int kFloatingCloseCooldownMs =
    kFloatingCloseCooldownHours * 60 * 60 * 1000;

/// Debug 联调默认冷却（10 分钟）；仅经 resolveFloatingCloseCooldownMs 在 Debug 下生效
const int kFloatingCloseCooldownDebugMinutes = 10;
const int kFloatingCloseCooldownDebugMs =
    kFloatingCloseCooldownDebugMinutes * 60 * 1000;

/// 全局弹窗频控默认分钟数（当服务端启用全局频控但未返回有效数值时兜底）
const int kDefaultGlobalFrequencyMinutes = 60;

/// Flutter 底部 5 个主 Tab 对应的资源位展示页面标识
enum MSXResourcePage {
  home('home'),
  market('market'),
  trade('trade'),
  wallet('wallet'),
  assets('assets');

  final String apiValue;
  const MSXResourcePage(this.apiValue);
}

/// 弹窗频次控制类型（1: 每次进入页面, 2: 每隔 N 分钟, 3: 每用户仅 1 次）
enum MSXPopupFrequencyType {
  everyEnter(1),
  everyNMinutes(2),
  oncePerUser(3);

  final int code;
  const MSXPopupFrequencyType(this.code);

  static MSXPopupFrequencyType? fromRaw(dynamic raw) {
    final unwrapped = unwrapResourceEnum(raw);
    if (unwrapped is int) {
      for (final item in MSXPopupFrequencyType.values) {
        if (item.code == unwrapped) return item;
      }
    }
    final normalized = unwrapped?.toString().trim().toLowerCase() ?? '';
    switch (normalized) {
      case '1':
      case 'every_enter':
      case 'everyenter':
      case 'always':
        return MSXPopupFrequencyType.everyEnter;
      case '2':
      case 'every_n_minutes':
      case 'everynminutes':
      case 'every_n_hours':
      case 'interval':
        return MSXPopupFrequencyType.everyNMinutes;
      case '3':
      case 'once_per_user':
      case 'onceperuser':
      case 'once':
        return MSXPopupFrequencyType.oncePerUser;
      default:
        return null;
    }
  }
}

/// 弹窗内容模式（1: 图文模式, 2: 全图海报模式）
enum MSXPopupContentMode {
  rich(1),
  image(2);

  final int code;
  const MSXPopupContentMode(this.code);

  static MSXPopupContentMode fromRaw(dynamic raw) {
    final unwrapped = unwrapResourceEnum(raw);
    if (unwrapped == 2 || unwrapped == '2') {
      return MSXPopupContentMode.image;
    }
    final normalized = unwrapped?.toString().trim().toLowerCase() ?? '';
    if (normalized == 'image' ||
        normalized == 'full_image' ||
        normalized == 'poster') {
      return MSXPopupContentMode.image;
    }
    return MSXPopupContentMode.rich;
  }
}

/// 目标用户群主分类（1: 全部用户, 2: XCard 持卡用户, 3: 非 XCard 用户）
enum MSXResourceTargetUser {
  all(1),
  xcard(2),
  nonXcard(3);

  final int code;
  const MSXResourceTargetUser(this.code);

  static MSXResourceTargetUser fromRaw(dynamic raw) {
    final unwrapped = unwrapResourceEnum(raw);
    if (unwrapped == 2 || unwrapped == '2') return MSXResourceTargetUser.xcard;
    if (unwrapped == 3 || unwrapped == '3') {
      return MSXResourceTargetUser.nonXcard;
    }
    final normalized = unwrapped?.toString().trim().toLowerCase() ?? '';
    switch (normalized) {
      case 'xcard':
      case 'xcard_user':
        return MSXResourceTargetUser.xcard;
      case 'non_xcard':
      case 'nonxcard':
      case 'non_xcard_user':
        return MSXResourceTargetUser.nonXcard;
      default:
        return MSXResourceTargetUser.all;
    }
  }
}

/// 用户子分群标签（新用户 / 老用户 / 未实名 KYC / 未入金）
enum MSXResourceUserSubType {
  newUser('new'),
  oldUser('old'),
  unverifiedKyc('unverified_kyc'),
  noDeposit('no_deposit');

  final String code;
  const MSXResourceUserSubType(this.code);

  static MSXResourceUserSubType? fromToken(String rawToken) {
    final token = rawToken.trim().toLowerCase();
    switch (token) {
      case 'new':
      case 'new_user':
      case '1':
        return MSXResourceUserSubType.newUser;
      case 'old':
      case 'old_user':
      case '2':
        return MSXResourceUserSubType.oldUser;
      case 'unverified_kyc':
      case 'no_kyc':
      case 'kyc_unverified':
      case '3':
        return MSXResourceUserSubType.unverifiedKyc;
      case 'no_deposit':
      case 'undeposited':
      case '4':
        return MSXResourceUserSubType.noDeposit;
      default:
        return null;
    }
  }
}

/// 多语言文本字典类型（key 归一化为小写下划线语言码，如 cn / hk / tw / en / ja / ko）
typedef MSXLocalizedField = Map<String, String>;

/// 站内弹窗资源标准化模型（屏蔽后端 camelCase / snake_case 及嵌套 i18nContent 差异）
class MSXPopupResource {
  final String id;
  final String name;
  final List<MSXResourcePage> pages;
  final int? startTimeMs;
  final int? endTimeMs;
  final int? updatedAtMs;
  final int sort;
  final bool isTop;
  final bool requiresLogin;
  final MSXResourceTargetUser targetUser;
  final List<MSXResourceUserSubType> userSubTypes;
  final MSXPopupFrequencyType frequencyType;
  final int frequencyMinutes;
  final bool globalFrequency;
  final bool coolingDown;
  final int? nextAvailableTimeMs;
  final MSXPopupContentMode contentMode;
  final bool darkMode;
  final MSXLocalizedField dayIcons;
  final MSXLocalizedField nightIcons;
  final MSXLocalizedField titles;
  final MSXLocalizedField contents;
  final MSXLocalizedField buttonTexts;
  final String appUrl;

  const MSXPopupResource({
    required this.id,
    required this.name,
    required this.pages,
    required this.startTimeMs,
    required this.endTimeMs,
    this.updatedAtMs,
    required this.sort,
    this.isTop = false,
    required this.requiresLogin,
    required this.targetUser,
    required this.userSubTypes,
    required this.frequencyType,
    required this.frequencyMinutes,
    required this.globalFrequency,
    this.coolingDown = false,
    this.nextAvailableTimeMs,
    required this.contentMode,
    required this.darkMode,
    required this.dayIcons,
    required this.nightIcons,
    required this.titles,
    required this.contents,
    required this.buttonTexts,
    required this.appUrl,
  });
}

/// 右下角悬浮球资源标准化模型
class MSXFloatingResource {
  final String id;
  final String name;
  final List<MSXResourcePage> pages;
  final int? startTimeMs;
  final int? endTimeMs;
  final int? updatedAtMs;
  final int sort;
  final bool isTop;
  final bool requiresLogin;
  final MSXResourceTargetUser targetUser;
  final List<MSXResourceUserSubType> userSubTypes;
  final MSXLocalizedField dayIcons;
  final MSXLocalizedField nightIcons;
  final String appUrl;

  const MSXFloatingResource({
    required this.id,
    required this.name,
    required this.pages,
    required this.startTimeMs,
    required this.endTimeMs,
    this.updatedAtMs,
    required this.sort,
    this.isTop = false,
    required this.requiresLogin,
    required this.targetUser,
    required this.userSubTypes,
    required this.dayIcons,
    required this.nightIcons,
    required this.appUrl,
  });
}

/// 单页面维度的资源位聚合结果（包含弹窗列表、悬浮球列表、全局频控配置及服务端时钟快照）
class MSXResourceBundle {
  final List<MSXPopupResource> popups;
  final List<MSXFloatingResource> floatings;
  final int globalFrequencyMinutes;
  final bool globalCoolingDown;
  final int? globalNextAvailableTimeMs;
  final int? serverTimeMs;
  final int fetchedAtMs;

  const MSXResourceBundle({
    required this.popups,
    required this.floatings,
    required this.globalFrequencyMinutes,
    this.globalCoolingDown = false,
    this.globalNextAvailableTimeMs,
    this.serverTimeMs,
    required this.fetchedAtMs,
  });

  factory MSXResourceBundle.empty({int fetchedAtMs = 0}) {
    return MSXResourceBundle(
      popups: const <MSXPopupResource>[],
      floatings: const <MSXFloatingResource>[],
      globalFrequencyMinutes: 0,
      fetchedAtMs: fetchedAtMs,
    );
  }
}

/// 本地持久化的资源位展示与关闭状态（按用户哈希作用域隔离）
class MSXResourceDisplayState {
  /// 最近一次受全局频控约束的弹窗真实曝光时间戳（毫秒）
  final int? lastGlobalPopupAt;

  /// 各弹窗最近一次真实曝光时间戳（popupId -> timestampMs）
  final Map<String, int> popupLastShownAt;

  /// oncePerUser（每用户仅 1 次）弹窗已曝光标记（永久保留，不随下线列表裁剪）
  final Map<String, bool> shownOnce;

  /// 各页面当前轮次已展示过的弹窗 ID 列表（page.apiValue -> [popupId]）
  final Map<String, List<String>> cycleShownIds;

  /// 各页面最近一次展示的弹窗 ID，用于新一轮重置时避免同弹窗连续背靠背出现
  final Map<String, String> lastShownPopupId;

  /// 用户主动点击关闭的悬浮球记录（兼容旧布尔标记）
  final Map<String, bool> floatingClosed;

  /// 用户主动点击关闭悬浮球的时间戳记录（floatingId -> closedAtTimestampMs；冷却见 resolveFloatingCloseCooldownMs）
  final Map<String, int> floatingClosedAt;

  const MSXResourceDisplayState({
    this.lastGlobalPopupAt,
    this.popupLastShownAt = const <String, int>{},
    this.shownOnce = const <String, bool>{},
    this.cycleShownIds = const <String, List<String>>{},
    this.lastShownPopupId = const <String, String>{},
    this.floatingClosed = const <String, bool>{},
    this.floatingClosedAt = const <String, int>{},
  });

  static const MSXResourceDisplayState empty = MSXResourceDisplayState();

  MSXResourceDisplayState copyWith({
    int? lastGlobalPopupAt,
    bool clearLastGlobalPopupAt = false,
    Map<String, int>? popupLastShownAt,
    Map<String, bool>? shownOnce,
    Map<String, List<String>>? cycleShownIds,
    Map<String, String>? lastShownPopupId,
    Map<String, bool>? floatingClosed,
    Map<String, int>? floatingClosedAt,
  }) {
    return MSXResourceDisplayState(
      lastGlobalPopupAt: clearLastGlobalPopupAt
          ? null
          : (lastGlobalPopupAt ?? this.lastGlobalPopupAt),
      popupLastShownAt: popupLastShownAt ?? this.popupLastShownAt,
      shownOnce: shownOnce ?? this.shownOnce,
      cycleShownIds: cycleShownIds ?? this.cycleShownIds,
      lastShownPopupId: lastShownPopupId ?? this.lastShownPopupId,
      floatingClosed: floatingClosed ?? this.floatingClosed,
      floatingClosedAt: floatingClosedAt ?? this.floatingClosedAt,
    );
  }

  /// 反序列化并清洗本地缓存 JSON，过滤脏字段与非法数值，防止异常缓存破坏队列选择
  factory MSXResourceDisplayState.sanitizeFromJson(dynamic raw) {
    if (raw is! Map) return MSXResourceDisplayState.empty;

    final rawGlobal = _parsePositiveInt(raw['lastGlobalPopupAt']);

    final popupLastShownAt = <String, int>{};
    final rawLastShownMap = raw['popupLastShownAt'];
    if (rawLastShownMap is Map) {
      rawLastShownMap.forEach((key, value) {
        final id = key?.toString().trim() ?? '';
        final ts = _parsePositiveInt(value);
        if (id.isNotEmpty && ts != null) {
          popupLastShownAt[id] = ts;
        }
      });
    }

    final shownOnce = <String, bool>{};
    final rawShownOnce = raw['shownOnce'];
    if (rawShownOnce is Map) {
      rawShownOnce.forEach((key, value) {
        final id = key?.toString().trim() ?? '';
        if (id.isNotEmpty && value == true) {
          shownOnce[id] = true;
        }
      });
    }

    final cycleShownIds = <String, List<String>>{};
    final rawCycles = raw['cycleShownIds'];
    if (rawCycles is Map) {
      rawCycles.forEach((key, value) {
        final pageKey = key?.toString().trim() ?? '';
        if (pageKey.isEmpty || value is! List) return;
        final ids = value
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList(growable: false);
        if (ids.isNotEmpty) {
          cycleShownIds[pageKey] = ids;
        }
      });
    }

    final lastShownPopupId = <String, String>{};
    final rawLastIdMap = raw['lastShownPopupId'];
    if (rawLastIdMap is Map) {
      rawLastIdMap.forEach((key, value) {
        final pageKey = key?.toString().trim() ?? '';
        final popupId = value?.toString().trim() ?? '';
        if (pageKey.isNotEmpty && popupId.isNotEmpty) {
          lastShownPopupId[pageKey] = popupId;
        }
      });
    }

    final floatingClosed = <String, bool>{};
    final floatingClosedAt = <String, int>{};
    final rawFloatingClosed = raw['floatingClosed'];
    if (rawFloatingClosed is Map) {
      rawFloatingClosed.forEach((key, value) {
        final id = key?.toString().trim() ?? '';
        if (id.isEmpty) return;
        if (value == true) {
          floatingClosed[id] = true;
        } else {
          final ts = _parsePositiveInt(value);
          if (ts != null) {
            floatingClosedAt[id] = ts;
          }
        }
      });
    }

    final rawFloatingClosedAt = raw['floatingClosedAt'];
    if (rawFloatingClosedAt is Map) {
      rawFloatingClosedAt.forEach((key, value) {
        final id = key?.toString().trim() ?? '';
        final ts = _parsePositiveInt(value);
        if (id.isNotEmpty && ts != null) {
          floatingClosedAt[id] = ts;
        }
      });
    }

    return MSXResourceDisplayState(
      lastGlobalPopupAt: rawGlobal,
      popupLastShownAt: popupLastShownAt,
      shownOnce: shownOnce,
      cycleShownIds: cycleShownIds,
      lastShownPopupId: lastShownPopupId,
      floatingClosed: floatingClosed,
      floatingClosedAt: floatingClosedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (lastGlobalPopupAt != null) 'lastGlobalPopupAt': lastGlobalPopupAt,
      'popupLastShownAt': popupLastShownAt,
      'shownOnce': shownOnce,
      'cycleShownIds': cycleShownIds,
      'lastShownPopupId': lastShownPopupId,
      'floatingClosed': floatingClosed,
      if (floatingClosedAt.isNotEmpty) 'floatingClosedAt': floatingClosedAt,
    };
  }
}

/// 当前访问用户的画像快照（字段为 null 表示尚未获取到明确结果，筛选时按未知放行处理）
class MSXResourceViewer {
  final bool isLoggedIn;
  final bool? hasXcard;
  final bool? kycVerified;
  final bool? hasDeposit;
  final int? registeredAtMs;

  const MSXResourceViewer({
    required this.isLoggedIn,
    this.hasXcard,
    this.kycVerified,
    this.hasDeposit,
    this.registeredAtMs,
  });

  static const MSXResourceViewer guest = MSXResourceViewer(isLoggedIn: false);
}

/// 弹窗队列选择结果（包含命中的弹窗以及可能因新一轮重置而更新的轮次状态）
class MSXPopupSelectionResult {
  final MSXPopupResource? popup;
  final MSXResourceDisplayState nextState;
  final bool cycleReset;

  const MSXPopupSelectionResult({
    required this.popup,
    required this.nextState,
    this.cycleReset = false,
  });
}

/// 解包后端可能返回的枚举包装对象（如 {value: 1, code: 'home'}）或原始标量值
dynamic unwrapResourceEnum(dynamic raw) {
  if (raw is Map) {
    if (raw.containsKey('value') && raw['value'] != null) return raw['value'];
    if (raw.containsKey('code') && raw['code'] != null) return raw['code'];
    if (raw.containsKey('id') && raw['id'] != null) return raw['id'];
    if (raw.containsKey('name') && raw['name'] != null) return raw['name'];
  }
  return raw;
}

/// 解析后端时间戳：兼容毫秒整数、秒级整数（< 1e11）、数字字符串及 ISO-8601 日期字符串
int? parseResourceTimestamp(dynamic raw) {
  if (raw == null) return null;
  if (raw is int) {
    if (raw <= 0) return null;
    return raw < 100000000000 ? raw * 1000 : raw;
  }
  if (raw is double) {
    if (raw <= 0 || raw.isNaN || raw.isInfinite) return null;
    final intVal = raw.round();
    return intVal < 100000000000 ? intVal * 1000 : intVal;
  }
  final str = raw.toString().trim();
  if (str.isEmpty) return null;
  final numVal = num.tryParse(str);
  if (numVal != null) {
    if (numVal <= 0) return null;
    final intVal = numVal.round();
    return intVal < 100000000000 ? intVal * 1000 : intVal;
  }
  final normalizedIso =
      RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}').hasMatch(str)
          ? str.replaceFirst(' ', 'T')
          : str;
  final parsedDate = DateTime.tryParse(normalizedIso);
  return parsedDate?.millisecondsSinceEpoch;
}

/// 将单个页面字符串归一化为 Flutter 5 个主 Tab 枚举；注意在 Flutter 中 wallet(XCard) 与 assets(资产) 为两个独立 Tab
MSXResourcePage? normalizeResourcePage(dynamic raw) {
  final token = unwrapResourceEnum(raw)
          ?.toString()
          .trim()
          .toLowerCase()
          .replaceAll('-', '_') ??
      '';
  switch (token) {
    case 'home':
    case 'homepage':
    case 'index':
    case '1':
      return MSXResourcePage.home;
    case 'market':
    case 'markets':
    case 'quote':
    case 'quotes':
    case '2':
      return MSXResourcePage.market;
    case 'trade':
    case 'trading':
    case 'contract':
    case 'futures':
    case 'spot':
    case '3':
      return MSXResourcePage.trade;
    case 'wallet':
    case 'xcard':
    case 'card':
    case '4':
      return MSXResourcePage.wallet;
    case 'assets':
    case 'asset':
    case 'account':
    case 'finance':
    case '5':
      return MSXResourcePage.assets;
    default:
      return null;
  }
}

/// 解析多选或单选页面字段：支持数组、JSON 数组字符串及逗号分隔字符串（如 "home,trade"）
List<MSXResourcePage> normalizeResourcePages(dynamic raw) {
  if (raw == null) return const <MSXResourcePage>[];
  final pages = <MSXResourcePage>{};

  void collect(dynamic item) {
    if (item == null) return;
    if (item is List) {
      for (final sub in item) {
        collect(sub);
      }
      return;
    }
    final text = unwrapResourceEnum(item)?.toString().trim() ?? '';
    if (text.isEmpty) return;
    if (text.startsWith('[') && text.endsWith(']')) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is List) {
          collect(decoded);
          return;
        }
      } catch (_) {
        // 非标准 JSON 数组时回退按逗号切分，避免脏字符串抛错中断解析
      }
    }
    for (final part in text.split(',')) {
      final page = normalizeResourcePage(part);
      if (page != null) {
        pages.add(page);
      }
    }
  }

  collect(raw);
  return pages.toList(growable: false);
}

/// 解析新平台全局弹窗频控配置：
/// 兼容 biz-app `{ globalConfig: { configValue: 60, status: 2 } }`（status=1 关闭，status=2 开启）及扁平字段
int resolveGlobalFrequencyMinutes(dynamic rawPayload) {
  if (rawPayload is! Map) return 0;

  final globalConfig = rawPayload['globalConfig'] ??
      rawPayload['global_config'] ??
      rawPayload['config'];
  if (globalConfig is Map) {
    final status = _parseInt(unwrapResourceEnum(globalConfig['status']));
    if (status == 1) {
      return 0;
    }
    final configVal = _parseInt(
      globalConfig['configValue'] ??
          globalConfig['config_value'] ??
          globalConfig['minutes'] ??
          globalConfig['freqMinutes'],
    );
    if (status == 2) {
      return (configVal != null && configVal >= 0)
          ? configVal
          : kDefaultGlobalFrequencyMinutes;
    }
    if (configVal != null && configVal > 0) {
      return configVal;
    }
  }

  final directMinutes = _parseInt(
    rawPayload['globalFrequencyMinutes'] ??
        rawPayload['global_frequency_minutes'] ??
        rawPayload['globalFreqMinutes'] ??
        rawPayload['global_freq_minutes'],
  );
  if (directMinutes != null && directMinutes > 0) {
    return directMinutes;
  }

  final directHours = _parseInt(
    rawPayload['globalFrequencyHours'] ?? rawPayload['global_frequency_hours'],
  );
  if (directHours != null && directHours > 0) {
    return directHours * 60;
  }
  return 0;
}

/// 解析新平台弹窗响应顶层或 globalConfig 携带的服务端当前时间戳（毫秒），用于客户端校准时钟差值
int? resolveResourceServerTimeMs(dynamic rawPayload) {
  if (rawPayload is! Map) return null;
  final topLevel = parseResourceTimestamp(
    rawPayload['serverTime'] ??
        rawPayload['server_time'] ??
        rawPayload['currentTime'] ??
        rawPayload['current_time'],
  );
  if (topLevel != null && topLevel > 0) {
    return topLevel;
  }
  final globalConfig = rawPayload['globalConfig'] ??
      rawPayload['global_config'] ??
      rawPayload['config'];
  if (globalConfig is Map) {
    final nested = parseResourceTimestamp(
      globalConfig['serverTime'] ??
          globalConfig['server_time'] ??
          globalConfig['currentTime'] ??
          globalConfig['current_time'],
    );
    if (nested != null && nested > 0) {
      return nested;
    }
  }
  return null;
}

/// 解析全局频控当前是否处于服务端冷却状态（当 status=1 全局频控关闭时恒为 false）
bool resolveGlobalCoolingDown(dynamic rawPayload) {
  if (rawPayload is! Map) return false;
  final globalConfig = rawPayload['globalConfig'] ??
      rawPayload['global_config'] ??
      rawPayload['config'];
  if (globalConfig is Map) {
    final status = _parseInt(unwrapResourceEnum(globalConfig['status']));
    if (status == 1) return false;
    return _parseBoolFlag(
      globalConfig['coolingDown'] ??
          globalConfig['cooling_down'] ??
          globalConfig['isCoolingDown'] ??
          globalConfig['is_cooling_down'],
      defaultValue: false,
    );
  }
  return _parseBoolFlag(
    rawPayload['globalCoolingDown'] ?? rawPayload['global_cooling_down'],
    defaultValue: false,
  );
}

/// 解析全局频控下次可展示的服务端时间戳（毫秒；status=1 关闭时返回 null）
int? resolveGlobalNextAvailableTimeMs(dynamic rawPayload) {
  if (rawPayload is! Map) return null;
  final globalConfig = rawPayload['globalConfig'] ??
      rawPayload['global_config'] ??
      rawPayload['config'];
  if (globalConfig is Map) {
    final status = _parseInt(unwrapResourceEnum(globalConfig['status']));
    if (status == 1) return null;
    final parsed = parseResourceTimestamp(
      globalConfig['nextAvailableTime'] ??
          globalConfig['next_available_time'] ??
          globalConfig['nextAvailableAt'] ??
          globalConfig['next_available_at'] ??
          globalConfig['cooldownUntil'] ??
          globalConfig['cooldown_until'],
    );
    if (parsed != null && parsed > 0) {
      return parsed;
    }
  }
  return parseResourceTimestamp(
    rawPayload['globalNextAvailableTime'] ??
        rawPayload['global_next_available_time'],
  );
}

/// 解析并过滤弹窗列表响应：校验平台、启用状态、页面归属与频控参数，统一输出标准化模型
List<MSXPopupResource> normalizePopupList(
  dynamic rawPayload, {
  String? baseHost,
}) {
  final rawList = _extractRawRecordList(rawPayload);
  final result = <MSXPopupResource>[];

  for (final entry in rawList) {
    if (entry is! Map) continue;
    if (!_matchesMobilePlatform(entry)) continue;
    if (!_isOnlineStatus(entry)) continue;

    final id = _normalizeRecordId(
      entry['id'] ?? entry['popupId'] ?? entry['popup_id'],
    );
    if (id.isEmpty) continue;

    final pages = normalizeResourcePages(
      entry['page'] ??
          entry['pages'] ??
          entry['displayPage'] ??
          entry['display_page'],
    );
    if (pages.isEmpty) continue;

    final frequencyType = MSXPopupFrequencyType.fromRaw(
      entry['freqType'] ?? entry['freq_type'] ?? entry['frequencyType'],
    );
    if (frequencyType == null) continue;

    // 频次分钟数转换：优先读取新平台 freqMinutes / freq_minutes，兼容旧字段 freqHours（按 ×60 折算为分钟）
    int? frequencyMinutes = _parseInt(
      entry['freqMinutes'] ??
          entry['freq_minutes'] ??
          entry['frequencyMinutes'],
    );
    if (frequencyMinutes == null) {
      final legacyHours = _parseInt(entry['freqHours'] ?? entry['freq_hours']);
      if (legacyHours != null) {
        frequencyMinutes = legacyHours * 60;
      }
    }
    frequencyMinutes ??= 0;
    if (frequencyType == MSXPopupFrequencyType.everyNMinutes &&
        frequencyMinutes <= 0) {
      continue;
    }

    final coolingDown = _parseBoolFlag(
      entry['coolingDown'] ??
          entry['cooling_down'] ??
          entry['isCoolingDown'] ??
          entry['is_cooling_down'],
      defaultValue: false,
    );
    final nextAvailableTimeMs = parseResourceTimestamp(
      entry['nextAvailableTime'] ??
          entry['next_available_time'] ??
          entry['nextAvailableAt'] ??
          entry['next_available_at'] ??
          entry['cooldownUntil'] ??
          entry['cooldown_until'],
    );

    final i18nExtracted = _extractI18nFields(
      entry['i18nContent'] ?? entry['i18n_content'],
      baseHost: baseHost,
    );

    final dayIcons = _mergeLocalizedFields(
      i18nExtracted.dayIcons,
      _parseTopLevelLocalizedMap(
        entry['dayIcon'] ?? entry['day_icon'],
        isAssetUrl: true,
        baseHost: baseHost,
      ),
    );
    final nightIcons = _mergeLocalizedFields(
      i18nExtracted.nightIcons,
      _parseTopLevelLocalizedMap(
        entry['nightIcon'] ?? entry['night_icon'],
        isAssetUrl: true,
        baseHost: baseHost,
      ),
    );
    final titles = _mergeLocalizedFields(
      i18nExtracted.titles,
      _parseTopLevelLocalizedMap(entry['title']),
    );
    final contents = _mergeLocalizedFields(
      i18nExtracted.contents,
      _parseTopLevelLocalizedMap(entry['content']),
    );
    final buttonTexts = _mergeLocalizedFields(
      i18nExtracted.buttonTexts,
      _parseTopLevelLocalizedMap(
        entry['buttonName'] ?? entry['button_name'] ?? entry['buttonText'],
      ),
    );

    final contentMode = MSXPopupContentMode.fromRaw(
      entry['contentMode'] ?? entry['content_mode'],
    );

    result.add(
      MSXPopupResource(
        id: id,
        name: (entry['name'] ?? '').toString().trim(),
        pages: pages,
        startTimeMs: parseResourceTimestamp(
          entry['startTime'] ?? entry['start_time'],
        ),
        endTimeMs: parseResourceTimestamp(
          entry['endTime'] ?? entry['end_time'],
        ),
        updatedAtMs: parseResourceTimestamp(
          entry['topTime'] ??
              entry['top_time'] ??
              entry['updatedAt'] ??
              entry['updated_at'] ??
              entry['updateTime'] ??
              entry['update_time'],
        ),
        sort: _parseInt(entry['sort']) ?? 0,
        isTop: _parseBoolFlag(
          entry['isTop'] ??
              entry['is_top'] ??
              entry['top'] ??
              entry['pinned'],
          defaultValue: false,
        ),
        requiresLogin: _parseRequiresLogin(
          entry['isLogin'] ?? entry['is_login'] ?? entry['requiresLogin'],
        ),
        targetUser: MSXResourceTargetUser.fromRaw(
          entry['targetUserType'] ??
              entry['target_user_type'] ??
              entry['targetUser'],
        ),
        userSubTypes: _parseUserSubTypes(
          entry['userSubType'] ?? entry['user_sub_type'],
        ),
        frequencyType: frequencyType,
        frequencyMinutes: frequencyMinutes,
        globalFrequency: _parseBoolFlag(
          entry['isGlobalFreq'] ??
              entry['is_global_freq'] ??
              entry['globalFrequency'],
          defaultValue: true,
        ),
        coolingDown: coolingDown,
        nextAvailableTimeMs: nextAvailableTimeMs,
        contentMode: contentMode,
        darkMode: _parseBoolFlag(
          entry['isDarkMode'] ?? entry['is_dark_mode'] ?? entry['darkMode'],
          defaultValue: false,
        ),
        dayIcons: dayIcons,
        nightIcons: nightIcons,
        titles: titles,
        contents: contents,
        buttonTexts: buttonTexts,
        appUrl: _extractAppUrl(entry),
      ),
    );
  }

  return result;
}

/// 解析并过滤悬浮球列表响应：新平台悬浮球日夜间图标统一收敛在 i18nContent 内，同时兼容顶层字段
List<MSXFloatingResource> normalizeFloatingList(
  dynamic rawPayload, {
  String? baseHost,
}) {
  final rawList = _extractRawRecordList(rawPayload);
  final result = <MSXFloatingResource>[];

  for (final entry in rawList) {
    if (entry is! Map) continue;
    if (!_matchesMobilePlatform(entry)) continue;
    if (!_isOnlineStatus(entry)) continue;

    final id = _normalizeRecordId(
      entry['id'] ?? entry['floatingId'] ?? entry['floating_id'],
    );
    if (id.isEmpty) continue;

    final pages = normalizeResourcePages(
      entry['displayPage'] ??
          entry['display_page'] ??
          entry['page'] ??
          entry['pages'],
    );
    if (pages.isEmpty) continue;

    final i18nExtracted = _extractI18nFields(
      entry['i18nContent'] ?? entry['i18n_content'],
      baseHost: baseHost,
    );

    final dayIcons = _mergeLocalizedFields(
      i18nExtracted.dayIcons,
      _parseTopLevelLocalizedMap(
        entry['dayIcon'] ?? entry['day_icon'],
        isAssetUrl: true,
        baseHost: baseHost,
      ),
    );
    final nightIcons = _mergeLocalizedFields(
      i18nExtracted.nightIcons,
      _parseTopLevelLocalizedMap(
        entry['nightIcon'] ?? entry['night_icon'],
        isAssetUrl: true,
        baseHost: baseHost,
      ),
    );

    if (dayIcons.isEmpty && nightIcons.isEmpty) continue;

    result.add(
      MSXFloatingResource(
        id: id,
        name: (entry['name'] ?? '').toString().trim(),
        pages: pages,
        startTimeMs: parseResourceTimestamp(
          entry['startTime'] ?? entry['start_time'],
        ),
        endTimeMs: parseResourceTimestamp(
          entry['endTime'] ?? entry['end_time'],
        ),
        updatedAtMs: parseResourceTimestamp(
          entry['topTime'] ??
              entry['top_time'] ??
              entry['updatedAt'] ??
              entry['updated_at'] ??
              entry['updateTime'] ??
              entry['update_time'],
        ),
        sort: _parseInt(entry['sort']) ?? 0,
        isTop: _parseBoolFlag(
          entry['isTop'] ??
              entry['is_top'] ??
              entry['top'] ??
              entry['pinned'],
          defaultValue: false,
        ),
        requiresLogin: _parseRequiresLogin(
          entry['isLogin'] ?? entry['is_login'] ?? entry['requiresLogin'],
        ),
        targetUser: MSXResourceTargetUser.fromRaw(
          entry['targetUserType'] ??
              entry['target_user_type'] ??
              entry['targetUser'],
        ),
        userSubTypes: _parseUserSubTypes(
          entry['userSubType'] ?? entry['user_sub_type'],
        ),
        dayIcons: dayIcons,
        nightIcons: nightIcons,
        appUrl: _extractAppUrl(entry),
      ),
    );
  }

  return result;
}

/// 标准化资源图片地址：支持完整 https/http URL、协议相对路径 `//cdn...` 及相对路径补齐当前线路域名
String resolveResourceAssetUrl(String? rawUrl, {String? baseHost}) {
  final trimmed = rawUrl?.trim() ?? '';
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  if (trimmed.startsWith('//')) {
    return 'https:$trimmed';
  }
  final cleanHost = (baseHost ?? '').trim();
  if (cleanHost.isEmpty) return trimmed;
  final prefix = trimmed.startsWith('/') ? '' : '/';
  return 'https://$cleanHost$prefix$trimmed';
}

/// 归一化多语言字典的语言键（统一小写并将连字符转为下划线，例如 `zh-TW` -> `zh_tw`）
String normalizeResourceLangKey(String rawKey) {
  return rawKey.trim().toLowerCase().replaceAll('-', '_');
}

// ==================== 内部解析辅助方法 ====================

class _ExtractedI18nBundle {
  final MSXLocalizedField titles = <String, String>{};
  final MSXLocalizedField contents = <String, String>{};
  final MSXLocalizedField buttonTexts = <String, String>{};
  final MSXLocalizedField dayIcons = <String, String>{};
  final MSXLocalizedField nightIcons = <String, String>{};
}

/// 解析后端 `i18nContent` 字段：
/// 兼容结构 A（`{ "cn": { "title": "...", "day_icon": "..." }, "en": {...} }`）、
/// 结构 B（`[{ "lang": "cn", "title": "..." }]`）及 JSON 字符串包装形式
_ExtractedI18nBundle _extractI18nFields(
  dynamic rawI18n, {
  String? baseHost,
}) {
  final bundle = _ExtractedI18nBundle();
  dynamic decoded = rawI18n;
  if (decoded is String) {
    final trimmed = decoded.trim();
    if (trimmed.isEmpty) return bundle;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      return bundle;
    }
  }

  void collectLangObject(String rawLangKey, Map<dynamic, dynamic> obj) {
    final langKey = normalizeResourceLangKey(rawLangKey);
    if (langKey.isEmpty) return;

    final title = _firstNonEmptyString(<dynamic>[obj['title']]);
    if (title.isNotEmpty) bundle.titles[langKey] = title;

    final content = _firstNonEmptyString(<dynamic>[
      obj['content'],
      obj['desc'],
      obj['description'],
    ]);
    if (content.isNotEmpty) bundle.contents[langKey] = content;

    final button = _firstNonEmptyString(<dynamic>[
      obj['button_name'],
      obj['buttonName'],
      obj['button_text'],
      obj['buttonText'],
    ]);
    if (button.isNotEmpty) bundle.buttonTexts[langKey] = button;

    final dayIcon = resolveResourceAssetUrl(
      _firstNonEmptyString(<dynamic>[
        obj['day_icon'],
        obj['dayIcon'],
        obj['icon'],
      ]),
      baseHost: baseHost,
    );
    if (dayIcon.isNotEmpty) bundle.dayIcons[langKey] = dayIcon;

    final nightIcon = resolveResourceAssetUrl(
      _firstNonEmptyString(<dynamic>[
        obj['night_icon'],
        obj['nightIcon'],
      ]),
      baseHost: baseHost,
    );
    if (nightIcon.isNotEmpty) bundle.nightIcons[langKey] = nightIcon;
  }

  if (decoded is Map) {
    decoded.forEach((key, value) {
      if (value is Map) {
        collectLangObject(key.toString(), value);
      } else if (value is String) {
        // 兼容可能再次编码为 JSON 字符串的单语种节点
        final str = value.trim();
        if (str.startsWith('{') && str.endsWith('}')) {
          try {
            final nested = jsonDecode(str);
            if (nested is Map) {
              collectLangObject(key.toString(), nested);
            }
          } catch (_) {
            // 非 JSON 对象字符串忽略
          }
        }
      }
    });
  } else if (decoded is List) {
    for (final item in decoded) {
      if (item is Map) {
        final lang = (item['lang'] ?? item['language'] ?? item['locale'] ?? '')
            .toString();
        collectLangObject(lang, item);
      }
    }
  }

  return bundle;
}

MSXLocalizedField _parseTopLevelLocalizedMap(
  dynamic raw, {
  bool isAssetUrl = false,
  String? baseHost,
}) {
  if (raw == null) return const <String, String>{};
  dynamic decoded = raw;
  if (decoded is String) {
    final trimmed = decoded.trim();
    if (trimmed.isEmpty) return const <String, String>{};
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        decoded = jsonDecode(trimmed);
      } catch (_) {
        decoded = trimmed;
      }
    } else {
      final normalizedVal = isAssetUrl
          ? resolveResourceAssetUrl(trimmed, baseHost: baseHost)
          : trimmed;
      return normalizedVal.isEmpty
          ? const <String, String>{}
          : <String, String>{'default': normalizedVal};
    }
  }

  if (decoded is Map) {
    final map = <String, String>{};
    decoded.forEach((key, value) {
      final langKey = normalizeResourceLangKey(key.toString());
      final rawVal = value?.toString().trim() ?? '';
      final val = isAssetUrl
          ? resolveResourceAssetUrl(rawVal, baseHost: baseHost)
          : rawVal;
      if (langKey.isNotEmpty && val.isNotEmpty) {
        map[langKey] = val;
      }
    });
    return map;
  }
  return const <String, String>{};
}

MSXLocalizedField _mergeLocalizedFields(
  MSXLocalizedField primary,
  MSXLocalizedField fallback,
) {
  if (primary.isEmpty) return fallback;
  if (fallback.isEmpty) return primary;
  return <String, String>{
    ...fallback,
    ...primary,
  };
}

List<dynamic> _extractRawRecordList(dynamic rawPayload) {
  if (rawPayload is List) return rawPayload;
  if (rawPayload is Map) {
    for (final key in const <String>[
      'list',
      'items',
      'records',
      'rows',
      'popups',
      'floatingWindows',
      'floatings',
      'data',
    ]) {
      final candidate = rawPayload[key];
      if (candidate is List) return candidate;
    }
  }
  return const <dynamic>[];
}

/// 判断资源项是否面向移动端 App 投放：
/// 新平台 biz-app 与 RN 约定 platform=1 为仅 Web，platform=2 为仅 App，platform=3 为 Web+App 双端；
/// 移动端必须同时保留 2（仅 App）与 3（Web+App），仅排除 1（仅 Web）。
bool _matchesMobilePlatform(Map<dynamic, dynamic> entry) {
  final rawPlatform = entry['platform'];
  if (rawPlatform == null) return true;
  final unwrapped = unwrapResourceEnum(rawPlatform);
  if (unwrapped is num) {
    final code = unwrapped.toInt();
    return code == kResourcePlatformMobile ||
        code == kResourcePlatformBoth ||
        code == 0;
  }
  final text = unwrapped.toString().trim().toLowerCase();
  if (text.isEmpty || text == 'all' || text == '0') return true;
  final tokens = text.split(',').map((e) => e.trim()).toSet();
  return tokens.contains('2') ||
      tokens.contains('3') ||
      tokens.contains('app') ||
      tokens.contains('mobile') ||
      tokens.contains('both') ||
      tokens.contains('web+app') ||
      tokens.contains('web_app') ||
      tokens.contains('webapp') ||
      tokens.contains('ios') ||
      tokens.contains('android');
}

bool _isOnlineStatus(Map<dynamic, dynamic> entry) {
  final rawStatus = entry['status'];
  if (rawStatus == null) return true;
  final unwrapped = unwrapResourceEnum(rawStatus);
  if (unwrapped is bool) return unwrapped;
  final code = _parseInt(unwrapped);
  if (code != null) {
    // biz-app 状态约定：0=草稿, 1=上线展示中, 2=已下线, 3=待生效定时
    return code == 1;
  }
  final normalized = unwrapped.toString().trim().toLowerCase();
  return normalized == 'online' ||
      normalized == 'active' ||
      normalized == 'enabled' ||
      normalized == 'published';
}

String _normalizeRecordId(dynamic rawId) {
  if (rawId == null) return '';
  final str = rawId.toString().trim();
  return str;
}

bool _parseRequiresLogin(dynamic raw) {
  final unwrapped = unwrapResourceEnum(raw);
  if (unwrapped == null) return false;
  if (unwrapped is bool) return unwrapped;
  if (unwrapped is num) return unwrapped.toInt() == 1;
  final str = unwrapped.toString().trim().toLowerCase();
  return str == '1' || str == 'true' || str == 'yes' || str == 'login';
}

bool _parseBoolFlag(dynamic raw, {required bool defaultValue}) {
  final unwrapped = unwrapResourceEnum(raw);
  if (unwrapped == null) return defaultValue;
  if (unwrapped is bool) return unwrapped;
  if (unwrapped is num) return unwrapped.toInt() == 1;
  final str = unwrapped.toString().trim().toLowerCase();
  if (str == '1' || str == 'true' || str == 'yes') return true;
  if (str == '0' || str == 'false' || str == 'no') return false;
  return defaultValue;
}

List<MSXResourceUserSubType> _parseUserSubTypes(dynamic raw) {
  if (raw == null) return const <MSXResourceUserSubType>[];
  final set = <MSXResourceUserSubType>{};

  void collect(dynamic item) {
    if (item == null) return;
    if (item is List) {
      for (final sub in item) {
        collect(sub);
      }
      return;
    }
    final text = unwrapResourceEnum(item)?.toString().trim() ?? '';
    if (text.isEmpty) return;
    if (text.startsWith('[') && text.endsWith(']')) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is List) {
          collect(decoded);
          return;
        }
      } catch (_) {
        // 非 JSON 数组时继续按逗号拆分
      }
    }
    for (final part in text.split(',')) {
      final parsed = MSXResourceUserSubType.fromToken(part);
      if (parsed != null) {
        set.add(parsed);
      }
    }
  }

  collect(raw);
  return set.toList(growable: false);
}

/// 提取移动端点击跳转地址：
/// 优先取非空 appUrl / app_url；若后台配置 Web+App 双端且 appUrl 留空（"" 或 null），自动回退 webUrl / web_url
String _extractAppUrl(Map<dynamic, dynamic> entry) {
  return _firstNonEmptyString(<dynamic>[
    entry['appUrl'],
    entry['app_url'],
    entry['jumpUrl'],
    entry['jump_url'],
    entry['webUrl'],
    entry['web_url'],
    entry['link'],
  ]);
}

String _firstNonEmptyString(List<dynamic> candidates) {
  for (final candidate in candidates) {
    if (candidate == null) continue;
    final trimmed = candidate.toString().trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
  }
  return '';
}

int? _parseInt(dynamic raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  return int.tryParse(raw.toString().trim());
}

int? _parsePositiveInt(dynamic raw) {
  final parsed = _parseInt(raw);
  if (parsed == null || parsed <= 0) return null;
  return parsed;
}
