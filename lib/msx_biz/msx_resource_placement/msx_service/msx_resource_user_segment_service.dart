import 'package:flutter/foundation.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_display_store.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// 用户人群细分状态懒加载服务：
/// 仅在当前页面候选资源确实配置了 XCard 定向或未入金（no_deposit）子标签时才按需查询并做会话级缓存；
/// 未登录态绝不请求私有接口，查询异常时返回 null（交由筛选层按「未知放行」处理）。
class MSXResourceUserSegmentService {
  static const String _xcardListPath = '/api/xcard/card/list';
  static const String _depositHistoryPath = '/ex/spot/wallet/deposit/history';

  static final MSXResourceUserSegmentService instance =
      MSXResourceUserSegmentService();

  final bool Function() _isLoginProvider;
  final MSXUserInfoModel? Function() _userInfoProvider;
  final Future<bool?> Function() _xcardChecker;
  final Future<bool?> Function() _depositChecker;

  String? _cachedScopeKey;
  bool? _cachedHasXcard;
  bool? _cachedHasDeposit;
  Future<bool?>? _inFlightXcard;
  Future<bool?>? _inFlightDeposit;
  int _sessionEpoch = 0;

  MSXResourceUserSegmentService({
    bool Function()? isLoginProvider,
    MSXUserInfoModel? Function()? userInfoProvider,
    Future<bool?> Function()? xcardChecker,
    Future<bool?> Function()? depositChecker,
    MSXRequest? request,
  })  : _isLoginProvider =
            isLoginProvider ?? (() => MSXUserInfoManager().isLogin()),
        _userInfoProvider =
            userInfoProvider ?? (() => MSXUserInfoManager().getUserInfo()),
        _xcardChecker = xcardChecker ?? (() => _defaultFetchHasXcard(request)),
        _depositChecker =
            depositChecker ?? (() => _defaultFetchHasDeposit(request));

  /// 获取当前用户隔离作用域 Key
  String resolveCurrentScopeKey() {
    final loggedIn = _safeIsLoggedIn();
    if (!loggedIn) {
      return buildResourceUserScopeKey(isLoggedIn: false);
    }
    final user = _safeGetUserInfo();
    return buildResourceUserScopeKey(
      isLoggedIn: true,
      userId: user?.userId,
      userIdStr: user?.userIdStr,
      email: user?.email,
    );
  }

  /// 构建当前用户的资源位画像：
  /// 1. 无定向资源时零额外网络开销；存在定向资源时并发懒加载所需分群状态；
  /// 2. 当 refreshMutableSegments=true（如用户从认证/入金/开卡子页面返回主 Tab）时，
  ///    若此前缓存为“未入金(hasDeposit=false)”或“非XCard(hasXcard=false)”，自动失效重查，
  ///    确保用户完成 KYC、入金或开卡后重新进入页面立即更新展示范围（对应用例 #78）。
  Future<MSXResourceViewer> resolveViewerForBundle(
    MSXResourceBundle bundle, {
    bool refreshMutableSegments = false,
  }) async {
    final loggedIn = _safeIsLoggedIn();
    if (!loggedIn) {
      clearSessionCache();
      return MSXResourceViewer.guest;
    }

    final scopeKey = resolveCurrentScopeKey();
    if (_cachedScopeKey != scopeKey) {
      _resetForScope(scopeKey);
    } else if (refreshMutableSegments) {
      if (_cachedHasDeposit == false) {
        _cachedHasDeposit = null;
      }
      if (_cachedHasXcard == false) {
        _cachedHasXcard = null;
      }
    }

    final user = _safeGetUserInfo();
    final kycVerified = _resolveKycVerified(user);
    final registeredAtMs = parseResourceTimestamp(user?.regTime);

    final needsXcard = bundle.popups.any(
          (p) => p.targetUser != MSXResourceTargetUser.all,
        ) ||
        bundle.floatings.any(
          (f) => f.targetUser != MSXResourceTargetUser.all,
        );

    final needsDeposit = bundle.popups.any(
          (p) => p.userSubTypes.contains(MSXResourceUserSubType.noDeposit),
        ) ||
        bundle.floatings.any(
          (f) => f.userSubTypes.contains(MSXResourceUserSubType.noDeposit),
        );

    bool? hasXcard = _cachedHasXcard;
    bool? hasDeposit = _cachedHasDeposit;

    final tasks = <Future<void>>[];
    final epoch = _sessionEpoch;

    if (needsXcard && hasXcard == null) {
      tasks.add(() async {
        final resolved = await _resolveHasXcardOnce(epoch, scopeKey);
        hasXcard = resolved;
      }());
    }

    if (needsDeposit && hasDeposit == null) {
      tasks.add(() async {
        final resolved = await _resolveHasDepositOnce(epoch, scopeKey);
        hasDeposit = resolved;
      }());
    }

    if (tasks.isNotEmpty) {
      await Future.wait<void>(tasks);
    }

    return MSXResourceViewer(
      isLoggedIn: true,
      hasXcard: hasXcard,
      kycVerified: kycVerified,
      hasDeposit: hasDeposit,
      registeredAtMs: registeredAtMs,
    );
  }

