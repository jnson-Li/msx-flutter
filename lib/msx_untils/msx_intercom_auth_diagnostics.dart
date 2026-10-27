import 'dart:convert';

/// 只生成枚举和布尔诊断，不返回 Token、完整 JWT payload 或任何身份原文。
class MSXIntercomAuthDiagnostics {
  static String normalize(String token) => token
      .trim()
      .replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '')
      .trim();

  static String inspect(String token, String? userId, {DateTime? now}) {
    final parts = normalize(token).split('.');
    if (parts.length != 3) return 'credential=hmac';
    try {
      final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (payload is! Map) return 'credential=jwt payload=invalid';
      final id = payload['user_id'];
      final expiry = payload['exp'];
      final expired = expiry is num &&
          expiry <= (now ?? DateTime.now()).millisecondsSinceEpoch / 1000;
      return 'credential=jwt id_present=${id != null} id_matches=${id != null && id.toString() == userId} expiry_present=${expiry is num} expired=$expired';
    } catch (error) {
      // 非法内容只标记格式，不输出解析异常中可能包含的凭据片段。
      return 'credential=jwt payload=invalid';
    }
  }

  /// 对比实际提交的昵称与 JWT 中的 name，只记录存在性和一致性，不验证签名。
  static String inspectProfile(String? token, String? name) {
    final details = 'name_present=${name?.trim().isNotEmpty == true}';
    final parts = normalize(token ?? '').split('.');
    if (parts.length != 3) return '$details jwt_name_present=false';
    try {
      final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (payload is! Map) return '$details jwt_payload_invalid=true';
      final signedName = payload['name'];
      final present = signedName is String && signedName.trim().isNotEmpty;
      return '$details jwt_name_present=$present '
          'jwt_name_matches=${present && signedName == name}';
    } catch (error) {
      // 无效 JWT 只标记解析失败，避免异常原文泄露凭据。
      return '$details jwt_payload_invalid=true';
    }
  }

  static String reason(String message) {
    final text = message.toLowerCase();
    if (text.contains('mismatch')) return 'identity_mismatch';
    if (text.contains('expir')) return 'credential_expired';
    if (text.contains('signature') || text.contains('secret')) {
      return 'signature_or_secret';
    }
    if (text.contains('api key') ||
        text.contains('workspace') ||
        text.contains('app id')) {
      return 'workspace_configuration';
    }
    if (text.contains('jwt') ||
        text.contains('hmac') ||
        text.contains('unauthor')) {
      return 'credential_rejected';
    }
    return 'sdk_rejected';
  }
}
