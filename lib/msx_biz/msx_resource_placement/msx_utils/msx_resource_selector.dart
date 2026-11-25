import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';

const int _kMinuteMs = 60 * 1000;
const int _kDefaultIntervalMinutes = 24 * 60;
const int _kNewUserWindowMs = kNewUserWindowDays * 24 * 60 * 60 * 1000;

/// 构建多语言字典查找候选序列：
/// 繁体语言（zh_TW / hk / tw）严格优先匹配繁体键再回退简体；所有语种最终回退英文及首个非空值
List<String> buildResourceLanguageCandidates(String? rawLanguage) {
  final normalized = normalizeResourceLangKey(rawLanguage ?? '');
  final candidates = <String>[];

  void addCandidate(String key) {
    if (key.isNotEmpty && !candidates.contains(key)) {
      candidates.add(key);
    }
  }

  if (normalized == 'zh_tw' ||
      normalized == 'zh_hk' ||
      normalized == 'zh_hant' ||
      normalized == 'hk' ||
      normalized == 'tw') {
    for (final key in const <String>[
      'hk',
      'tw',
      'zh_tw',
      'zh_hk',
      'zh_hant',
      'cn',
      'zh_cn',
      'zh',
      'zh_hans',
    ]) {
      addCandidate(key);
    }
  } else if (normalized == 'zh_cn' ||
      normalized == 'zh_hans' ||
      normalized == 'cn' ||
      normalized == 'zh') {
    for (final key in const <String>[
      'cn',
      'zh_cn',
      'zh',
      'zh_hans',
      'hk',
      'tw',
      'zh_tw',
      'zh_hk',
    ]) {
      addCandidate(key);
    }
  } else if (normalized.isNotEmpty) {
    addCandidate(normalized);
    final baseCode = normalized.split('_').first;
    addCandidate(baseCode);
  }

  for (final enKey in const <String>['en', 'en_us', 'en_gb', 'default']) {
    addCandidate(enKey);
  }

  return candidates;
}

/// 从多语言文本字典中按当前语言优先级解析展示文案
String resolveLocalizedResourceText(
  MSXLocalizedField field,
  String? language,
) {
  if (field.isEmpty) return '';
  final candidates = buildResourceLanguageCandidates(language);
  for (final key in candidates) {
    final value = field[key]?.trim() ?? '';
    if (value.isNotEmpty) return value;
  }
  for (final entry in field.entries) {
    final value = entry.value.trim();
    if (value.isNotEmpty) return value;
  }
  return '';
}

/// 解析弹窗图片地址：仅在客户端处于暗黑模式且弹窗开启独立暗黑图（darkMode=true）时优先取夜间图，否则回落白天图
String resolvePopupResourceIcon(
  MSXPopupResource popup, {
  required bool isDark,
  required String? language,
}) {
  final dayUrl = resolveLocalizedResourceText(popup.dayIcons, language);
  final nightUrl = resolveLocalizedResourceText(popup.nightIcons, language);
  if (isDark && popup.darkMode && nightUrl.isNotEmpty) {
    return nightUrl;
  }
  return dayUrl.isNotEmpty ? dayUrl : nightUrl;
}

/// 解析悬浮球图片地址：暗黑模式下优先取夜间图，缺失时回落白天图
String resolveFloatingResourceIcon(
  MSXFloatingResource floating, {
  required bool isDark,
  required String? language,
}) {
  final dayUrl = resolveLocalizedResourceText(floating.dayIcons, language);
  final nightUrl = resolveLocalizedResourceText(floating.nightIcons, language);
  if (isDark && nightUrl.isNotEmpty) {
    return nightUrl;
  }
  return dayUrl.isNotEmpty ? dayUrl : nightUrl;
}

/// 校验弹窗是否具备可渲染的视觉内容：
/// 全图海报模式（contentMode=2）必须存在有效海报图 URL；图文模式（contentMode=1）至少包含图片、标题或正文之一
bool hasRenderablePopupContent(
  MSXPopupResource popup, {
  required bool isDark,
  required String? language,
}) {
  final iconUrl = resolvePopupResourceIcon(
    popup,
    isDark: isDark,
    language: language,
  );
  if (popup.contentMode == MSXPopupContentMode.image) {
    return iconUrl.isNotEmpty;
  }
  final title = resolveLocalizedResourceText(popup.titles, language);
  final content = resolveLocalizedResourceText(popup.contents, language);
  return iconUrl.isNotEmpty || title.isNotEmpty || content.isNotEmpty;
}

