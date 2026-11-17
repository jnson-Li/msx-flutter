import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// shareV2 分享类型
enum MSXWebShareType {
  text,
  image,
}

/// 支持的图片真实格式
enum MSXImageFormat {
  png,
  jpeg,
}

/// 解析并校验后的 shareV2 请求参数
class MSXWebSharePayload {
  final MSXWebShareType type;

  /// H5 传入的原始 content；若为 null 或 trim 后为空，表示需使用本地化默认宣传语
  final String? rawContent;

  /// 原始 URL，原样透传
  final String url;

  /// 仅 image 类型有值：原始已校验的图片文件字节
  final Uint8List? imageBytes;

  /// 仅 image 类型有值：真实图片格式
  final MSXImageFormat? imageFormat;

  /// 仅 image 类型有值：宽（像素）
  final int? imageWidth;

  /// 仅 image 类型有值：高（像素）
  final int? imageHeight;

  const MSXWebSharePayload({
    required this.type,
    required this.rawContent,
    required this.url,
    this.imageBytes,
    this.imageFormat,
    this.imageWidth,
    this.imageHeight,
  });

  /// 获取本次分享的正文：若传入正文非空则使用原文，否则使用 [defaultSlogan]
  String resolveContent(String defaultSlogan) {
    if (rawContent != null && rawContent!.trim().isNotEmpty) {
      return rawContent!;
    }
    return defaultSlogan;
  }
}

/// 图片尺寸与格式描述
class MSXImageMetadata {
  final MSXImageFormat format;
  final int width;
  final int height;

  const MSXImageMetadata({
    required this.format,
    required this.width,
    required this.height,
  });
}

/// 校验成功的图片数据
class MSXValidatedImage {
  final Uint8List bytes;
  final MSXImageMetadata metadata;

  const MSXValidatedImage({
    required this.bytes,
    required this.metadata,
  });
}

/// 参数解析校验工具
class MSXWebShareValidator {
  static const int maxRawImageBase64Length =
      12582912; // 12 MiB UTF-16 code units
  static const int maxDecodedImageFileBytes = 8388608; // 8 MiB
  static const int maxNormalizedBase64Length = 11184812; // 4 * ceil(8MiB / 3)
  static const int maxSingleSidePixels = 8192;
  static const int maxTotalPixels = 12000000;

  /// 校验并解析 shareV2 参数；校验失败返回 null
  static Future<MSXWebSharePayload?> validate(dynamic arg) async {
    if (arg is! Map) {
      return null;
    }

    // 1. type 校验
    final rawType = arg['type'];
    if (rawType is! String) {
      return null;
    }
    final MSXWebShareType type;
    if (rawType == 'text') {
      type = MSXWebShareType.text;
    } else if (rawType == 'image') {
      type = MSXWebShareType.image;
    } else {
      return null;
    }

    // 2. content 校验
    final rawContent = arg['content'];
    String? content;
    if (rawContent != null) {
      if (rawContent is! String) {
        return null; // 非 String 且非 null 回 error
      }
      content = rawContent;
    }

    // 3. url 校验
    final rawUrl = arg['url'];
    if (rawUrl is! String || rawUrl.isEmpty) {
      return null;
    }
    if (!isValidUrl(rawUrl)) {
      return null;
    }

    // 4. 图片校验（仅 image 类型）
    Uint8List? imageBytes;
    MSXImageFormat? imageFormat;
    int? imageWidth;
    int? imageHeight;

    if (type == MSXWebShareType.image) {
      final rawImage = arg['imageBase64'];
      if (rawImage is! String) {
        return null;
      }
      final validatedImage = await validateAndDecodeImage(rawImage);
      if (validatedImage == null) {
        return null;
      }
      imageBytes = validatedImage.bytes;
      final meta = validatedImage.metadata;
      imageFormat = meta.format;
      imageWidth = meta.width;
      imageHeight = meta.height;
    }

    return MSXWebSharePayload(
      type: type,
      rawContent: content,
      url: rawUrl,
      imageBytes: imageBytes,
      imageFormat: imageFormat,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
    );
  }

