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

/// 判断单弹窗频控是否已永久耗尽（仅 oncePerUser 且已真实曝光过）
bool isPopupFrequencyExhausted(
  MSXPopupResource popup,
  MSXResourceDisplayState state,
) {
  return popup.frequencyType == MSXPopupFrequencyType.oncePerUser &&
      state.shownOnce[popup.id] == true;
}

/// 判断单弹窗是否处于间隔冷却期；当本地记录时间晚于当前时间（设备时钟回拨）时视为不可信并放行自愈
bool isPopupCoolingDown(
  MSXPopupResource popup,
  MSXResourceDisplayState state,
  int nowMs,
) {
  if (popup.frequencyType != MSXPopupFrequencyType.everyNMinutes) {
    return false;
  }
  final lastShown = state.popupLastShownAt[popup.id];
  if (lastShown == null || lastShown <= 0) return false;
  if (lastShown > nowMs) return false;

  final intervalMinutes = popup.frequencyMinutes > 0
      ? popup.frequencyMinutes
      : _kDefaultIntervalMinutes;
  return (nowMs - lastShown) < intervalMinutes * _kMinuteMs;
}

/// 判断弹窗是否通过全局频控：未勾选全局频控（globalFrequency=false）的弹窗显式豁免此限制
bool passesGlobalPopupFrequency({
  required MSXPopupResource popup,
  required MSXResourceDisplayState state,
  required int nowMs,
  required int globalFrequencyMinutes,
}) {
  if (!popup.globalFrequency) return true;
  if (globalFrequencyMinutes <= 0) return true;
  final lastGlobal = state.lastGlobalPopupAt;
  if (lastGlobal == null || lastGlobal <= 0) return true;
  if (lastGlobal > nowMs) return true;
  return (nowMs - lastGlobal) >= globalFrequencyMinutes * _kMinuteMs;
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
}) {
  final queue = popups.where((popup) {
    if (popup.id.isEmpty) return false;
    if (!matchesResourcePage(popup.pages, page)) return false;
    if (!matchesResourceSchedule(
      startTimeMs: popup.startTimeMs,
      endTimeMs: popup.endTimeMs,
      nowMs: nowMs,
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
    if (isPopupFrequencyExhausted(popup, state)) return false;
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

  if (pool.isEmpty) {
    // 当前页面本轮候选已全部展示完毕，开启新一轮；若首项恰为上次刚展示过的弹窗则后移一位防背靠背重复
    cycleReset = true;
    pool = List<MSXPopupResource>.from(queue);
    final lastId = state.lastShownPopupId[pageKey];
    if (pool.length > 1 && lastId != null && pool.first.id == lastId) {
      final first = pool.removeAt(0);
      pool.add(first);
    }
  }

  for (final candidate in pool) {
    // 排队不插队规则：轮到某弹窗但仍在单弹窗冷却期时，整条队列等待，禁止后续弹窗越位重播
    if (isPopupCoolingDown(candidate, state, nowMs)) {
      return MSXPopupSelectionResult(popup: null, nextState: state);
    }

    // 全局频控拦截受控弹窗，但允许后续配置了「不受全局频控」的弹窗越过全局冷却展示
    if (!passesGlobalPopupFrequency(
      popup: candidate,
      state: state,
      nowMs: nowMs,
      globalFrequencyMinutes: globalFrequencyMinutes,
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
/// `shownOnce` 与 `floatingClosed` 属于用户级永久状态，严格保留不裁剪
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

  final allowed = knownPagePopupIds.toSet();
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

/// 标记悬浮球已被当前用户主动关闭，记录关闭时间戳以支持 8 小时后重新露出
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

/// 判断悬浮球是否仍处于主动关闭后的 8 小时冷却隐藏期：
/// 1. 若记录了关闭时间戳 floatingClosedAt，则在 8 小时（kFloatingCloseCooldownMs）内返回 true，满 8 小时后自动放行重现；
/// 2. 若仅存在旧版无时间戳的布尔标记 floatingClosed[id]=true，则兼容保持关闭；
/// 3. 设备时钟回拨（closedAt > nowMs）时自愈放行。
bool isFloatingClosedCoolingDown({
  required String floatingId,
  required MSXResourceDisplayState state,
  required int nowMs,
}) {
  final closedAt = state.floatingClosedAt[floatingId];
  if (closedAt != null && closedAt > 0) {
    if (closedAt > nowMs) return false;
    return (nowMs - closedAt) < kFloatingCloseCooldownMs;
  }
  return state.floatingClosed[floatingId] == true;
}

/// 选出当前 Tab 要展示的唯一悬浮球：过滤页面/时间/用户/8小时关闭冷却与无图标项后按 sort 升序取首项
MSXFloatingResource? selectFloatingForPage({
  required List<MSXFloatingResource> floatings,
  required MSXResourcePage page,
  required MSXResourceViewer viewer,
  required MSXResourceDisplayState state,
  required int nowMs,
  required bool isDark,
  required String? language,
}) {
  final candidates = floatings.where((item) {
    if (item.id.isEmpty) return false;
    if (isFloatingClosedCoolingDown(
      floatingId: item.id,
      state: state,
      nowMs: nowMs,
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
