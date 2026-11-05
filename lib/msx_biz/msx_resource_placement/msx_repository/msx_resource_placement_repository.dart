import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 资源位 GET 请求执行器签名（支持单测注入无网络假实现）
typedef MSXResourceGetExecutor = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
});

/// 资源位 POST JSON 请求执行器签名（支持单测注入无网络假实现）
typedef MSXResourcePostExecutor = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? data,
});

/// 站内资源位（弹窗 & 右下角悬浮球）数据仓库
/// 对接新平台 biz-app C 端契约，内置 5 分钟页面级 TTL 缓存、并发去重及单接口故障隔离
class MSXResourcePlacementRepository {
  static const String popupsPath = '/ex/app/public/resource-placement/popups';
  static const String floatingWindowsPath =
      '/ex/app/public/resource-placement/floating-windows';
  static const String popupRecordPath =
      '/ex/app/private/resource-placement/popups/record';

  /// 页面级资源缓存有效期：5 分钟
  static const int defaultCacheTtlMs = 5 * 60 * 1000;

  static final MSXResourcePlacementRepository instance =
      MSXResourcePlacementRepository();

  final MSXResourceGetExecutor _getExecutor;
  final MSXResourcePostExecutor _postExecutor;
  final int Function() _nowMs;
  final String? Function() _baseHostProvider;
  final int cacheTtlMs;

  final Map<MSXResourcePage, MSXResourceBundle> _cache =
      <MSXResourcePage, MSXResourceBundle>{};
  final Map<MSXResourcePage, Future<MSXResourceBundle>> _inFlight =
      <MSXResourcePage, Future<MSXResourceBundle>>{};

  /// 缓存代次号：登录态或语言切换触发 invalidateCache 时递增，防止在途旧请求回写覆盖新状态
  int _cacheEpoch = 0;

  MSXResourcePlacementRepository({
    MSXRequest? request,
    MSXResourceGetExecutor? getExecutor,
    MSXResourcePostExecutor? postExecutor,
    int Function()? nowMs,
    String? Function()? baseHostProvider,
    this.cacheTtlMs = defaultCacheTtlMs,
  })  : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
        _baseHostProvider =
            baseHostProvider ?? (() => (request ?? MSXRequest()).baseHost),
        _getExecutor = getExecutor ??
            (({
              required String path,
              Map<String, dynamic>? queryParameters,
            }) {
              final client = request ?? MSXRequest();
              return client.get(
                path: path,
                queryParameters: queryParameters,
                apiErrorHandler: (_) => true,
                showNetError: false,
              );
            }),
        _postExecutor = postExecutor ??
            (({
              required String path,
              Map<String, dynamic>? data,
            }) {
              final client = request ?? MSXRequest();
              return client.postJson(
                path: path,
                data: data,
                apiErrorHandler: (_) => true,
                showNetError: false,
              );
            });

  /// 拉取指定主 Tab 的弹窗与悬浮球资源组合：
  /// 1. 命中有效期内缓存直接返回；
  /// 2. 相同页面并发调用复用同一 in-flight Future；
  /// 3. 弹窗与悬浮球接口独立容错（一方失败不影响另一方展示），全败时回退历史缓存或空结果且不锁定失败缓存。
  Future<MSXResourceBundle> fetchPageResources(
    MSXResourcePage page, {
    bool forceRefresh = false,
  }) async {
    final now = _nowMs();
    final cached = _cache[page];
    if (!forceRefresh &&
        cached != null &&
        (now - cached.fetchedAtMs) < cacheTtlMs) {
      return cached;
    }

    if (!forceRefresh) {
      final running = _inFlight[page];
      if (running != null) {
        return running;
      }
    }

    final requestEpoch = _cacheEpoch;
    final future = _loadPageResourcesInternal(
      page: page,
      requestEpoch: requestEpoch,
      fallbackCache: cached,
    );
    _inFlight[page] = future;

    try {
      return await future;
    } finally {
      if (identical(_inFlight[page], future)) {
        _inFlight.remove(page);
      }
    }
  }