/// 生效时间窗口校验：未配置起止时间视为长期有效；起止倒挂或当前时间不在窗口内则拦截
bool matchesResourceSchedule({
  required int? startTimeMs,
  required int? endTimeMs,
  required int nowMs,
}) {
  if (startTimeMs != null && endTimeMs != null && startTimeMs > endTimeMs) {
    return false;
  }
  if (startTimeMs != null && nowMs < startTimeMs) return false;
  if (endTimeMs != null && nowMs > endTimeMs) return false;
  return true;
}

/// 页面匹配校验：弹窗多选页面（如 "home,trade"）在命中任一所属 Tab 时放行
bool matchesResourcePage(List<MSXResourcePage> pages, MSXResourcePage page) {
  if (pages.isEmpty) return false;
  return pages.contains(page);
}

/// 用户人群匹配校验（遵循「仅在能明确证明不匹配时拦截，未知状态放行」原则）：
/// 1. 配置了特定人群定向（XCard/非XCard 或新老用户/未KYC/未入金子标签）时，未登录访客直接拦截；
///    仅勾选 requiresLogin 但面向「全部用户」的资源允许向未登录访客展示，点击时由路由层拦截并引导至登录页；
/// 2. XCard / 非 XCard 主人群按 viewer.hasXcard 判定，null 时放行；
/// 3. userSubTypes 采用 OR 语义（命中任一子标签即匹配），仅当全部子标签均可判定且全部为 false 时拦截。
bool matchesResourceUser({
  required bool requiresLogin,
  required MSXResourceTargetUser targetUser,
  required List<MSXResourceUserSubType> userSubTypes,
  required MSXResourceViewer viewer,
  required int nowMs,
}) {
  final isTargeted =
      targetUser != MSXResourceTargetUser.all || userSubTypes.isNotEmpty;
  if (isTargeted && !viewer.isLoggedIn) return false;

  if (targetUser != MSXResourceTargetUser.all && viewer.hasXcard != null) {
    final matchesCard = targetUser == MSXResourceTargetUser.xcard
        ? viewer.hasXcard!
        : !viewer.hasXcard!;
    if (!matchesCard) return false;
  }

  if (userSubTypes.isNotEmpty) {
    final verdicts = userSubTypes
        .map((subType) => _judgeUserSubType(subType, viewer, nowMs))
        .toList(growable: false);
    final allDecidable = verdicts.every((verdict) => verdict != null);
    if (allDecidable && !verdicts.any((verdict) => verdict == true)) {
      return false;
    }
  }

  return true;
}

bool? _judgeUserSubType(
  MSXResourceUserSubType subType,
  MSXResourceViewer viewer,
  int nowMs,
) {
  switch (subType) {
    case MSXResourceUserSubType.unverifiedKyc:
      return viewer.kycVerified == null ? null : !viewer.kycVerified!;
    case MSXResourceUserSubType.noDeposit:
      return viewer.hasDeposit == null ? null : !viewer.hasDeposit!;
    case MSXResourceUserSubType.newUser:
      if (viewer.registeredAtMs == null) return null;
      return (nowMs - viewer.registeredAtMs!) < _kNewUserWindowMs;
    case MSXResourceUserSubType.oldUser:
      if (viewer.registeredAtMs == null) return null;
      return (nowMs - viewer.registeredAtMs!) >= _kNewUserWindowMs;
  }
}

/// 资源位稳定排序比较器：按 sort 升序排列，sort 相同时按数值 ID 升序兜底（避免字符串排序将 "10" 排在 "9" 前）
int compareResourceBySort({
  required int leftSort,
  required String leftId,
  required int rightSort,
  required String rightId,
}) {
  if (leftSort != rightSort) return leftSort.compareTo(rightSort);
  final leftNum = int.tryParse(leftId);
  final rightNum = int.tryParse(rightId);
  if (leftNum != null && rightNum != null && leftNum != rightNum) {
    return leftNum.compareTo(rightNum);
  }
  return leftId.compareTo(rightId);
}

