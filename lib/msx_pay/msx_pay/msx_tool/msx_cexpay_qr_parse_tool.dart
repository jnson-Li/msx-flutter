import 'dart:convert';

class MSXPayQRParseTool {
  static const String MSX_PAY_QR_FLAG = 'jupay';
  static const String MSX_PAY_QR_GATEWAY_FLAG = 'gateway';

  static bool isMSXPayBusiness(String? qrCode) {
    if (qrCode == null) return false;
    if (qrCode.toLowerCase().contains(MSX_PAY_QR_FLAG) && !qrCode.toLowerCase().contains('http')) {
      return true;
    }
    return false;
  }

  static Map? isGatewayBusiness(String? qrCodeBase64) {
    if (qrCodeBase64 == null) return null;
    var qrCode = decodeIfBase64(qrCodeBase64);
    if (qrCodeBase64.contains(MSX_PAY_QR_FLAG) && qrCodeBase64.contains(MSX_PAY_QR_GATEWAY_FLAG)) {
      qrCode = qrCodeBase64;
    }
    final uri = Uri.parse(qrCode ?? '');
    final queryParams = uri.queryParameters; // 获取 query 参数 map
    if (queryParams.containsKey(MSX_PAY_QR_FLAG)) {
      return queryParams;
    }
    return null;
  }

  static bool isPayQR(String? qrCode) {
    if (qrCode == null) return false;
    return isMSXPayBusiness(qrCode) ||
        isGatewayBusiness(qrCode) != null;
  }
}

/// 判断是否为 Base64，并解码
String? decodeIfBase64(String input) {
  try {
    // 尝试 Base64 解码
    final decodedBytes = base64Decode(input);
    // 尝试将字节转为 UTF-8 字符串
    final decodedString = utf8.decode(decodedBytes);
    // 如果解码成功，返回结果
    return decodedString;
  } catch (e) {
    // 如果不是 Base64 或解码失败，返回 null
    return null;
  }
}