  Future<bool?> _resolveHasXcardOnce(int epoch, String scopeKey) async {
    if (_cachedHasXcard != null && _cachedScopeKey == scopeKey) {
      return _cachedHasXcard;
    }
    final existing = _inFlightXcard;
    if (existing != null) return existing;

    final future = () async {
      try {
        final result = await _xcardChecker();
        if (epoch == _sessionEpoch && _cachedScopeKey == scopeKey) {
          _cachedHasXcard = result;
        }
        return result;
      } catch (error) {
        logger.w(
          '[MSXResourceUserSegmentService] xcard segment check failed: '
          '${error.runtimeType}',
        );
        return null;
      }
    }();

    _inFlightXcard = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightXcard, future)) {
        _inFlightXcard = null;
      }
    }
  }

  Future<bool?> _resolveHasDepositOnce(int epoch, String scopeKey) async {
    if (_cachedHasDeposit != null && _cachedScopeKey == scopeKey) {
      return _cachedHasDeposit;
    }
    final existing = _inFlightDeposit;
    if (existing != null) return existing;

    final future = () async {
      try {
        final result = await _depositChecker();
        if (epoch == _sessionEpoch && _cachedScopeKey == scopeKey) {
          _cachedHasDeposit = result;
        }
        return result;
      } catch (error) {
        logger.w(
          '[MSXResourceUserSegmentService] deposit segment check failed: '
          '${error.runtimeType}',
        );
        return null;
      }
    }();

    _inFlightDeposit = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightDeposit, future)) {
        _inFlightDeposit = null;
      }
    }
  }

  /// 退出登录或账号切换时清理会话级人群状态缓存
  void clearSessionCache() {
    _sessionEpoch++;
    _cachedScopeKey = null;
    _cachedHasXcard = null;
    _cachedHasDeposit = null;
    _inFlightXcard = null;
    _inFlightDeposit = null;
  }

  void _resetForScope(String newScopeKey) {
    _sessionEpoch++;
    _cachedScopeKey = newScopeKey;
    _cachedHasXcard = null;
    _cachedHasDeposit = null;
    _inFlightXcard = null;
    _inFlightDeposit = null;
  }

  bool _safeIsLoggedIn() {
    try {
      return _isLoginProvider();
    } catch (error) {
      logger.w(
        '[MSXResourceUserSegmentService] read login status failed: '
        '${error.runtimeType}',
      );
      return false;
    }
  }

  MSXUserInfoModel? _safeGetUserInfo() {
    try {
      return _userInfoProvider();
    } catch (error) {
      logger.w(
        '[MSXResourceUserSegmentService] read user info failed: '
        '${error.runtimeType}',
      );
      return null;
    }
  }

  static bool? _resolveKycVerified(MSXUserInfoModel? user) {
    if (user == null) return null;
    if (user.authLevel == null &&
        user.initialAuth == null &&
        user.realAuth == null) {
      return null;
    }
    return (user.authLevel ?? 0) >= 2 ||
        user.initialAuth == 2 ||
        user.realAuth == 2;
  }

  static Future<bool?> _defaultFetchHasXcard(MSXRequest? request) async {
    try {
      final client = request ?? MSXRequest();
      final response = await client.post(
        path: _xcardListPath,
        data: const <String, dynamic>{},
        apiErrorHandler: (_) => true,
        showNetError: false,
      );
      return parseCollectionHasRecords(response);
    } catch (error) {
      logger.w(
        '[MSXResourceUserSegmentService] fetch xcard list failed: '
        '${error.runtimeType}',
      );
      return null;
    }
  }

  static Future<bool?> _defaultFetchHasDeposit(MSXRequest? request) async {
    try {
      final client = request ?? MSXRequest();
      final response = await client.get(
        path: _depositHistoryPath,
        queryParameters: const <String, dynamic>{
          'page': 1,
          'size': '1',
          'currency': '',
          'status': '',
          'type': '',
          'startTime': '',
          'endTime': '',
        },
        apiErrorHandler: (_) => true,
        showNetError: false,
      );
      return parseCollectionHasRecords(response);
    } catch (error) {
      logger.w(
        '[MSXResourceUserSegmentService] fetch deposit history failed: '
        '${error.runtimeType}',
      );
      return null;
    }
  }

  /// 解析通用列表/分页响应是否包含至少 1 条记录，无法识别结构时返回 null 交由上层放行
  @visibleForTesting
  static bool? parseCollectionHasRecords(dynamic payload) {
    if (payload == null) return null;
    if (payload is List) return payload.isNotEmpty;
    if (payload is Map) {
      for (final totalKey in const <String>['total', 'totalCount', 'count']) {
        final rawCount = payload[totalKey];
        if (rawCount is num) return rawCount > 0;
        if (rawCount is String) {
          final parsed = int.tryParse(rawCount.trim());
          if (parsed != null) return parsed > 0;
        }
      }
      for (final listKey in const <String>[
        'list',
        'records',
        'items',
        'rows',
        'cards',
        'data',
      ]) {
        final candidate = payload[listKey];
        if (candidate is List) return candidate.isNotEmpty;
      }
    }
    return null;
  }
}