/// 弹窗优先级排序比较器：
/// 1. 开启置顶（isTop=true）优先排在最前；
/// 2. 多个置顶项按上架开始时间优先，上架时间相同时按更新时间（updatedAtMs）倒序；
/// 3. 其余按 sort 升序及数值 ID 升序兜底。
int comparePopupPriority(MSXPopupResource left, MSXPopupResource right) {
  if (left.isTop != right.isTop) {
    return left.isTop ? -1 : 1;
  }
  if (left.isTop && right.isTop) {
    if (left.startTimeMs != null &&
        right.startTimeMs != null &&
        left.startTimeMs != right.startTimeMs) {
      return right.startTimeMs!.compareTo(left.startTimeMs!);
    }
    if (left.updatedAtMs != null &&
        right.updatedAtMs != null &&
        left.updatedAtMs != right.updatedAtMs) {
      return right.updatedAtMs!.compareTo(left.updatedAtMs!);
    }
  }
  return compareResourceBySort(
    leftSort: left.sort,
    leftId: left.id,
    rightSort: right.sort,
    rightId: right.id,
  );
}

/// 根据服务端当前时间（serverTimeMs）与客户端拉取时间（referenceClientTimeMs）校准服务端目标时间戳：
/// 若未提供服务端时间或客户端基准时间，则原样返回服务端目标时间戳。
int calibrateServerTimestampMs({
  required int targetServerTimeMs,
  int? serverTimeMs,
  int? referenceClientTimeMs,
}) {
  if (serverTimeMs == null ||
      serverTimeMs <= 0 ||
      referenceClientTimeMs == null ||
      referenceClientTimeMs <= 0) {
    return targetServerTimeMs;
  }
  return targetServerTimeMs + (referenceClientTimeMs - serverTimeMs);
}

/// 提取弹窗自身的独立服务端冷却截止时间：
/// 1. 当某弹窗开启了 `globalFrequency=true` 时，后端在任意弹窗上报 `/popups/record` 触发全局冷却后，
///    会将 `globalConfig.nextAvailableTime` 同步回填到所有勾选了全局频控的弹窗（包括尚未展示过的弹窗 B）。
/// 2. 由于服务端 `/popups` 列表项未单独提供“是否存在该弹窗自身曝光记录”字段，此处采用时间戳启发式隔离：
///    - 当 `popup.nextAvailableTimeMs > globalNextAvailableTimeMs` 时，说明该弹窗存在比全局冷却更晚的独立单弹窗冷却（如跨设备已曝光的长周期冷却），予以保留；
///    - 当 `popup.nextAvailableTimeMs <= globalNextAvailableTimeMs` 时，视为全局频控冷却回填值予以剔除，防止未曝光的弹窗 B 被写脏本地 `popupLastShownAt`。
///    - 已知局限：若某弹窗在另一台设备刚展示过且其单弹窗冷却截止时间不晚于全局冷却截止时间，跨设备单弹窗冷却会被此启发式合并至全局冷却窗口内。
int? _resolveIndependentServerPopupNextAvailableTimeMs(
  MSXPopupResource popup, {
  int? globalNextAvailableTimeMs,
}) {
  final rawUntil = popup.nextAvailableTimeMs;
  if (rawUntil == null || rawUntil <= 0) return null;
  if (popup.globalFrequency &&
      globalNextAvailableTimeMs != null &&
      globalNextAvailableTimeMs > 0 &&
      rawUntil <= globalNextAvailableTimeMs) {
    return null;
  }
  return rawUntil;
}

/// 判断单弹窗频控是否已永久耗尽（仅 oncePerUser 且本地已真实曝光，或服务端标记已永久耗尽而非全局冷却连带标记）
bool isPopupFrequencyExhausted(
  MSXPopupResource popup,
  MSXResourceDisplayState state, {
  bool globalCoolingDown = false,
  int? globalNextAvailableTimeMs,
  int? nowMs,
  int? serverTimeMs,
  int? referenceClientTimeMs,
}) {
  if (popup.frequencyType != MSXPopupFrequencyType.oncePerUser) {
    return false;
  }
  if (state.shownOnce[popup.id] == true) {
    return true;
  }
  if (!popup.coolingDown) {
    return false;
  }
  // oncePerUser 真正耗尽时不会再有下一次可用时间（nextAvailableTimeMs 为 null）；
  // 若携带了正数 nextAvailableTimeMs，说明只是受全局频控临时冷却回填而非单次额度耗尽
  if (popup.nextAvailableTimeMs != null && popup.nextAvailableTimeMs! > 0) {
    return false;
  }
  if (popup.globalFrequency) {
    if (globalNextAvailableTimeMs != null && globalNextAvailableTimeMs > 0) {
      final calibratedGlobalUntilMs = calibrateServerTimestampMs(
        targetServerTimeMs: globalNextAvailableTimeMs,
        serverTimeMs: serverTimeMs,
        referenceClientTimeMs: referenceClientTimeMs,
      );
      if (nowMs == null || nowMs <= 0 || calibratedGlobalUntilMs > nowMs) {
        return false;
      }
    } else if (globalCoolingDown) {
      return false;
    }
  }
  return true;
}

