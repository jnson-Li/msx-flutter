import 'dart:io';
import 'dart:typed_data';

/// 图片格式
enum MSXImageMIMEType {
  jpg,
  jpeg,
  png,
  bmp,
  gif,
  webp;

  /// 判断文件是否是该格式
  bool isType(Uint8List bytes) {
    switch (this) {
      case MSXImageMIMEType.jpg:
      case MSXImageMIMEType.jpeg:
        // JPEG 文件以字节 0xFF 0xD8 开头，结尾以 0xFF 0xD9
        if (bytes.length >= 2) {
          return bytes[0] == 0xFF && bytes[1] == 0xD8;
        }
        break;
      case MSXImageMIMEType.png:
        // PNG 文件以字节 89 50 4E 47 0D 0A 1A 0A 开头
        if (bytes.length >= 8) {
          return bytes[0] == 0x89 &&
              bytes[1] == 0x50 &&
              bytes[2] == 0x4E &&
              bytes[3] == 0x47 &&
              bytes[4] == 0x0D &&
              bytes[5] == 0x0A &&
              bytes[6] == 0x1A &&
              bytes[7] == 0x0A;
        }
        break;
      case MSXImageMIMEType.bmp:
        // BMP 文件以 "BM" 开头
        if (bytes.length >= 2) {
          final header = String.fromCharCodes(bytes.sublist(0, 2));
          return header == 'BM';
        }
        break;
      case MSXImageMIMEType.gif:
        // GIF 文件以 "GIF8" 开头
        if (bytes.length >= 6) {
          final header = String.fromCharCodes(bytes.sublist(0, 6));
          return header.startsWith('GIF');
        }
        break;
      case MSXImageMIMEType.webp:
        // WebP 文件以 "RIFF" 开头，并且在字节 8 到 11 是 "WEBP"
        if (bytes.length >= 12) {
          final header = String.fromCharCodes(bytes.sublist(0, 4));
          final format = String.fromCharCodes(
            bytes.sublist(8, 12),
          );
          return header == 'RIFF' && format == 'WEBP';
        }
        break;
    }
    return false;
  }
}

extension MSXFileExtension on File {
  /// 判断文件是否是图片格式
  Future<bool> isValidFormats({required List<MSXImageMIMEType> types}) async {
    Uint8List bytes = await readAsBytes();
    for (final type in types) {
      if (type.isType(bytes)) {
        return true;
      }
    }
    return false;
  }

  /// 判断文件是否是图片格式
  Future<bool> isValidFormat({required MSXImageMIMEType type}) async {
    Uint8List bytes = await readAsBytes();
    return type.isType(bytes);
  }
}
