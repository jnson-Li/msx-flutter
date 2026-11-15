import 'package:flutter/foundation.dart';
import 'dart:convert';

import 'package:dio/dio.dart';

import 'msx_web_game_domain_selector.dart';
import 'msx_web_game_config.dart';
import 'msx_web_game_device_info.dart';
import 'msx_web_game_models.dart';

/// 开放平台接口封装，对应 RN `openPlatformClient.ts` 与 `transferClient.ts`。
///
/// 开放平台与 App 主接口的域名、请求头都不同，因此使用独立的 Dio，不经过 `MSXRequest`，
/// 也不修改公共请求层。请求体里的 `session` 是调用方传入的当前登录 token，不写入日志。
class MSXOpenPlatformRepository {
  MSXOpenPlatformRepository({
    Dio? dio,
    Future<MSXOpenPlatformConfig> Function()? resolveConfig,
    Future<Map<String, String>> Function()? buildHeaders,
  })  : _dio = dio ?? _createDio(),
        _resolveConfig = resolveConfig ?? _defaultResolveConfig,
        _buildHeaders = buildHeaders ?? buildWebGameDeviceHeaders;

  final Dio _dio;
  final Future<MSXOpenPlatformConfig> Function() _resolveConfig;
  final Future<Map<String, String>> Function() _buildHeaders;