/// 判断单弹窗是否处于间隔冷却期：
/// 1. 优先结合方案 C 服务端下发的独立单弹窗 `nextAvailableTimeMs`（剔除全局冷却连带回填值并经 `serverTimeMs` 时钟差校准）判定；
/// 2. 兼顾本地 `popupLastShownAt` 冷却计时；当本地记录时间晚于当前时间（设备时钟回拨）时视为不可信并放行自愈。
bool isPopupCoolingDown(
  MSXPopupResource popup,
  MSXResourceDisplayState state,
  int nowMs, {
  int? serverTimeMs,
  int? referenceClientTimeMs,
  int? globalNextAvailableTimeMs,
}) {
  if (popup.frequencyType != MSXPopupFrequencyType.everyNMinutes) {
    return false;
  }

  final intervalMinutes = popup.frequencyMinutes > 0
      ? popup.frequencyMinutes
      : _kDefaultIntervalMinutes;
  final intervalMs = intervalMinutes * _kMinuteMs;

  final serverNextAvailable = _resolveIndependentServerPopupNextAvailableTimeMs(
    popup,
    globalNextAvailableTimeMs: globalNextAvailableTimeMs,
  );
  if (serverNextAvailable != null && serverNextAvailable > 0) {
    final calibratedUntilMs = calibrateServerTimestampMs(
      targetServerTimeMs: serverNextAvailable,
      serverTimeMs: serverTimeMs,
      referenceClientTimeMs: referenceClientTimeMs,
    );
    if (nowMs < calibratedUntilMs) {
      return true;
    }
  }

  final lastShown = state.popupLastShownAt[popup.id];
  if (lastShown == null || lastShown <= 0) return false;
  if (lastShown > nowMs) return false;

  return (nowMs - lastShown) < intervalMs;
}

/// 判断弹窗是否通过全局频控：
/// 1. 未勾选全局频控（globalFrequency=false）的弹窗显式豁免此限制；
/// 2. 同时融合方案 C 服务端 `globalNextAvailableTimeMs` 与本地 `lastGlobalPopupAt`；
///    未返回明确截止时间或缺少 `referenceClientTimeMs` 锚点时不臆造冷却拦截。
bool passesGlobalPopupFrequency({
  required MSXPopupResource popup,
  required MSXResourceDisplayState state,
  required int nowMs,
  required int globalFrequencyMinutes,
  bool globalCoolingDown = false,
  int? globalNextAvailableTimeMs,
  int? serverTimeMs,
  int? referenceClientTimeMs,
}) {
  if (!popup.globalFrequency) return true;
  if (globalFrequencyMinutes <= 0) return true;

  final globalIntervalMs = globalFrequencyMinutes * _kMinuteMs;
  if (globalNextAvailableTimeMs != null && globalNextAvailableTimeMs > 0) {
    final calibratedUntilMs = calibrateServerTimestampMs(
      targetServerTimeMs: globalNextAvailableTimeMs,
      serverTimeMs: serverTimeMs,
      referenceClientTimeMs: referenceClientTimeMs,
    );
    if (nowMs < calibratedUntilMs) {
      return false;
    }
  }

  final lastGlobal = state.lastGlobalPopupAt;
  if (lastGlobal == null || lastGlobal <= 0) return true;
  if (lastGlobal > nowMs) return true;
  return (nowMs - lastGlobal) >= globalIntervalMs;
}

