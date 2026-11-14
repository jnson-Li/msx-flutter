/// AI 量化等第三方 H5 应用（开放平台 WebGame）的数据模型。
///
/// 字段与 RN 项目 `src/views/web-game/sdk/types.ts` 保持一致，
/// H5 通过 JSBridge 传入的参数、开放平台接口的响应都按这里的结构解析。
library;

/// JS 语义的"真值"判断：null、空字符串、0、false 视为假。
///
/// RN 侧 `parseBridgeMessage` 用 `msg.payload?.appId` 这类写法判断必填字段，
/// 这里保持同样的判定，避免对 H5 传入的 0、空串等值做出不同处理。
bool isJsTruthy(Object? value) {
  if (value == null) return false;
  if (value is bool) return value;
  if (value is num) return value != 0 && !value.isNaN;
  if (value is String) return value.isNotEmpty;
  return true;
}

/// 开放平台接口错误，[statusCode] 为 0 表示网络层失败。
class MSXOpenPlatformError implements Exception {
  const MSXOpenPlatformError(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'MSXOpenPlatformError($statusCode): $message';
}

/// 开放平台接口配置，路径与 RN 的 `OpenPlatformConfig` 一致。
class MSXOpenPlatformConfig {
  const MSXOpenPlatformConfig({
    required this.baseUrl,
    this.authorizePath = '/oauth/authorize',
    this.appDetailPath = '/apps',
    this.privacyAgreementPath = '/apps',
    this.nativeTransferPrecheckPath = '/transfer/native/precheck',
    this.nativeTransferConfirmPath = '/transfer/native/confirm',
  });

  /// 含 `/open-api` 前缀的 base URL。
  final String baseUrl;
  final String authorizePath;
  final String appDetailPath;
  final String privacyAgreementPath;
  final String nativeTransferPrecheckPath;
  final String nativeTransferConfirmPath;
}

/// 开放平台应用详情。
class MSXWebGameAppInfo {
  const MSXWebGameAppInfo({
    required this.appId,
    required this.name,
    this.iconUrl,
    this.description,
    this.extraInfo,
    this.permissions = const [],
  });

  final String appId;
  final String name;
  final String? iconUrl;
  final String? description;
  final Map<String, dynamic>? extraInfo;

  /// OAuth 弹窗展示的权限说明，由页面层按当前语言补充。
  final List<String> permissions;

  MSXWebGameAppInfo copyWith({
    Map<String, dynamic>? extraInfo,
    List<String>? permissions,
  }) {
    return MSXWebGameAppInfo(
      appId: appId,
      name: name,
      iconUrl: iconUrl,
      description: description,
      extraInfo: extraInfo ?? this.extraInfo,
      permissions: permissions ?? this.permissions,
    );
  }

  /// `extraInfo.displayName`，不是非空字符串时返回 null。
  String? get displayName {
    final value = extraInfo?['displayName'];
    return value is String && value.isNotEmpty ? value : null;
  }
}

/// H5 发起的 OAuth 授权请求。
class MSXOAuthRequest {
  const MSXOAuthRequest({required this.appId, this.redirectUri});

  final String appId;
  final String? redirectUri;
}

/// H5 发起的资金划转请求，[type] 为 `deposit` 或 `withdraw`。
class MSXTransferRequest {
  const MSXTransferRequest({
    required this.type,
    required this.appId,
    required this.openId,
    required this.outOrderNo,
    required this.amount,
    required this.asset,
  });

  final String type;
  final String appId;
  final String openId;
  final String outOrderNo;
  final String amount;
  final String asset;

  bool get isDeposit => type == 'deposit';

  /// 防重键：1 秒内相同的 type/appId/openId/amount/asset 视为重复请求。
  String get debounceKey => [type, appId, openId, amount, asset].join(':');
}

/// 资金划转结果，`status`：0 处理中、1 成功、2 失败。
class MSXTransferResult {
  const MSXTransferResult({
    required this.appId,
    required this.openId,
    required this.outOrderNo,
    required this.amount,
    required this.asset,
    required this.type,
    required this.status,
    this.orderId,
    this.coreOrderId,
    this.failReason,
    this.auditStatus = '',
  });

