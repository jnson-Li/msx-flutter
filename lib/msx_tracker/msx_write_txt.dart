import 'dart:async';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
///日志写入本地
class MSXWriteFileUtils {

  ///这个路径就是download文件夹下面的
  static Future<bool> writeLogToDownloadFolder(String message) async {
    if (!Platform.isAndroid) return false;

    // 请求权限
    if (await Permission.storage.request().isDenied) {
      return false;
    }

    try {
      // 构造下载目录路径
      final downloadsDir = Directory('/storage/emulated/0/Download');
      final file = File('${downloadsDir.path}/juapplog.txt');

      // 检查目录是否存在
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      await file.writeAsString('${DateTime.now()}: $message\n', mode: FileMode.write);
      if(kDebugMode){
        var theTxt = await file.readAsString();
      }
      return true;
    } catch (e) {
      return false;
    }
  }



  static Future<Directory?> _getPublicDownloadsDirectory() async {
    if (Platform.isAndroid) {
      if ((await DeviceInfoPlugin().androidInfo).version.sdkInt <= 28) {
        if (!await Permission.storage.request().isGranted) {
          return null;
        }
      }
      return Directory('/storage/emulated/0/Download');
    }
    return null;
  }


  static Future<bool> writeLogToDownloadFolder2({
    String? message,
    File? sourceFile,
  }) async {
    if (message == null && sourceFile == null) {
      return false;
    }

    final downloadsDir = await _getPublicDownloadsDirectory();
    if (downloadsDir != null) {
      final targetPath = sourceFile != null
          ? p.join(downloadsDir.path, p.basename(sourceFile.path))
          : p.join(downloadsDir.path, 'juapplog.txt');
      final publicFile = File(targetPath);
      try {
        if (sourceFile != null) {
          if (!await sourceFile.exists()) {
            return false;
          }
          await sourceFile.copy(publicFile.path);
        } else {
          await publicFile.writeAsString(
            '${DateTime.now()}: $message\n',
            mode: FileMode.write,
          );
        }
        return true;
      } catch (e) {
      }
    }

    final appExternalDir = await getExternalStorageDirectory();
    if (appExternalDir != null) {
      final targetPath = sourceFile != null
          ? p.join(appExternalDir.path, p.basename(sourceFile.path))
          : p.join(appExternalDir.path, 'juapplog.txt');
      final externalFile = File(targetPath);
      try {
        if (sourceFile != null) {
          if (!await sourceFile.exists()) {
            return false;
          }
          await sourceFile.copy(externalFile.path);
        } else {
          await externalFile.writeAsString(
            '${DateTime.now()}: $message\n',
            mode: FileMode.write,
          );
        }
        return true;
      } catch (e) {
      }
    }

    // 不行就拉到
    return false;
  }

  //ios写入
  static Future<bool> writeIosFile({
    String? message,
    File? sourceFile,
  }) async{
    if (message == null && sourceFile == null) {
      return false;
    }

    try {
      final directory = await getApplicationDocumentsDirectory();
      final targetPath = sourceFile != null
          ? p.join(directory.path, p.basename(sourceFile.path))
          : p.join(directory.path, 'juapplog.txt');
      final file = File(targetPath);

      // 创建一下试试。。
      if (sourceFile != null) {
        if (!await sourceFile.exists()) {
          return false;
        }
        await sourceFile.copy(file.path);
      } else {
        await file.writeAsString(
          '${DateTime.now()}: $message\n',
          mode: FileMode.write,
          flush: true,
        );
        if (!await file.exists()) {
          return false;
        }
      }

      // 3. ios的功能吧分享文件
      await Share.shareXFiles([
        XFile(
          file.path,
          mimeType: sourceFile != null ? 'application/octet-stream' : 'text/plain',
          name: p.basename(file.path),
        ),
      ]);

      return true;
    }  catch (e) {
      return false;
    }
  }
}