/// 将服务端方案 C 下发的冷却状态（含 serverTime 时钟差校准）合并同步至本地展示状态：
/// 1. 匿名访客服务端恒返回未冷却（coolingDown=false, nextAvailableTime=null），不影响本地独立计时；
/// 2. 已登录用户仅在服务端返回明确冷却截止时间（nextAvailableTimeMs）时，按 `anchorNowMs - serverTimeMs`
///    校准客户端时钟偏差后，以 `effectiveNowMs` 判断冷却是否仍未过期，再折算等效最近曝光时间并与本地记录取较晚值（max）；
///    若仅返回 `coolingDown=true` 而无截止时间，不臆造冷却起点，避免过度延长冷却。
MSXResourceDisplayState syncServerCooldownToDisplayState({
  required MSXResourceDisplayState state,
  required MSXResourceBundle bundle,
  int? clientNowMs,
}) {
  // anchorNowMs 代表拉取响应时刻的客户端时间锚点，用于与 bundle.serverTimeMs 校准时钟偏差；
  // effectiveNowMs 代表当前判定时刻，用于判断校准后的冷却截止时间是否仍在生效期（未过期）。
  final anchorNowMs = bundle.fetchedAtMs > 0 ? bundle.fetchedAtMs : clientNowMs;
  final effectiveNowMs =
      (clientNowMs != null && clientNowMs > 0) ? clientNowMs : anchorNowMs;
  final hasValidTimeContext = anchorNowMs != null &&
      anchorNowMs > 0 &&
      effectiveNowMs != null &&
      effectiveNowMs > 0;
  final serverTimeMs = bundle.serverTimeMs;
  final rawGlobalUntil = bundle.globalNextAvailableTimeMs;

  int? nextLastGlobalPopupAt = state.lastGlobalPopupAt;
  if (bundle.globalFrequencyMinutes > 0 && hasValidTimeContext) {
    final globalIntervalMs = bundle.globalFrequencyMinutes * _kMinuteMs;
    if (rawGlobalUntil != null && rawGlobalUntil > 0) {
      final calibratedUntilMs = calibrateServerTimestampMs(
        targetServerTimeMs: rawGlobalUntil,
        serverTimeMs: serverTimeMs,
        referenceClientTimeMs: anchorNowMs,
      );
      if (calibratedUntilMs > effectiveNowMs) {
        final impliedLastGlobalAt = calibratedUntilMs - globalIntervalMs;
        if (impliedLastGlobalAt > 0 &&
            (nextLastGlobalPopupAt == null ||
                impliedLastGlobalAt > nextLastGlobalPopupAt)) {
          nextLastGlobalPopupAt = impliedLastGlobalAt;
        }
      }
    }
  }

  Map<String, int>? mutatedLastShownAt;
  Map<String, bool>? mutatedShownOnce;

  for (final popup in bundle.popups) {
    if (popup.id.isEmpty) continue;

    if (popup.frequencyType == MSXPopupFrequencyType.oncePerUser &&
        state.shownOnce[popup.id] != true &&
        isPopupFrequencyExhausted(
          popup,
          state,
          globalCoolingDown: bundle.globalCoolingDown,
          globalNextAvailableTimeMs: rawGlobalUntil,
          nowMs: effectiveNowMs,
          serverTimeMs: serverTimeMs,
          referenceClientTimeMs: anchorNowMs,
        )) {
      mutatedShownOnce ??= Map<String, bool>.from(state.shownOnce);
      mutatedShownOnce[popup.id] = true;
      continue;
    }

    if (popup.frequencyType != MSXPopupFrequencyType.everyNMinutes ||
        !hasValidTimeContext) {
      continue;
    }

    final intervalMinutes = popup.frequencyMinutes > 0
        ? popup.frequencyMinutes
        : _kDefaultIntervalMinutes;
    final intervalMs = intervalMinutes * _kMinuteMs;
    final currentLastShown =
        (mutatedLastShownAt ?? state.popupLastShownAt)[popup.id];

    final rawUntil = _resolveIndependentServerPopupNextAvailableTimeMs(
      popup,
      globalNextAvailableTimeMs: rawGlobalUntil,
    );
    if (rawUntil != null && rawUntil > 0) {
      final calibratedUntilMs = calibrateServerTimestampMs(
        targetServerTimeMs: rawUntil,
        serverTimeMs: serverTimeMs,
        referenceClientTimeMs: anchorNowMs,
      );
      if (calibratedUntilMs > effectiveNowMs) {
        final impliedLastShownAt = calibratedUntilMs - intervalMs;
        if (impliedLastShownAt > 0 &&
            (currentLastShown == null ||
                impliedLastShownAt > currentLastShown)) {
          mutatedLastShownAt ??=
              Map<String, int>.from(state.popupLastShownAt);
          mutatedLastShownAt[popup.id] = impliedLastShownAt;
        }
      }
    }
  }

  if (nextLastGlobalPopupAt == state.lastGlobalPopupAt &&
      mutatedLastShownAt == null &&
      mutatedShownOnce == null) {
    return state;
  }

  return state.copyWith(
    lastGlobalPopupAt: nextLastGlobalPopupAt,
    popupLastShownAt: mutatedLastShownAt,
    shownOnce: mutatedShownOnce,
  );
}

