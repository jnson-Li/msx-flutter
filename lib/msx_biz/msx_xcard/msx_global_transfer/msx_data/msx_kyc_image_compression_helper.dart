import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';

/// 全球速汇 KYC 图片校验与压缩结果模型
class MSXPreparedKycUploadImage {
  final Uint8List bytes;
  final String fileName;
  final String? mimeType;
  final bool wasCompressed;

  const MSXPreparedKycUploadImage({
    required this.bytes,
    required this.fileName,
    this.mimeType,
    this.wasCompressed = false,
  });
}

/// 可注入的 KYC 图片压缩处理器签名（便于 Widget 单测在 FakeAsync 下验证大图压缩链路）
typedef MSXKycImagePrepareHandler = Future<MSXPreparedKycUploadImage> Function({
  required Uint8List bytes,
  required String fileName,
  String? mimeType,
});

/// 全球速汇付款人/收款人 KYC 图片选图校验与 `4080px + 2MB` 压缩工具
///
/// 严格对齐 Web 端 `payer-kyc.jsx` 与 `payee-kyc.jsx` 的上传前处理约定：
/// 1. 选图阶段限制最长边上限 `4080` 像素（`maxImageDimension = 4080`）；
/// 2. 校验文件类型为图片（`mimeType` 以 `image/` 开头，拦截 PDF/视频等非图片格式）；
/// 3. 当原图字节数超过 `2MB`（`2 * 1024 * 1024`）时，保持原始宽高比按阶梯缩比解码重编码，直至体积不超过 `2MB`。
class MSXKycImageCompressionHelper {
  const MSXKycImageCompressionHelper._();

  /// 最长边像素上限（对齐 Web `maxWidthOrHeight: 4080`）
  static const double maxImageDimension = 4080;

  /// 单张 KYC 图片目标体积上限 `2MB`（对齐 Web `maxSizeMB: 2`）
  static const int maxTargetImageBytes = 2 * 1024 * 1024;

  /// `ImagePicker.pickImage` 默认采样质量
  static const int defaultPickImageQuality = 70;

  static const Set<String> _disallowedNonImageExtensions = <String>{
    'pdf',
    'mp4',
    'mov',
    'webm',
    'ogg',
    '3gp',
  };

  /// 判断字节流与元数据是否为合法图片文件（拦截空文件、非 `image/*` MIME 及 PDF/视频后缀）
  static void validateIsImageFile({
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  }) {
    if (bytes.isEmpty) {
      throw const MSXXCardFileUploadException(
        message: 'The file content is empty',
        trKey: 'upload_file_empty',
      );
    }

    final normalizedMime = (mimeType ?? '').trim().toLowerCase();
    if (normalizedMime.isNotEmpty && !normalizedMime.startsWith('image/')) {
      throw const MSXXCardFileUploadException(
        message: 'Please upload the correct file type',
        trKey: 'upload_invalid_file_type',
      );
    }

    // %PDF 魔数直接拦截
    if (bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46) {
      throw const MSXXCardFileUploadException(
        message: 'Please upload the correct file type',
        trKey: 'upload_invalid_file_type',
      );
    }

    final trimmedName = fileName.trim();
    final dotIdx = trimmedName.lastIndexOf('.');
    if (dotIdx >= 0 && dotIdx < trimmedName.length - 1) {
      final ext = trimmedName.substring(dotIdx + 1).trim().toLowerCase();
      if (_disallowedNonImageExtensions.contains(ext)) {
        throw const MSXXCardFileUploadException(
          message: 'Please upload the correct file type',
          trKey: 'upload_invalid_file_type',
        );
      }
    }
  }

  /// 校验图片并在超过 `2MB` 时按最长边上限 `4080px` 及阶梯分辨率压缩至 `2MB` 以内
  static Future<MSXPreparedKycUploadImage> prepareImageForUpload({
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
    int maxBytes = maxTargetImageBytes,
    int maxDimension = 4080,
  }) async {
    validateIsImageFile(
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
    );

    if (bytes.length <= maxBytes) {
      return MSXPreparedKycUploadImage(
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
        wasCompressed: false,
      );
    }

    int origWidth = 0;
    int origHeight = 0;
    ui.Codec? probeCodec;
    ui.Image? probeImage;
    try {
      probeCodec = await ui.instantiateImageCodec(bytes);
      final probeFrame = await probeCodec.getNextFrame();
      probeImage = probeFrame.image;
      origWidth = probeImage.width;
      origHeight = probeImage.height;
    } catch (_) {
      throw const MSXXCardFileUploadException(
        message: 'Failed to compress oversized image',
        trKey: 'upload_failed_retry',
      );
    } finally {
      probeImage?.dispose();
      probeCodec?.dispose();
    }

    final isLandscape = origWidth >= origHeight;
    final origMaxSide = math.max(origWidth, origHeight);
    final cappedStartSide = math.min(origMaxSide, maxDimension);

    final candidateSides = <int>[];
    if (cappedStartSide > 0) {
      candidateSides.add(cappedStartSide);
    }
    for (final step in const <int>[
      2560,
      2048,
      1600,
      1280,
      960,
      720,
      540,
      360
    ]) {
      if (step < cappedStartSide) {
        candidateSides.add(step);
      }
    }

    for (final targetSide in candidateSides) {
      ui.Codec? codec;
      ui.Image? frameImage;
      try {
        codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: isLandscape ? targetSide : null,
          targetHeight: isLandscape ? null : targetSide,
        );
        final frame = await codec.getNextFrame();
        frameImage = frame.image;
        final byteData =
            await frameImage.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null &&
            byteData.lengthInBytes > 0 &&
            byteData.lengthInBytes <= maxBytes) {
          return MSXPreparedKycUploadImage(
            bytes: byteData.buffer.asUint8List(),
            fileName: 'compressed.png',
            mimeType: 'image/png',
            wasCompressed: true,
          );
        }
      } catch (_) {
        break;
      } finally {
        frameImage?.dispose();
        codec?.dispose();
      }
    }

    throw const MSXXCardFileUploadException(
      message: 'Failed to compress image under 2MB',
      trKey: 'upload_failed_retry',
    );
  }
}
