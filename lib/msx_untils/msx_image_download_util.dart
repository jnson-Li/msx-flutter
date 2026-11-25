import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:saver_gallery/saver_gallery.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class MSXImageSaverService {
  /// 保存Base64图片到相册
  static Future<SaveResult> saveBase64Image(
      String base64String, {
        String? customFileName,
        int quality = 100,
        String androidRelativePath = "Pictures",
        bool androidExistNotSave = true,
      }) async {
    try {
      String cleanBase64 = _cleanBase64String(base64String);

      Uint8List imageBytes;
      try {
        imageBytes = base64Decode(cleanBase64);
      } catch (e) {
        return SaveResult(false, 'Base64解码失败: $e');
      }

      String fileName = customFileName ??
          'image_${DateTime.now().millisecondsSinceEpoch}';

      return await SaverGallery.saveImage(
        imageBytes,
        quality: quality,
        name: fileName,
        androidRelativePath: androidRelativePath,
        androidExistNotSave: androidExistNotSave,
      );
    } catch (e) {
      return SaveResult(false, '保存失败: $e');
    }
  }


  static Future<bool> saveBase64ImageResult(
       {
        required BuildContext context,
        required String base64String,
        String? customFileName,
        int quality = 100,
        String androidRelativePath = "Pictures",
        bool androidExistNotSave = true,
      }) async {
    try {

      String cleanBase64 = _cleanBase64String(base64String);

      Uint8List imageBytes;
      try {
        imageBytes = base64Decode(cleanBase64);
      } catch (e) {
        return false;
      }

      String fileName = customFileName ??
          'image_${DateTime.now().millisecondsSinceEpoch}';

       var saveResult = await SaverGallery.saveImage(
        imageBytes,
        quality: quality,
        name: fileName,
        androidRelativePath: androidRelativePath,
        androidExistNotSave: androidExistNotSave,
      );

      if (context.mounted) {
        if (saveResult.isSuccess) {
          XCMToast.success(context
              .l10n()
              .share_save_success,
          );
        } else {
          XCMToast.error("${saveResult.errorMessage}");
        }
      }

      return saveResult.isSuccess;
    } catch (e) {
      if (context.mounted) {
        XCMToast.error(" $e");
      }
      return false;
    }
  }

  /// 清理Base64字符串
  static String _cleanBase64String(String base64) {
    String cleaned = base64.trim();

    if (cleaned.contains(',')) {
      cleaned = cleaned.split(',').last;
    }

    cleaned = cleaned.replaceAll(RegExp(r'\s'), '');

    return cleaned;
  }

  /// 保存网络图片
  static Future<SaveResult> saveNetworkImage(
      String imageUrl, {
        String? customFileName,
        int quality = 100,
        String androidRelativePath = "Pictures",
        bool androidExistNotSave = true,
      }) async {
    try {
      // 下载图片
      final response = await Dio().get<Uint8List>(
        imageUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      String fileName = customFileName ??
          'image_${DateTime.now().millisecondsSinceEpoch}';

      return await SaverGallery.saveImage(
        response.data!,
        quality: quality,
        name: fileName,
        androidRelativePath: androidRelativePath,
        androidExistNotSave: androidExistNotSave,
      );
    } catch (e) {
      return SaveResult(false, '下载保存失败: $e');
    }
  }

  /// 保存文件到相册
  static Future<SaveResult> saveImageFile(
      File imageFile, {
        String? customFileName,
        String androidRelativePath = "Pictures",
        bool androidExistNotSave = true,
      }) async {
    try {
      if (!await imageFile.exists()) {
        return SaveResult(false, '文件不存在');
      }

      String fileName = customFileName ??
          imageFile.uri.pathSegments.last;

      return await SaverGallery.saveFile(
        file: imageFile.path,
        name: fileName,
        androidRelativePath: androidRelativePath,
        androidExistNotSave: androidExistNotSave,
      );
    } catch (e) {
      return SaveResult(false, '保存文件失败: $e');
    }
  }
}