/// 选出当前进入 Tab 应当展示的弹窗：
/// 流程：页面/时间/用户/内容完整性/单次耗尽过滤 -> sort 升序 -> 页面内轮转去重 -> 冷却占位不插队 -> 全局频控与豁免
MSXPopupSelectionResult selectPopupForPage({
  required List<MSXPopupResource> popups,
  required MSXResourcePage page,
  required MSXResourceViewer viewer,
  required MSXResourceDisplayState state,
  required int globalFrequencyMinutes,
  required int nowMs,
  required bool isDark,
  required String? language,
  bool globalCoolingDown = false,
  int? globalNextAvailableTimeMs,
  int? serverTimeMs,
  int? fetchedAtMs,
}) {
  final scheduleNowMs = (serverTimeMs != null &&
          serverTimeMs > 0 &&
          fetchedAtMs != null &&
          fetchedAtMs > 0)
      ? (serverTimeMs + (nowMs - fetchedAtMs))
      : nowMs;

  final queue = popups.where((popup) {
    if (popup.id.isEmpty) return false;
    if (!matchesResourcePage(popup.pages, page)) return false;
    if (!matchesResourceSchedule(
      startTimeMs: popup.startTimeMs,
      endTimeMs: popup.endTimeMs,
      nowMs: scheduleNowMs,
    )) {
      return false;
    }
    if (!matchesResourceUser(
      requiresLogin: popup.requiresLogin,
      targetUser: popup.targetUser,
      userSubTypes: popup.userSubTypes,
      viewer: viewer,
      nowMs: nowMs,
    )) {
      return false;
    }
    if (!hasRenderablePopupContent(
      popup,
      isDark: isDark,
      language: language,
    )) {
      return false;
    }
    if (isPopupFrequencyExhausted(
      popup,
      state,
      globalCoolingDown: globalCoolingDown,
      globalNextAvailableTimeMs: globalNextAvailableTimeMs,
      nowMs: nowMs,
      serverTimeMs: serverTimeMs,
      referenceClientTimeMs: fetchedAtMs,
    )) {
      return false;
    }
    return true;
  }).toList()
    ..sort(comparePopupPriority);

  if (queue.isEmpty) {
    return MSXPopupSelectionResult(popup: null, nextState: state);
  }

  final pageKey = page.apiValue;
  final shownInCycle =
      (state.cycleShownIds[pageKey] ?? const <String>[]).toSet();
  var pool = queue.where((popup) => !shownInCycle.contains(popup.id)).toList();
  var cycleReset = false;

  bool checkCoolingDown(MSXPopupResource candidate) {
    return isPopupCoolingDown(
      candidate,
      state,
      nowMs,
      serverTimeMs: serverTimeMs,
      referenceClientTimeMs: fetchedAtMs,
      globalNextAvailableTimeMs: globalNextAvailableTimeMs,
    );
  }

  if (pool.isEmpty) {
    // 当前页面本轮候选已全部展示完毕，开启新一轮
    cycleReset = true;
    pool = List<MSXPopupResource>.from(queue);
  } else if (checkCoolingDown(pool.first) && !checkCoolingDown(queue.first)) {
    // 若本轮剩余待展示首项仍在长周期单弹窗冷却中，但队列更高优先级的首项已结束冷却到达播放时间，
    // 则提前将 cycleReset 置为 true 并重置待选池为完整 queue（提交曝光时 recordPopupShown 会清空本页旧 shownInCycle 重新记轮次）；
    // 若重置后队首恰为上次刚展示过的 lastId，下方防背靠背规则仅在下一候选未冷却时才后移队首，若下一候选仍在冷却则保留队首直接展示。
    cycleReset = true;
    pool = List<MSXPopupResource>.from(queue);
  }

  // 若当前待选队首恰为本页上次刚展示过的弹窗（如新一轮重置或轮转集合被部分裁剪后），且下一候选未处于单弹窗冷却中，则后移一位防背靠背重复
  final lastId = state.lastShownPopupId[pageKey];
  if (pool.length > 1 &&
      lastId != null &&
      pool.first.id == lastId &&
      !checkCoolingDown(pool[1])) {
    final first = pool.removeAt(0);
    pool.add(first);
  }

  for (final candidate in pool) {
    // 排队不插队规则：轮到某弹窗但仍在单弹窗冷却期时，整条队列等待，禁止后续弹窗越位重播
    if (checkCoolingDown(candidate)) {
      return MSXPopupSelectionResult(popup: null, nextState: state);
    }

    // 全局频控拦截受控弹窗，但允许后续配置了「不受全局频控」的弹窗越过全局冷却展示
    if (!passesGlobalPopupFrequency(
      popup: candidate,
      state: state,
      nowMs: nowMs,
      globalFrequencyMinutes: globalFrequencyMinutes,
      globalCoolingDown: globalCoolingDown,
      globalNextAvailableTimeMs: globalNextAvailableTimeMs,
      serverTimeMs: serverTimeMs,
      referenceClientTimeMs: fetchedAtMs,
    )) {
      continue;
    }

    return MSXPopupSelectionResult(
      popup: candidate,
      nextState: state,
      cycleReset: cycleReset,
    );
  }

  return MSXPopupSelectionResult(popup: null, nextState: state);
}

