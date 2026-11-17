import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:saver_gallery/saver_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_single_webview/msx_model/msx_web_share_model.dart';

/// 当前宿主必须仍是前台可见的业务页面，不能在失效 context 上发起平台动作。
bool isMSXWebShareHostActiveAndVisible(BuildContext context) {
  if (!context.mounted) return false;
  final route = ModalRoute.of(context);
  if (route == null || !route.isCurrent) return false;
  final lifecycle = WidgetsBinding.instance.lifecycleState;
  return lifecycle == null || lifecycle == AppLifecycleState.resumed;
}

/// 分享平台适配器：封装外部启动、相册原图保存、系统分享与剪贴板操作，支持测试注入与 Mock。
abstract class MSXWebSharePlatformAdapter {
  Future<bool> shareToTelegram(String text, String url);
  Future<bool> shareToX(String text);
  Future<bool> copyText(String text);
  Future<bool> saveImageFile(Uint8List bytes, MSXImageFormat format);
  Future<ShareResultStatus> shareText(
    String text, {
    BuildContext? context,
    Rect? sharePositionOrigin,
  });
  Future<ShareResultStatus> shareImageFile(
    Uint8List bytes,
    MSXImageFormat format, {
    String? text,
    BuildContext? context,
    Rect? sharePositionOrigin,
  });
}

/// 默认平台适配器实现
class MSXWebShareDefaultPlatformAdapter implements MSXWebSharePlatformAdapter {
  const MSXWebShareDefaultPlatformAdapter();

  @override
  Future<bool> shareToTelegram(String text, String url) async {
    try {
      final uri = MSXHostAppRepository.telegramShareUri(text, url);
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> shareToX(String text) async {
    final appUri = MSXHostAppRepository.xAppUri(text);
    final webUri = MSXHostAppRepository.xWebUri(text);
    try {
      if (await canLaunchUrl(appUri)) {
        final launched =
            await launchUrl(appUri, mode: LaunchMode.externalApplication);
        if (launched) return true;
      }
    } catch (error) {
      logger.w('web share X app launch failed: ${error.runtimeType}');
    }
    try {
      return await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> copyText(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> saveImageFile(Uint8List bytes, MSXImageFormat format) async {
    File? tempFile;
    try {
      final tempDir = await getTemporaryDirectory();
      final ext = format == MSXImageFormat.png ? '.png' : '.jpg';
      final fileName =
          'share_v2_${DateTime.now().millisecondsSinceEpoch}_${bytes.length}$ext';
      final filePath = '${tempDir.path}/$fileName';
      tempFile = File(filePath);
      await tempFile.writeAsBytes(bytes, flush: true);

      final result = await SaverGallery.saveFile(
        file: defaultTargetPlatform == TargetPlatform.iOS
            ? tempFile.uri.toString()
            : tempFile.path,
        name: fileName,
        androidRelativePath: 'Pictures',
        androidExistNotSave: false,
      );
      return result.isSuccess;
    } catch (_) {
      return false;
    } finally {
      await _deleteTemporaryFile(tempFile);
    }
  }

  @override
  Future<ShareResultStatus> shareText(
    String text, {
    BuildContext? context,
    Rect? sharePositionOrigin,
  }) async {
    final origin = sharePositionOrigin ?? _getOrigin(context);
    if (context != null && !isMSXWebShareHostActiveAndVisible(context)) {
      throw StateError('Share host is no longer visible');
    }
    return _waitForSystemShare(() => Share.shareWithResult(
          text,
          sharePositionOrigin: origin,
        ));
  }

  @override
  Future<ShareResultStatus> shareImageFile(
    Uint8List bytes,
    MSXImageFormat format, {
    String? text,
    BuildContext? context,
    Rect? sharePositionOrigin,
  }) async {
    File? tempFile;
    try {
      final tempDir = await getTemporaryDirectory();
      final ext = format == MSXImageFormat.png ? '.png' : '.jpg';
      final mime = format == MSXImageFormat.png ? 'image/png' : 'image/jpeg';
      final fileName =
          'share_v2_${DateTime.now().millisecondsSinceEpoch}_${bytes.length}$ext';
      final filePath = '${tempDir.path}/$fileName';
      tempFile = File(filePath);
      await tempFile.writeAsBytes(bytes, flush: true);

      if (context != null && !context.mounted) {
        throw StateError('Share host was disposed');
      }
      if (context != null && !isMSXWebShareHostActiveAndVisible(context)) {
        throw StateError('Share host is no longer visible');
      }
      final origin = sharePositionOrigin ?? _getOrigin(context);
      final xFile = XFile(tempFile.path, mimeType: mime, name: fileName);
      return await _waitForSystemShare(() => Share.shareXFiles(
            [xFile],
            text: text,
            sharePositionOrigin: origin,
          ));
    } finally {
      await _deleteTemporaryFile(tempFile);
    }
  }

  static Future<void> _deleteTemporaryFile(File? file) async {
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } catch (error) {
      logger.w('web share temporary cleanup failed: ${error.runtimeType}');
    }
  }

  static Future<ShareResultStatus> _waitForSystemShare(
    Future<ShareResult> Function() launch,
  ) async {
    final dismissal = _SystemShareDismissal();
    WidgetsBinding.instance.addObserver(dismissal);
    try {
      final result = await launch();
      if (result.status == ShareResultStatus.unavailable) {
        // 有结果接口通常在面板结束后完成。异常的 unavailable 只能等待
        // 原生宿主离开前台再恢复的通知，不能把“结果未知”当作“面板关闭”。
        await dismissal.closed.future;
      }
      return result.status;
    } finally {
      WidgetsBinding.instance.removeObserver(dismissal);
    }
  }

  static Rect? _getOrigin(BuildContext? context) {
    if (context == null) return null;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return Rect.fromPoints(
      box.localToGlobal(Offset.zero),
      box.localToGlobal(box.size.bottomRight(Offset.zero)),
    );
  }
}

/// unavailable 时由原生宿主生命周期确认恢复，禁止计时提前释放占用。
class _SystemShareDismissal with WidgetsBindingObserver {
  final closed = Completer<void>();
  bool _leftForeground = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _leftForeground = true;
    } else if (_leftForeground && !closed.isCompleted) {
      closed.complete();
    }
  }
}
