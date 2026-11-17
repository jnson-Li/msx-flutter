import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../msx_common/msx_common_export.dart';

/// “更多”图片分享依赖，允许测试隔离原生系统面板。
typedef MSXSystemImageShare = Future<bool> Function({
  required BuildContext context,
  required Uint8List bytes,
  String? text,
});

/// 分享工具类、
class MSXShareHelper {
  /// 分享Base64图片
  static Future<bool> shareBase64Image(
      {
        required BuildContext context,
        required String base64String,
        String? title,
        bool showToast = true,
      }) async {
    try {
      String cleanBase64 = _cleanBase64String(base64String);

      Uint8List imageBytes;
      try {
        imageBytes = base64Decode(cleanBase64);
      } catch (e) {
        XCMToast.error("fail");
        return false;
      }

      final tempFile = await _saveImageToTempFile(imageBytes);
      if (tempFile == null) {
        XCMToast.error("fail");
        return false;
      }

      await _shareImageFile(
        tempFile,
        title: title ?? context.l10n().c2c_ad_share,
        context: context,
      );

      await _cleanupTempFile(tempFile);
      return true;
    } catch (e) {
      XCMToast.error("fail");
      return false;
    }
  }

  static String _cleanBase64String(String base64) {
    String cleaned = base64;

    final prefixes = [
      'data:image/png;base64,',
      'data:image/jpeg;base64,',
      'data:image/jpg;base64,',
    ];

    for (var prefix in prefixes) {
      if (cleaned.contains(prefix)) {
        cleaned = cleaned.replaceAll(prefix, '');
        break;
      }
    }


    cleaned = cleaned.replaceAll(RegExp(r'\s'), '');

    return cleaned;
  }


  static Future<File?> _saveImageToTempFile(Uint8List imageBytes) async {
    try {

      final tempDir = await getTemporaryDirectory();


      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'IMG_$timestamp${_getImageExtension(imageBytes)}';
      final filePath = '${tempDir.path}/$fileName';


      final file = File(filePath);
      await file.writeAsBytes(imageBytes);

      return file;
    } catch (e) {
      debugPrint('保存临时文件失败: $e');
      return null;
    }
  }

  /// 分享图片文件（对应Kotlin的Intent.createChooser）
  static Future<void> _shareImageFile(
      File imageFile, {
        required String title,
        String? text,
        BuildContext? context,
      }) async {
    try {
      // 检查文件是否存在
      if (!await imageFile.exists()) {
        XCMToast.error("fail");
        return;
      }

      // 获取文件的 MIME 类型
      final mimeType = _getMimeTypeFromPath(imageFile.path);

      // 创建 XFile 并指定 MIME 类型（对 iOS 分享很重要）
      final xFile = XFile(
        imageFile.path,
        mimeType: mimeType,
        name: imageFile.path.split('/').last,
      );

      await Share.shareXFiles(
        [xFile],
        text: text,
        subject: title,
        sharePositionOrigin: _getSharePositionOrigin(context),
      );

    } catch (e) {
      rethrow;
    }
  }

  /// 根据文件路径获取 MIME 类型
  static String _getMimeTypeFromPath(String path) {
    final extension = path.toLowerCase().split('.').last;
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/png';
    }
  }

  /// 获取分享的位置（用于Android的底部弹出）
  static Rect? _getSharePositionOrigin(BuildContext? context) {
    if (context == null) return null;

    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return null;

    return Rect.fromPoints(
      box.localToGlobal(Offset.zero),
      box.localToGlobal(box.size.bottomRight(Offset.zero)),
    );
  }

  /// 清理临时文件
  static Future<void> _cleanupTempFile(File file) async {
    try {
      // 延迟几秒后删除，确保分享完成
      await Future.delayed(const Duration(seconds: 5));
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('清理临时文件失败: $e');
    }
  }

  /// 获取图片扩展名
  static String _getImageExtension(Uint8List bytes) {
    if (bytes.length >= 2) {
      // PNG
      if (bytes[0] == 0x89 && bytes[1] == 0x50) return '.png';
      // JPEG
      if (bytes[0] == 0xFF && bytes[1] == 0xD8) return '.jpg';
      // GIF
      if (bytes[0] == 0x47 && bytes[1] == 0x49) return '.gif';
    }
    return '.jpg'; // 默认
  }

  static Future<bool> shareText(
      String text, {
        String? title,
        required BuildContext context,
      }) async {
    try {
      await Share.share(
        text,
        subject: title ?? context.l10n().c2c_ad_share,
        sharePositionOrigin: _getSharePositionOrigin(context),
      );
      return true;
    } catch (e) {
      XCMToast.error("fail");
      return false;
    }
  }

  /// 分享网络图片
  static Future<void> shareNetworkImage(
      String imageUrl, {
        String? title,
        required BuildContext context,
      }) async {
    try {
      // 下载图片
      final response = await Dio().get<Uint8List>(
        imageUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      if (response.data == null) {
        XCMToast.error("fail");
        return;
      }

      // 保存为临时文件并分享
      final tempFile = await _saveImageToTempFile(response.data!);
      if (tempFile == null) {
        XCMToast.error("fail");
        return;
      }

      await _shareImageFile(
        tempFile,
        title: title ?? context.l10n().c2c_ad_share,
        context: context,
      );

      await _cleanupTempFile(tempFile);

    } catch (e) {
      XCMToast.error("fail");
    }
  }

  static Future<File?> createTempImageFile(Uint8List imageBytes) {
    return _saveImageToTempFile(imageBytes);
  }

  static Future<void> cleanupTempImageFile(File file) {
    return _cleanupTempFile(file);
  }

  /// 系统分享面板发送图片字节，可同时携带当前入口的文案与链接。
  static Future<bool> shareImageBytes({
    required BuildContext context,
    required Uint8List bytes,
    String? title,
    String? text,
  }) async {
    try {
      final tempFile = await _saveImageToTempFile(bytes);
      if (tempFile == null) {
        XCMToast.error("fail");
        return false;
      }
      if (!context.mounted) {
        await _cleanupTempFile(tempFile);
        return false;
      }
      await _shareImageFile(
        tempFile,
        title: title ?? context.l10n().c2c_ad_share,
        context: context,
        text: text,
      );
      await _cleanupTempFile(tempFile);
      return true;
    } catch (e) {
      XCMToast.error("fail");
      return false;
    }
  }
}