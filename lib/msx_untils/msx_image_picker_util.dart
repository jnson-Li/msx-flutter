import 'dart:io';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

class MSXImagePickerUtil {
  ///从相册中选择图片
  Future<File> getImageFromGallery() async {
    MSXLoading.show();
    final picker = ImagePicker();
    final pickedImage = await picker
        .pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
      maxWidth: 700,
      maxHeight: 700,
    )
        .onError((error, stackTrace) {
      MSXLoading.dismiss();
      return null;
    });
    MSXLoading.dismiss();
    return File(pickedImage!.path);
  }

  ///从相机拍照
  Future<File> getImageFromCamera(BuildContext context,
      {VoidCallback? callback}) async {
    MSXLoading.show();
    final picker = ImagePicker();
    final pickedImage = await picker
        .pickImage(
      source: ImageSource.camera,
      imageQuality: 100,
      maxWidth: 700,
      maxHeight: 700,
    )
        .onError((error, stackTrace) {
      MSXLoading.dismiss();
      callback?.call();
      return null;
    });
    MSXLoading.dismiss();
    return File(pickedImage!.path);
  }

  ///从相册中选择图片,视频
  Future<File> getMediaFromGallery() async {
    MSXLoading.show();
    final picker = ImagePicker();
    final pickedImage = await picker
        .pickMedia(
      imageQuality: 100,
      maxWidth: 700,
      maxHeight: 700,
    )
        .onError((error, stackTrace) {
      MSXLoading.dismiss();
      return null;
    });
    MSXLoading.dismiss();
    return File(pickedImage!.path);
  }

  ///从相机录像
  Future<File> getVideoFromCamera(BuildContext context,
      {VoidCallback? callback}) async {
    final picker = ImagePicker();
    final pickedImage = await picker
        .pickVideo(source: ImageSource.camera)
        // .pickImage(source: ImageSource.camera,imageQuality: 100)
        .onError((error, stackTrace) {
      callback?.call();
      return null;
    });
    return File(pickedImage!.path);
  }

  ///获取到图片之后直接去剪裁
  Future<String?> getImageToCrop({
    Color? titleBgColor,
    required ImageSource imageSource,
    VoidCallback? callback,
    required String toolbarTitle,
    required String doneButtonTitle,
    required String cancelButtonTitle,
  }) async {
    final picker = ImagePicker();
    final pickedImage = await picker
        .pickImage(
      source: imageSource,
      maxWidth: 700,
      maxHeight: 700,
    )
        .onError((error, stackTrace) {
      callback?.call();
      return null;
    });
    if (pickedImage == null) {
      return null;
    }
    final croppedImage = await ImageCropper().cropImage(
        sourcePath: pickedImage.path,
        compressQuality: 100,
        maxHeight: 512,
        maxWidth: 512,
        compressFormat: ImageCompressFormat.png,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
              cropStyle: CropStyle.circle,
              toolbarTitle: toolbarTitle,
              showCropGrid: false,
              hideBottomControls: true,
              toolbarColor: titleBgColor,
              statusBarColor: titleBgColor,
              toolbarWidgetColor: Colors.white,
              lockAspectRatio: true),
          IOSUiSettings(
              cropStyle: CropStyle.circle,
              title: toolbarTitle,
              resetButtonHidden: true,
              aspectRatioPickerButtonHidden: true,
              doneButtonTitle: doneButtonTitle,
              cancelButtonTitle: cancelButtonTitle)
        ],
    );
    return croppedImage?.path;
  }
}
