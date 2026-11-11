import 'dart:io';

import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:path/path.dart' as path;

bool isSupportedPaymentAttachment(String filePath) {
  const extensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.mp4',
    '.mov',
    '.avi',
    '.mkv',
    '.wmv',
    '.flv',
  };
  return extensions.contains(path.extension(filePath).toLowerCase());
}

Future<bool> checkPaymentAttachment(String filePath) async {
  if (isSupportedPaymentAttachment(filePath)) return true;
  final context = Global.navigatorKey.currentContext;
  if (context != null && context.mounted) {
    XCMToast.warning(MSXLocalizationUtils.getString(context, 'APP_1026'));
  }
  return false;
}

bool exceedsPaymentAttachmentLimit(File? file, int maxMegabytes) =>
    file != null && file.lengthSync() > maxMegabytes * 1024 * 1024;