  /// 校验 URL 是否为合法绝对 HTTP/HTTPS URL
  static bool isValidUrl(String url) {
    if (url.isEmpty) return false;

    // 拒绝任何未编码空白（空格、Tab、换行等）及控制字符
    if (RegExp(r'[\s\x00-\x1F\x7F]').hasMatch(url)) {
      return false;
    }

    final uri = Uri.tryParse(url);
    if (uri == null) return false;

    if (!uri.hasScheme) return false;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return false;
    }

    if (!uri.hasAuthority || uri.host.isEmpty) {
      return false;
    }

    return true;
  }

  /// 校验并解码 imageBase64 字段
  static Future<MSXValidatedImage?> validateAndDecodeImage(
    String rawImage,
  ) async {
    // 1. App 侧原始字段长度上限校验
    if (rawImage.length > maxRawImageBase64Length) {
      return null;
    }

    // 2. Data URI 前缀检查（ASCII 大小写不敏感）
    String data = rawImage.replaceAll(RegExp(r'^[ \t\r\n]+|[ \t\r\n]+$'), '');
    MSXImageFormat? declaredFormat;
    final lower = data.toLowerCase();
    if (lower.startsWith('data:')) {
      if (lower.startsWith('data:image/png;base64,')) {
        declaredFormat = MSXImageFormat.png;
        data = data.substring('data:image/png;base64,'.length);
      } else if (lower.startsWith('data:image/jpeg;base64,')) {
        declaredFormat = MSXImageFormat.jpeg;
        data = data.substring('data:image/jpeg;base64,'.length);
      } else if (lower.startsWith('data:image/jpg;base64,')) {
        declaredFormat = MSXImageFormat.jpeg;
        data = data.substring('data:image/jpg;base64,'.length);
      } else {
        return null; // 未知或不受支持的 Data URI 前缀
      }
    }

    // 3. 允许的 ASCII 空白移除（仅 U+0020, U+0009, U+000D, U+000A）
    // 先检查是否包含其他非法字符
    final buffer = StringBuffer();
    for (int i = 0; i < data.length; i++) {
      final code = data.codeUnitAt(i);
      if (code == 0x20 || code == 0x09 || code == 0x0D || code == 0x0A) {
        continue;
      }
      buffer.writeCharCode(code);
    }
    final cleaned = buffer.toString();
    if (cleaned.isEmpty) {
      return null;
    }

    // 4. 标准字符集校验与 padding 处理
    // 只能包含 A-Z, a-z, 0-9, +, /, =
    final validChars = RegExp(r'^[A-Za-z0-9+/=]+$');
    if (!validChars.hasMatch(cleaned)) {
      return null;
    }

    String padded;
    if (cleaned.contains('=')) {
      // 已包含 padding：只能位于结尾，最多两个，总长度必须为 4 的倍数
      final firstEqual = cleaned.indexOf('=');
      for (int i = firstEqual; i < cleaned.length; i++) {
        if (cleaned[i] != '=') {
          return null; // 中间有等号
        }
      }
      final equalCount = cleaned.length - firstEqual;
      if (equalCount > 2 || cleaned.length % 4 != 0) {
        return null;
      }
      padded = cleaned;
    } else {
      // 省略 padding：余数 0、2、3 允许补齐，余数 1 非法
      final rem = cleaned.length % 4;
      if (rem == 0) {
        padded = cleaned;
      } else if (rem == 2) {
        padded = '$cleaned==';
      } else if (rem == 3) {
        padded = '$cleaned=';
      } else {
        return null;
      }
    }

    // 5. 预检长度限制
    if (padded.length > maxNormalizedBase64Length) {
      return null;
    }

    // 6. Base64 解码与规范性验证
    final Uint8List bytes;
    try {
      bytes = base64.decode(padded);
    } catch (_) {
      return null;
    }

    if (bytes.isEmpty || bytes.length > maxDecodedImageFileBytes) {
      return null;
    }

    // 校验标准规范形式（确保填充位为 0 且无隐式修补偏差）
    if (base64.encode(bytes) != padded) {
      return null;
    }

    // 7. 解析图片头部尺寸与格式
    final meta = parseImageHeader(bytes);
    if (meta == null) {
      return null;
    }

    // 8. 校验真实格式与 Data URI 声明一致性
    if (declaredFormat != null && declaredFormat != meta.format) {
      return null;
    }

    // 9. 校验单边尺寸与总像素上限
    if (meta.width <= 0 || meta.height <= 0) {
      return null;
    }
    if (meta.width > maxSingleSidePixels || meta.height > maxSingleSidePixels) {
      return null;
    }
    if (meta.width * meta.height > maxTotalPixels) {
      return null;
    }

    // 10. 验证图片可实际解码，防止畸形文件仅伪造头部
    final canDecode = await _verifyDecodable(bytes);
    if (!canDecode) {
      return null;
    }

    return MSXValidatedImage(bytes: bytes, metadata: meta);
  }

  /// 验证图片是否可以被真实解码
  static Future<bool> _verifyDecodable(Uint8List bytes) async {
    ui.Codec? codec;
    try {
      // 校验仅请求缩略解码，避免保留完整原图的像素结果。
      codec = await ui.instantiateImageCodec(bytes,
          targetWidth: 1, targetHeight: 1);
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      return true;
    } catch (_) {
      return false;
    } finally {
      codec?.dispose();
    }
  }

  /// 解析 PNG / JPEG 头部
  static MSXImageMetadata? parseImageHeader(Uint8List bytes) {
    if (_isPng(bytes)) {
      return _parsePngHeader(bytes);
    }
    if (_isJpeg(bytes)) {
      return _parseJpegHeader(bytes);
    }
    return null;
  }

  static bool _isPng(Uint8List bytes) {
    if (bytes.length < 8) return false;
    return bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A;
  }

  static MSXImageMetadata? _parsePngHeader(Uint8List bytes) {
    // PNG 前 8 字节为签名，接着首个 chunk 必须为 IHDR (4 字节长度 + 4 字节 'IHDR' + 13 字节数据)
    if (bytes.length < 24) return null;
    final chunkType = String.fromCharCodes(bytes.sublist(12, 16));
    if (chunkType != 'IHDR') return null;

    final width =
        (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
    final height =
        (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];

    return MSXImageMetadata(
      format: MSXImageFormat.png,
      width: width,
      height: height,
    );
  }

  static bool _isJpeg(Uint8List bytes) {
    if (bytes.length < 3) return false;
    return bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
  }

  static MSXImageMetadata? _parseJpegHeader(Uint8List bytes) {
    int index = 2;
    while (index < bytes.length) {
      if (bytes[index] != 0xFF) {
        index++;
        continue;
      }
      while (index < bytes.length && bytes[index] == 0xFF) {
        index++;
      }
      if (index >= bytes.length) break;

      final marker = bytes[index];
      index++;

      // EOI (0xD9) 或 SOS (0xDA) 标志头部结束
      if (marker == 0xD9 || marker == 0xDA) {
        break;
      }

      // RST 标记 (0xD0 - 0xD7) 或 TEM (0x01) 无段长
      if ((marker >= 0xD0 && marker <= 0xD7) || marker == 0x01) {
        continue;
      }

      if (index + 1 >= bytes.length) break;
      final length = (bytes[index] << 8) | bytes[index + 1];

      // SOF 标记列表 (SOF0..SOF3, SOF5..SOF7, SOF9..SOF11, SOF13..SOF15)
      const sofMarkers = {
        0xC0,
        0xC1,
        0xC2,
        0xC3,
        0xC5,
        0xC6,
        0xC7,
        0xC9,
        0xCA,
        0xCB,
        0xCD,
        0xCE,
        0xCF,
      };

      if (sofMarkers.contains(marker)) {
        if (index + 6 >= bytes.length) return null;
        final height = (bytes[index + 3] << 8) | bytes[index + 4];
        final width = (bytes[index + 5] << 8) | bytes[index + 6];
        return MSXImageMetadata(
          format: MSXImageFormat.jpeg,
          width: width,
          height: height,
        );
      }

      index += length;
    }
    return null;
  }
}
