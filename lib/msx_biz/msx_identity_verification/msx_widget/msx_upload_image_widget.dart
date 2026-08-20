import 'dart:io';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_progress_widget.dart';
import 'package:msx/msx_common/msx_image_format.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:msx/generated/jc_assets.dart';

enum MSXBizType {
  /// 重置安全项
  resetSecurityCenter,

  /// 实名认证
  identityVerification,
}

class MSXUploadImageController extends ChangeNotifier {
  String? imageUrl;

  bool isUploading = false;

  updateImageUrl(String? url) {
    imageUrl = url;
    notifyListeners();
  }

  updateUploadingStatus(bool uploading) {
    isUploading = uploading;
    notifyListeners();
  }
}

/// 上传状态
enum MSX_UploadImageStatus {
  /// 准备状态
  ready,

  /// 上传中
  uploading,

  /// 上传成功
  success,

  /// 上传失败
  failure,
}

class MSXUploadImageWidget extends StatefulWidget {
  const MSXUploadImageWidget({
    super.key,
    this.controller,
    this.bizType = MSXBizType.identityVerification,
    this.faCheckId,
    required this.logo,
    this.isSvg = true,
    this.width = 250,
    this.height = 150,
    this.title,
  });

  final MSXUploadImageController? controller;

  final MSXBizType bizType;

  final String? faCheckId;

  /// 占位 logo
  final String logo;

  /// 是否是svg
  final bool isSvg;

  // size
  final double width;
  final double height;

  /// 占位 title
  final String? title;

  @override
  State<MSXUploadImageWidget> createState() => MSX_UploadImageWidgetState();
}

class MSX_UploadImageWidgetState extends State<MSXUploadImageWidget> {
  final MSXImagePickerUtil _imagePickerUtil = MSXImagePickerUtil();

  var _status = MSX_UploadImageStatus.ready;

  /// 照片的物理路径
  String? _imagePath;

  /// 上传进度
  double? _progress;