/// 在弹窗满足真实曝光条件（300ms 可见或用户主动交互）后提交展示记录并生成新状态
MSXResourceDisplayState recordPopupShown({
  required MSXResourceDisplayState state,
  required MSXPopupResource popup,
  required MSXResourcePage page,
  required int nowMs,
  required bool cycleReset,
}) {
  final pageKey = page.apiValue;
  final currentPageCycle = cycleReset
      ? <String>[]
      : List<String>.from(state.cycleShownIds[pageKey] ?? const <String>[]);
  if (!currentPageCycle.contains(popup.id)) {
    currentPageCycle.add(popup.id);
  }

  final nextCycles = Map<String, List<String>>.from(state.cycleShownIds);
  nextCycles[pageKey] = currentPageCycle;

  final nextLastShownAt = Map<String, int>.from(state.popupLastShownAt);
  nextLastShownAt[popup.id] = nowMs;

  final nextShownOnce = popup.frequencyType == MSXPopupFrequencyType.oncePerUser
      ? (<String, bool>{...state.shownOnce, popup.id: true})
      : state.shownOnce;

  final nextLastPopupId = Map<String, String>.from(state.lastShownPopupId);
  nextLastPopupId[pageKey] = popup.id;

  return state.copyWith(
    lastGlobalPopupAt: popup.globalFrequency ? nowMs : state.lastGlobalPopupAt,
    popupLastShownAt: nextLastShownAt,
    shownOnce: nextShownOnce,
    cycleShownIds: nextCycles,
    lastShownPopupId: nextLastPopupId,
  );
}

/// 按当前页面最新在线弹窗列表裁剪该页面的轮转队列，避免已下架弹窗长期阻塞轮转重置；
/// 当列表为空（如异常降级或临时空响应）时保留原轮转进度，`shownOnce` 与 `floatingClosed` 永久保留不裁剪
MSXResourceDisplayState pruneDisplayStateForPage({
  required MSXResourceDisplayState state,
  required MSXResourcePage page,
  required Iterable<String> knownPagePopupIds,
}) {
  final pageKey = page.apiValue;
  final existingCycle = state.cycleShownIds[pageKey];
  if (existingCycle == null || existingCycle.isEmpty) {
    return state;
  }

  final allowed = knownPagePopupIds
      .map((id) => id.trim())
      .where((id) => id.isNotEmpty)
      .toSet();
  if (allowed.isEmpty) {
    return state;
  }
  final pruned = existingCycle.where(allowed.contains).toList(growable: false);
  if (pruned.length == existingCycle.length) {
    return state;
  }

  final nextCycles = Map<String, List<String>>.from(state.cycleShownIds);
  if (pruned.isEmpty) {
    nextCycles.remove(pageKey);
  } else {
    nextCycles[pageKey] = pruned;
  }
  return state.copyWith(cycleShownIds: nextCycles);
}

