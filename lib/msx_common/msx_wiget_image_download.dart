import 'dart:convert';
import 'dart:typed_data';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/main.dart';
import 'package:widgets_to_image/widgets_to_image.dart';

import 'package:msx/msx_common/msx_common_export.dart';

Future<bool?> widgeToImagedownload(BuildContext context,WidgetsToImageController controller) async {
  try {
    final bytes = await controller.capture();
    if (bytes != null) {
      final imageBase64 = uint8ListTob64(bytes);
      var boo = await hostAppRepository.hostAppInfoApi.downloadImg(imageBase64);
      return boo;
    } else {
      return false;
    }
  } catch (e) {
    logger.e(e.toString());
    return false;
  }
}

String uint8ListTob64(Uint8List uint8list) {
  String base64String = base64Encode(uint8list);
  String header = "data:image/png;base64,";
  return header + base64String;
}