  @override
  Widget build(BuildContext context) {
    // BorderSide borderSide = widget.bizType == MSXBizType.identityVerification
    //     ? BorderSide(
    //         color: context.cvColors().divideFirstLine,
    //       )
    //     : BorderSide.none;
    BorderSide borderSide = BorderSide(
      color: context.cvColors().divideFirstLine,
    );
    return Center(
      child: InkWell(
        onTap: _onTap,
        child: Container(
          height: widget.height,
          width: widget.width,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: widget.bizType == MSXBizType.resetSecurityCenter ? context.cvColors().bgCommonQuaternary : Colors.transparent,
              border: RDottedLineBorder(
                  dottedLength: 3,
                  dottedSpace: 2,
                  top: borderSide,
                  bottom: borderSide,
                  left: borderSide,
                  right: borderSide)),
          child: _mainWidget(context),
        ),
      ),
    );
  }

  // 主视图
  Widget _mainWidget(BuildContext context) {
    switch (_status) {
      case MSX_UploadImageStatus.ready:
        return _placeholderWidget(context);
      case MSX_UploadImageStatus.uploading:
        final imagePath = _imagePath;
        if (imagePath != null) {
          return Stack(
            children: [
              Image.file(
                File(imagePath),
                width: widget.width,
                height: widget.height,
                fit: BoxFit.cover,
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.cvColors().maskBackground,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: MSXProgressWidget(
                    size: 40,
                    progress: _progress,
                  ),
                ),
              ),
            ],
          );
        } else {
          return _placeholderWidget(context);
        }
      case MSX_UploadImageStatus.success:
        final imagePath = _imagePath;
        if (imagePath != null) {
          return Image.file(
            File(imagePath),
            width: widget.width,
            height: widget.height,
            fit: BoxFit.cover,
          );
        } else {
          return _placeholderWidget(context);
        }
      case MSX_UploadImageStatus.failure:
        final imagePath = _imagePath;
        if (imagePath != null) {
          return Stack(
            children: [
              Image.file(
                File(_imagePath!),
                width: widget.width,
                height: widget.height,
                fit: BoxFit.cover,
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.cvColors().redA40,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () {
                          final path = _imagePath;
                          if (path != null) {
                            _uploadFile(File(path));
                          }
                        },
                        child: SvgPicture.asset(
                          context.asset(
                              MsximageAsset.assetSvgMsxIdentityRetry,
                              noDark: true),
                          width: 40,
                          height: 40,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().bgTagGrey, BlendMode.srcATop),
                        ),
                      ),
                      const SizedBox(width: 40),
                      InkWell(
                        onTap: _onTap,
                        child: SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxIdentityAdd,
                              noDark: true),
                          width: 40,
                          height: 40,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().bgTagGrey, BlendMode.srcATop),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        } else {
          return _placeholderWidget(context);
        }
    }
  }

  /// 占位 widget
  Widget _placeholderWidget(BuildContext context) {
    final title = widget.title;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        widget.isSvg ? SvgPicture.asset(widget.logo) : Image.asset(widget.logo),
        Offstage(
          offstage: title == null,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              title ?? '',
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textSecond),
            ),
          ),
        ),
      ],
    );
  }

  void _onTap() {
    if (_status != MSX_UploadImageStatus.uploading) {
      _selectPicture();
    }
  }

  /// 选择图片
  void _selectPicture() {
    showActionChooseBottomSheet2(
      context,
      actions: [
        context.l10n().photograph,
        context.l10n().copytrade_photo_album,
      ],
      itemClicked: (value) {
        switch (value) {
          case 0: // 拍照
            _imagePickerUtil.getImageFromCamera(context, callback: () {
              MSXJCPermission.camera.permissionSettingPrompt(context);
            }).then(_beforeUploadFile);
            break;
          case 1: // 相册
            _imagePickerUtil
                .getImageFromGallery()
                .then(_beforeUploadFile)
                .onError((error, stackTrace) {
              logger.e(error.toString());
            });
            break;
          default:
            break;
        }
      },
    );
  }

  // 判断图片类型
  Future<bool> _determineImageFormat(File file,
      {required List<MSXImageMIMEType> types}) async {
    return file.isValidFormats(types: types);
  }

  // 上传前检测类型
  void _beforeUploadFile(File file) {
    switch (widget.bizType) {
      case MSXBizType.resetSecurityCenter:
        _determineImageFormat(file, types: [
          MSXImageMIMEType.jpg,
          MSXImageMIMEType.jpeg,
          MSXImageMIMEType.png
        ]).then((value) {
          if (value) {
            _uploadFile(file);
          } else {
            XCMToast.warning(context.l10n().image_format_error);
          }
        });
        break;
      case MSXBizType.identityVerification:
        _determineImageFormat(file, types: MSXImageMIMEType.values).then((value) {
          if (value) {
            _uploadFile(file);
          } else {
            XCMToast.warning(context.l10n().unsupport_image_format);
          }
        });
        break;
    }
  }

  /// 上传文件
  void _uploadFile(File file) {
    setState(() {
      _status = MSX_UploadImageStatus.uploading;
      _progress = null;
      _imagePath = file.path;
    });
    widget.controller?.updateUploadingStatus(true);
    Future<String?> future;
    // 上传图片
    switch (widget.bizType) {
      case MSXBizType.resetSecurityCenter:
        future = MSXSecurityCenterRepository().uploadFile(
          faCheckId: widget.faCheckId ?? '',
          filePath: file.path,
          onSendProgress: (count, total) {
            // 上传中，更新进度
            final progress = count / total;
            setState(() {
              _progress = progress;
            });
          },
        );
        break;
      case MSXBizType.identityVerification:
        future = MSXIdentityVerificationRepository().upLoadFile(
          filePath: file.path,
          onSendProgress: (count, total) {
            // 上传中，更新进度
            final progress = count / total;
            setState(() {
              _progress = progress;
            });
          },
        );
        break;
    }
    future.then((value) {
      // 上传完成
      setState(() {
        _status = MSX_UploadImageStatus.success;
        _progress = null;
      });
      widget.controller?.updateUploadingStatus(false);
      widget.controller?.updateImageUrl(value);
    }).onError((error, stackTrace) {
      FirebaseCrashlytics.instance
          .recordError(error, stackTrace, reason: 'Upload image error');
      // 上传失败
      XCMToast.warning(context.l10n().network_error_and_retry);
      setState(() {
        _status = MSX_UploadImageStatus.failure;
        _progress = null;
      });
      widget.controller?.updateUploadingStatus(false);
      logger.e(error.toString());
    });
  }
}
