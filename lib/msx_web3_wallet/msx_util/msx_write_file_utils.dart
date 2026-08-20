import 'dart:async';
import 'dart:io';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:logger/logger.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class MSXWriteFileUtils {


  static Future<void> writeLogToDownloadFolder(String message) async {
    if (!Platform.isAndroid) return;

    // 请求权限
    if (await Permission.storage.request().isDenied) {
      return;
    }

    try {
      // 构造下载目录路径
      final downloadsDir = Directory('/storage/emulated/0/Download');
      final file = File('${downloadsDir.path}/juapplog.txt');

      // 检查目录是否存在
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      await file.writeAsString('${DateTime.now()}: $message\n', mode: FileMode.append);
    } catch (e) {
    }
  }



   //ios写入
  static Future<bool> writeIosFile(String message) async{
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/juapplog.txt');

      // 创建一下试试。。
      await file.writeAsString('${DateTime.now()}: $message\n', mode: FileMode.write,flush: true,);
      if (!await file.exists()) {
        return false;
      }

      // 3. ios的功能吧分享文件
      await Share.shareXFiles([
        XFile(
          file.path,
          mimeType: 'text/plain',
          name: 'juapplog.txt',
        ),
      ]);

      return true;
    }  catch (e) {
      return false;
    }
  }
}