/// 标记悬浮球已被当前用户主动关闭，记录关闭时间戳以支持冷却结束后重新露出
MSXResourceDisplayState markFloatingClosed({
  required MSXResourceDisplayState state,
  required String floatingId,
  int? nowMs,
}) {
  final id = floatingId.trim();
  if (id.isEmpty) return state;
  final effectiveNow = nowMs ?? DateTime.now().millisecondsSinceEpoch;
  if (state.floatingClosedAt[id] == effectiveNow &&
      state.floatingClosed[id] == true) {
    return state;
  }
  return state.copyWith(
    floatingClosed: <String, bool>{
      ...state.floatingClosed,
      id: true,
    },
    floatingClosedAt: <String, int>{
      ...state.floatingClosedAt,
      id: effectiveNow,
    },
  );
}

/// 解析悬浮球关闭冷却时长：
/// 1. 显式 overrideMs（单测/注入）优先；
/// 2. 非商店包且 Debug/DevTool 时，`--dart-define=MSX_FLOATING_CLOSE_COOLDOWN_MS` 可覆盖；
/// 3. Debug 默认 10 分钟；其余场景固定正式 8 小时。
int resolveFloatingCloseCooldownMs({int? overrideMs}) {
  if (overrideMs != null && overrideMs > 0) return overrideMs;

  const definedMs = int.fromEnvironment(
    'MSX_FLOATING_CLOSE_COOLDOWN_MS',
    defaultValue: 0,
  );
  const enableDevTool =
      bool.fromEnvironment('ENABLE_DEVTOOL', defaultValue: false);
  const isStorePackage =
      String.fromEnvironment('MSX_PACKAGE_PURPOSE', defaultValue: '') ==
          'store';
  if (definedMs > 0 && (kDebugMode || enableDevTool) && !isStorePackage) {
    return definedMs;
  }

  if (kDebugMode) return kFloatingCloseCooldownDebugMs;
  return kFloatingCloseCooldownMs;
}

/// 判断悬浮球是否仍处于主动关闭后的冷却隐藏期：
/// 1. 若记录了关闭时间戳 floatingClosedAt，则在有效冷却时长内返回 true，结束后自动放行重现；
/// 2. 若仅存在旧版无时间戳的布尔标记 floatingClosed[id]=true，则兼容保持关闭；
/// 3. 设备时钟回拨（closedAt > nowMs）时自愈放行。
bool isFloatingClosedCoolingDown({
  required String floatingId,
  required MSXResourceDisplayState state,
  required int nowMs,
  int? cooldownMs,
}) {
  final closedAt = state.floatingClosedAt[floatingId];
  if (closedAt != null && closedAt > 0) {
    if (closedAt > nowMs) return false;
    final effectiveCooldownMs =
        resolveFloatingCloseCooldownMs(overrideMs: cooldownMs);
    return (nowMs - closedAt) < effectiveCooldownMs;
  }
  return state.floatingClosed[floatingId] == true;
}

/// 选出当前 Tab 要展示的唯一悬浮球：过滤页面/时间/用户/关闭冷却与无图标项后按 sort 升序取首项
MSXFloatingResource? selectFloatingForPage({
  required List<MSXFloatingResource> floatings,
  required MSXResourcePage page,
  required MSXResourceViewer viewer,
  required MSXResourceDisplayState state,
  required int nowMs,
  required bool isDark,
  required String? language,
  int? cooldownMs,
}) {
  final candidates = floatings.where((item) {
    if (item.id.isEmpty) return false;
    if (isFloatingClosedCoolingDown(
      floatingId: item.id,
      state: state,
      nowMs: nowMs,
      cooldownMs: cooldownMs,
    )) {
      return false;
    }
    if (!matchesResourcePage(item.pages, page)) return false;
    if (!matchesResourceSchedule(
      startTimeMs: item.startTimeMs,
      endTimeMs: item.endTimeMs,
      nowMs: nowMs,
    )) {
      return false;
    }
    if (!matchesResourceUser(
      requiresLogin: item.requiresLogin,
      targetUser: item.targetUser,
      userSubTypes: item.userSubTypes,
      viewer: viewer,
      nowMs: nowMs,
    )) {
      return false;
    }
    final iconUrl = resolveFloatingResourceIcon(
      item,
      isDark: isDark,
      language: language,
    );
    return iconUrl.isNotEmpty;
  }).toList()
    ..sort(
      (a, b) => compareResourceBySort(
        leftSort: a.sort,
        leftId: a.id,
        rightSort: b.sort,
        rightId: b.id,
      ),
    );

  return candidates.isEmpty ? null : candidates.first;
}