  Future<MSXResourceBundle> _loadPageResourcesInternal({
    required MSXResourcePage page,
    required int requestEpoch,
    required MSXResourceBundle? fallbackCache,
  }) async {
    final queryParams = <String, dynamic>{
      'platform': kResourcePlatformMobile,
      'page': page.apiValue,
    };

    bool popupsSucceeded = false;
    bool floatingsSucceeded = false;
    dynamic popupsPayload;
    dynamic floatingsPayload;

    // 并行请求弹窗与悬浮球公开列表，单路异常独立捕获并静默降级，禁止向宿主页面抛出错误 Toast
    await Future.wait<void>(<Future<void>>[
      () async {
        try {
          popupsPayload = await _getExecutor(
            path: popupsPath,
            queryParameters: queryParams,
          );
          popupsSucceeded = true;
        } catch (error) {
          logger.w(
            '[MSXResourcePlacementRepository] fetch popups failed '
            'page=${page.apiValue}, type=${error.runtimeType}',
          );
        }
      }(),
      () async {
        try {
          floatingsPayload = await _getExecutor(
            path: floatingWindowsPath,
            queryParameters: queryParams,
          );
          floatingsSucceeded = true;
        } catch (error) {
          logger.w(
            '[MSXResourcePlacementRepository] fetch floatings failed '
            'page=${page.apiValue}, type=${error.runtimeType}',
          );
        }
      }(),
    ]);

    if (!popupsSucceeded && !floatingsSucceeded) {
      return fallbackCache ?? MSXResourceBundle.empty(fetchedAtMs: _nowMs());
    }

    String? baseHost;
    try {
      baseHost = _baseHostProvider();
    } catch (error) {
      logger.w(
        '[MSXResourcePlacementRepository] resolve baseHost failed: '
        '${error.runtimeType}',
      );
    }

    final popups = popupsSucceeded
        ? normalizePopupList(popupsPayload, baseHost: baseHost)
        : (fallbackCache?.popups ?? const <MSXPopupResource>[]);
    final globalFreqMinutes = popupsSucceeded
        ? resolveGlobalFrequencyMinutes(popupsPayload)
        : (fallbackCache?.globalFrequencyMinutes ?? 0);
    final globalCoolingDown = popupsSucceeded
        ? resolveGlobalCoolingDown(popupsPayload)
        : (fallbackCache?.globalCoolingDown ?? false);
    final globalNextAvailableTimeMs = popupsSucceeded
        ? resolveGlobalNextAvailableTimeMs(popupsPayload)
        : fallbackCache?.globalNextAvailableTimeMs;
    final serverTimeMs = popupsSucceeded
        ? resolveResourceServerTimeMs(popupsPayload)
        : fallbackCache?.serverTimeMs;
    final floatings = floatingsSucceeded
        ? normalizeFloatingList(floatingsPayload, baseHost: baseHost)
        : (fallbackCache?.floatings ?? const <MSXFloatingResource>[]);
    // 弹窗接口失败回退 fallbackCache 时，必须保留旧缓存的 fetchedAtMs，
    // 防止 (fetchedAtMs - serverTimeMs) 时钟差被叠加缓存存活时长而导致 nextAvailableTimeMs 整体偏移
    final fetchedAtMs = popupsSucceeded
        ? _nowMs()
        : (fallbackCache?.fetchedAtMs ?? _nowMs());

    final bundle = MSXResourceBundle(
      popups: popups,
      floatings: floatings,
      globalFrequencyMinutes: globalFreqMinutes,
      globalCoolingDown: globalCoolingDown,
      globalNextAvailableTimeMs: globalNextAvailableTimeMs,
      serverTimeMs: serverTimeMs,
      fetchedAtMs: fetchedAtMs,
    );

    // 仅当请求发起时的缓存代次未过期、且至少一路请求成功时写入缓存；若单路失败则仅在两路均成功时写入完整 TTL
    if (requestEpoch == _cacheEpoch && popupsSucceeded && floatingsSucceeded) {
      _cache[page] = bundle;
    }

    return bundle;
  }

  /// 上报已登录用户的弹窗真实曝光记录（私有接口）：
  /// 未登录态或非正整数 popupId 严格拒绝调用，确保契约与鉴权边界安全
  Future<bool> reportPopupRecord(
    String popupId, {
    required bool isLoggedIn,
  }) async {
    if (!isLoggedIn) return false;
    final parsedId = int.tryParse(popupId.trim());
    if (parsedId == null || parsedId <= 0) {
      logger.w(
        '[MSXResourcePlacementRepository] skip popup record: invalid numeric id',
      );
      return false;
    }

    try {
      await _postExecutor(
        path: popupRecordPath,
        data: <String, dynamic>{'popupId': parsedId},
      );
      return true;
    } catch (error) {
      logger.w(
        '[MSXResourcePlacementRepository] reportPopupRecord failed '
        'popupId=$parsedId, type=${error.runtimeType}',
      );
      return false;
    }
  }

  /// 清理所有页面缓存与在途请求关联（在登录态变更、语言切换或测试重置时调用）
  void invalidateCache() {
    _cacheEpoch++;
    _cache.clear();
    _inFlight.clear();
  }
}
