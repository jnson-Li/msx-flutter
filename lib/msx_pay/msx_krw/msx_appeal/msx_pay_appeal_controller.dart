import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:get/get.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXPayAppealController extends GetxController {
  /// 图片上传相关
  Rx<MSXImagePickerUtil> imagePickerUtil = Rx<MSXImagePickerUtil>(MSXImagePickerUtil());
  RxList<String> uploadImagePaths = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
  }
}
