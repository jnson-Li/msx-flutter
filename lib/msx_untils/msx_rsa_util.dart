import 'dart:convert';
import 'package:pointycastle/asn1.dart';
import 'package:pointycastle/export.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_untils/msx_base64_util.dart';

class MSXRSAUtils {
  /// 将 Base64 编码的 PKCS#8 私钥字符串转换为 PrivateKey
  static RSAPrivateKey getPrivateKey(String privateKeyBase64) {
    try {
      // 解码 Base64
      final decodedKey = MSXBase64Util.decode(privateKeyBase64);

      if (decodedKey.isEmpty) {
        throw Exception('解码后的密钥为空');
      }

      final parser = ASN1Parser(decodedKey);
      final sequence = parser.nextObject() as ASN1Sequence;

      ASN1Sequence rsaSequence;


      if (sequence.elements != null && sequence.elements!.length >= 3) {

        final octetString = sequence.elements![2];
        if (octetString is ASN1OctetString && octetString.octets != null) {

          final innerParser = ASN1Parser(octetString.octets!);
          rsaSequence = innerParser.nextObject() as ASN1Sequence;
        } else {

          rsaSequence = sequence;
        }
      } else {

        rsaSequence = sequence;
      }

      if (rsaSequence.elements == null || rsaSequence.elements!.length < 6) {
        throw Exception('无效的 RSA 私钥格式');
      }

      final elements = rsaSequence.elements!;


      int offset = 0;
      if (elements[0] is ASN1Integer) {
        final version = (elements[0] as ASN1Integer).integer;
        if (version == BigInt.zero || version == BigInt.one) {
          offset = 1;
        }
      }

      final modulus = _getInteger(elements[offset], 'modulus');
      final publicExponent = _getInteger(elements[offset + 1], 'publicExponent');
      final privateExponent = _getInteger(elements[offset + 2], 'privateExponent');
      final p = _getInteger(elements[offset + 3], 'p');
      final q = _getInteger(elements[offset + 4], 'q');

      return RSAPrivateKey(modulus, privateExponent, p, q);

    } catch (e, stack) {
      rethrow;
    }
  }


  static BigInt _getInteger(ASN1Object obj, String name) {
    if (obj is! ASN1Integer) {
      throw Exception('$name 不是 ASN1Integer');
    }
    return obj.integer!;
  }



  static String sign(String data, RSAPrivateKey privateKey) {
    try {

      // 使用工厂方法创建签名器
      final signer = Signer('SHA-1/RSA');

      signer.init(true, PrivateKeyParameter<RSAPrivateKey>(privateKey));

      final dataBytes = utf8.encode(data);

      final signature = signer.generateSignature(dataBytes) as RSASignature;

      return MSXBase64Util.encode(signature.bytes);
    } catch (e, stack) {
      rethrow;
    }
  }


  static String encrypt(String value, String key) {
    try {
      final privateKey = getPrivateKey(key);

      return sign(value, privateKey);
    } catch (e) {
      throw Exception('加密异常: $e');
    }
  }
}