  static Dio _createDio() => Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        // 非 2xx 响应也要读出 message，由 [_request] 统一转换成业务错误。
        validateStatus: (_) => true,
        responseType: ResponseType.plain,
      ));

  /// 默认配置：按环境（正式环境含镜像测速）解析开放平台 base。
  static Future<MSXOpenPlatformConfig> _defaultResolveConfig() async {
    final apiBase = await MSXWebGameDomainSelector.shared.resolveApiBaseUrl();
    if (kDebugMode) debugPrint('[WebGame] 开放平台域名 $apiBase/open-api');
    return buildOpenPlatformConfig(apiBase);
  }

  /// 获取当前使用的开放平台配置（含镜像选择结果）。
  Future<MSXOpenPlatformConfig> get config => _resolveConfig();

  /// 发送请求并解析 JSON。
  /// 网络层失败抛出 statusCode 为 0 的 [MSXOpenPlatformError]；
  /// 非 2xx 响应抛出带服务端 message 的错误；响应不是 JSON 对象时 data 为 null。
  Future<Map<String, dynamic>?> _request({
    required String method,
    required String url,
    Map<String, dynamic>? body,
    required String networkErrorPrefix,
  }) async {
    final headers = await _buildHeaders();
    final Response<String> response;
    try {
      response = await _dio.request<String>(
        url,
        data: body == null ? null : jsonEncode(body),
        options: Options(
          method: method,
          headers: {
            ...headers,
            if (body != null) 'Content-Type': 'application/json',
            if (body == null) 'Accept': 'application/json',
          },
        ),
      );
    } on DioException catch (error) {
      throw MSXOpenPlatformError(
        0,
        '$networkErrorPrefix: ${error.message ?? error.type.name}',
      );
    }

    final data = _decodeJsonObject(response.data);
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      final message = data?['message'];
      throw MSXOpenPlatformError(
        status,
        message != null ? message.toString() : 'HTTP $status',
      );
    }
    return data;
  }

  /// 解析 JSON 对象，空响应、非 JSON 或非对象时返回 null。
  Map<String, dynamic>? _decodeJsonObject(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      // 与 RN `response.json().catch(() => null)` 一致：后续按"缺少字段"报错。
      return null;
    }
  }

  /// `GET {base}/apps/:appId` 获取应用详情。
  Future<MSXWebGameAppInfo> fetchAppDetail(String appId) async {
    final cfg = await _resolveConfig();
    final data = await _request(
      method: 'GET',
      url: '${cfg.baseUrl}${cfg.appDetailPath}/${Uri.encodeComponent(appId)}',
      networkErrorPrefix: '网络请求失败',
    );
    if (!isJsTruthy(data?['appId']) || !isJsTruthy(data?['name'])) {
      throw const MSXOpenPlatformError(500, '开放平台响应缺少 App 详情字段');
    }
    final extraInfo = data!['extraInfo'];
    return MSXWebGameAppInfo(
      appId: data['appId'].toString(),
      name: data['name'].toString(),
      iconUrl: data['iconUrl']?.toString(),
      description: data['description']?.toString(),
      extraInfo: extraInfo is Map ? Map<String, dynamic>.from(extraInfo) : null,
    );
  }

  /// `POST {base}/oauth/authorize` 换取授权码。
  Future<MSXAuthorizeResult> fetchAuthorizeCode({
    required String appId,
    required String session,
    String? redirectUri,
  }) async {
    final cfg = await _resolveConfig();
    final data = await _request(
      method: 'POST',
      url: '${cfg.baseUrl}${cfg.authorizePath}',
      body: {
        'appId': appId,
        'session': session,
        if (redirectUri != null && redirectUri.isNotEmpty)
          'redirectUri': redirectUri,
      },
      networkErrorPrefix: '网络请求失败',
    );
    if (!isJsTruthy(data?['code'])) {
      throw const MSXOpenPlatformError(500, '开放平台响应缺少 code 字段');
    }
    final autoLogin = data!['autoLogin'];
    return MSXAuthorizeResult(
      code: data['code'].toString(),
      autoLogin: autoLogin is bool ? autoLogin : null,
    );
  }

  Future<MSXPrivacyAgreementStatus> _postPrivacyAgreement({
    required String appId,
    required String session,
    required String action,
  }) async {
    final cfg = await _resolveConfig();
    final data = await _request(
      method: 'POST',
      url:
          '${cfg.baseUrl}${cfg.privacyAgreementPath}/${Uri.encodeComponent(appId)}'
          '/privacy-agreement/$action',
      body: {'session': session},
      networkErrorPrefix: '网络请求失败',
    );
    if (!isJsTruthy(data?['appId']) ||
        data!['enabled'] is! bool ||
        data['agreed'] is! bool) {
      throw const MSXOpenPlatformError(500, '开放平台响应缺少隐私协议状态字段');
    }
    return MSXPrivacyAgreementStatus(
      appId: data['appId'].toString(),
      enabled: data['enabled'] as bool,
      agreed: data['agreed'] as bool,
      title: data['title'] is String ? data['title'] as String : null,
      content: data['content'] is String ? data['content'] as String : null,
    );
  }

  /// 查询隐私协议状态。
  Future<MSXPrivacyAgreementStatus> fetchPrivacyAgreementStatus({
    required String appId,
    required String session,
  }) =>
      _postPrivacyAgreement(appId: appId, session: session, action: 'status');

  /// 同意隐私协议。
  Future<MSXPrivacyAgreementStatus> agreePrivacyAgreement({
    required String appId,
    required String session,
  }) =>
      _postPrivacyAgreement(appId: appId, session: session, action: 'agree');

  /// 资金划转预检。
  Future<MSXTransferPrecheck> fetchTransferPrecheck(
    MSXTransferRequest request, {
    required String session,
  }) async {
    final cfg = await _resolveConfig();
    final data = await _request(
      method: 'POST',
      url: '${cfg.baseUrl}${cfg.nativeTransferPrecheckPath}',
      body: _transferBody(request, session),
      networkErrorPrefix: '预检网络请求失败',
    );
    if (data?['coreBalance'] is! String || data!['canConfirm'] is! bool) {
      throw const MSXOpenPlatformError(500, '开放平台预检响应格式异常');
    }
    final blockReason = data['blockReason'];
    return MSXTransferPrecheck(
      coreBalance: data['coreBalance'] as String,
      securityVerification:
          MSXSecurityVerification.fromJson(data['securityVerification']),
      canConfirm: data['canConfirm'] as bool,
      blockReason: blockReason is String ? blockReason : null,
    );
  }

  /// 资金划转确认；需要 2FA 时传入 [verificationCode]。
  Future<MSXTransferResult> confirmTransfer(
    MSXTransferRequest request, {
    required String session,
    String? verificationCode,
  }) async {
    final cfg = await _resolveConfig();
    final data = await _request(
      method: 'POST',
      url: '${cfg.baseUrl}${cfg.nativeTransferConfirmPath}',
      body: {
        ..._transferBody(request, session),
        if (verificationCode != null && verificationCode.isNotEmpty) ...{
          'verificationType': 'totp_2fa',
          'verificationCode': verificationCode,
        },
      },
      networkErrorPrefix: '网络请求失败',
    );
    final complete = data != null &&
        const ['appId', 'openId', 'outOrderNo', 'amount', 'asset']
            .every((key) => isJsTruthy(data[key])) &&
        data['direction'] is num &&
        data['status'] is num;
    if (!complete) {
      throw const MSXOpenPlatformError(500, '开放平台响应缺少资金划转结果字段');
    }
    return _normalizeTransferResult(data);
  }

  Map<String, dynamic> _transferBody(
      MSXTransferRequest request, String session) {
    return {
      'type': request.type,
      'appId': request.appId,
      'openId': request.openId,
      'outOrderNo': request.outOrderNo,
      'amount': request.amount,
      'asset': request.asset,
      'session': session,
    };
  }

  MSXTransferResult _normalizeTransferResult(Map<String, dynamic> data) {
    final rawAuditStatus = data['auditStatus']?.toString() ?? '';
    const known = ['wait', 'pass', 'refuse', ''];
    final orderId = data['orderId'];
    return MSXTransferResult(
      appId: data['appId'].toString(),
      openId: data['openId'].toString(),
      outOrderNo: data['outOrderNo'].toString(),
      amount: data['amount'].toString(),
      asset: data['asset'].toString(),
      type: (data['direction'] as num) == 1 ? 'deposit' : 'withdraw',
      orderId: orderId?.toString(),
      status: (data['status'] as num).toInt(),
      coreOrderId: data['coreOrderId']?.toString(),
      failReason: data['failReason']?.toString(),
      auditStatus: known.contains(rawAuditStatus) ? rawAuditStatus : '',
    );
  }
}
