import 'dart:convert';
import 'dart:typed_data';

import 'package:msx/msx_common/msx_common_export.dart';
///原生的自定义的Base64Util方法
class MSXBase64Util {
  static final List<String> _base64EncodeChars = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
    'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm',
    'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z',
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '+', '/'
  ];

  static final List<int> _base64DecodeChars = [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 62, -1, -1, -1, 63,
    52, 53, 54, 55, 56, 57, 58, 59, 60, 61, -1, -1, -1, -1, -1, -1,
    -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
    17, 18, 19, 20, 21, 22, 23, 24, 25, -1, -1, -1, -1, -1, -1, 26,
    27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42,
    43, 44, 45, 46, 47, 48, 49, 50, 51, -1, -1, -1, -1, -1
  ];

  static String encode(List<int> data) {
    final sb = StringBuffer();
    final len = data.length;
    var i = 0;

    while (i < len) {
      var b1 = data[i++] & 0xff;
      if (i == len) {
        sb.write(_base64EncodeChars[b1 >> 2]);
        sb.write(_base64EncodeChars[(b1 & 0x3) << 4]);
        sb.write("==");
        break;
      }

      var b2 = data[i++] & 0xff;
      if (i == len) {
        sb.write(_base64EncodeChars[b1 >> 2]);
        sb.write(_base64EncodeChars[((b1 & 0x03) << 4) | ((b2 & 0xf0) >> 4)]);
        sb.write(_base64EncodeChars[(b2 & 0x0f) << 2]);
        sb.write("=");
        break;
      }

      var b3 = data[i++] & 0xff;
      sb.write(_base64EncodeChars[b1 >> 2]);
      sb.write(_base64EncodeChars[((b1 & 0x03) << 4) | ((b2 & 0xf0) >> 4)]);
      sb.write(_base64EncodeChars[((b2 & 0x0f) << 2) | ((b3 & 0xc0) >> 6)]);
      sb.write(_base64EncodeChars[b3 & 0x3f]);
    }

    return sb.toString();
  }

  static Uint8List decode(String str) {
    try {
      return _decodePrivate(str);
    } catch (e) {
      return Uint8List(0);
    }
  }

  static Uint8List _decodePrivate(String str) {
    final result = <int>[];
    final data = latin1.encode(str);
    final len = data.length;
    var i = 0;

    while (i < len) {
      int b1;
      do {
        b1 = _base64DecodeChars[data[i++]];
      } while (i < len && b1 == -1);
      if (b1 == -1) break;

      int b2;
      do {
        b2 = _base64DecodeChars[data[i++]];
      } while (i < len && b2 == -1);
      if (b2 == -1) break;

      result.add((b1 << 2) | ((b2 & 0x30) >> 4));

      int b3;
      do {
        b3 = data[i++];
        if (b3 == 61) {
          return Uint8List.fromList(result);
        }
        b3 = _base64DecodeChars[b3];
      } while (i < len && b3 == -1);
      if (b3 == -1) break;

      result.add(((b2 & 0x0f) << 4) | ((b3 & 0x3c) >> 2));

      int b4;
      do {
        b4 = data[i++];
        if (b4 == 61) {
          return Uint8List.fromList(result);
        }
        b4 = _base64DecodeChars[b4];
      } while (i < len && b4 == -1);
      if (b4 == -1) break;

      result.add(((b3 & 0x03) << 6) | b4);
    }

    return Uint8List.fromList(result);
  }
}