  final String appId;
  final String openId;
  final String outOrderNo;
  final String amount;
  final String asset;
  final String type;
  final int status;
  final String? orderId;
  final String? coreOrderId;
  final String? failReason;

  /// `wait` / `pass` / `refuse` / 空串（不适用）。
  final String auditStatus;

  /// 回传给 H5 的 JSON：与 RN 的 `JSON.stringify` 一致，
  /// `orderId` 缺失时省略，`coreOrderId`、`failReason` 为 null 时保留 null。
  Map<String, dynamic> toJson() => {
        'appId': appId,
        'openId': openId,
        'outOrderNo': outOrderNo,
        'amount': amount,
        'asset': asset,
        'type': type,
        if (orderId != null) 'orderId': orderId,
        'status': status,
        'coreOrderId': coreOrderId,
        'failReason': failReason,
        'auditStatus': auditStatus,
      };
}

/// 预检返回的安全验证信息。
class MSXSecurityVerification {
  const MSXSecurityVerification({
    this.required = false,
    this.verificationType = '',
    this.safeWindowBlocked = false,
    this.blockedReason = '',
  });

  final bool required;
  final String verificationType;
  final bool safeWindowBlocked;
  final String blockedReason;

  factory MSXSecurityVerification.fromJson(Object? json) {
    if (json is! Map) return const MSXSecurityVerification();
    return MSXSecurityVerification(
      required: json['required'] == true,
      verificationType: json['verificationType']?.toString() ?? '',
      safeWindowBlocked: json['safeWindowBlocked'] == true,
      blockedReason: json['blockedReason']?.toString() ?? '',
    );
  }
}

/// 资金划转预检结果。
class MSXTransferPrecheck {
  const MSXTransferPrecheck({
    required this.coreBalance,
    required this.securityVerification,
    required this.canConfirm,
    this.blockReason,
  });

  final String coreBalance;
  final MSXSecurityVerification securityVerification;
  final bool canConfirm;
  final String? blockReason;

  /// 提现不走预检接口，直接视为可确认。
  const MSXTransferPrecheck.skipped()
      : coreBalance = '',
        securityVerification = const MSXSecurityVerification(),
        canConfirm = true,
        blockReason = null;
}

/// 划转弹窗展示信息，由页面层按应用名称和语言生成。
class MSXTransferDisplayInfo {
  const MSXTransferDisplayInfo({
    required this.title,
    required this.subtitle,
    required this.confirmText,
    this.cancelText,
    this.riskTips = const [],
  });

  final String title;
  final String subtitle;
  final String confirmText;
  final String? cancelText;
  final List<String> riskTips;
}

/// 隐私协议状态。
class MSXPrivacyAgreementStatus {
  const MSXPrivacyAgreementStatus({
    required this.appId,
    required this.enabled,
    required this.agreed,
    this.title,
    this.content,
  });

  final String appId;
  final bool enabled;
  final bool agreed;
  final String? title;
  final String? content;
}

/// OAuth 授权成功响应。
class MSXAuthorizeResult {
  const MSXAuthorizeResult({required this.code, this.autoLogin});

  final String code;
  final bool? autoLogin;
}

/// H5 通过 JSBridge 发给原生的消息。
abstract class MSXBridgeMessage {
  const MSXBridgeMessage();
}

class MSXOAuthBridgeMessage extends MSXBridgeMessage {
  const MSXOAuthBridgeMessage(this.request);

  final MSXOAuthRequest request;
}

class MSXTransferBridgeMessage extends MSXBridgeMessage {
  const MSXTransferBridgeMessage(this.request);

  final MSXTransferRequest request;
}
