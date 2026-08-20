import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/cex_copy_trade/msx_widget/msx_show_img_alert.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_router/msx_country_code_router.dart';

class MSXIdentityVerificationAddressPage extends StatefulWidget {
  const MSXIdentityVerificationAddressPage({super.key});

  @override
  State<MSXIdentityVerificationAddressPage> createState() =>
      MSX_IdentityVerificationAddressPageState();
}

class MSX_IdentityVerificationAddressPageState
    extends State<MSXIdentityVerificationAddressPage> {
  TextEditingController _controller = TextEditingController();

  final MSXImagePickerUtil _imagePickerUtil = MSXImagePickerUtil();

  ///上传截图的列表
  List<MSXSubmitScreenshotModel> screenShotList = [MSXSubmitScreenshotModel(null)];

  // 1. 定义上传条件
  static const int _maxFileSizeInBytes = 3 * 1024 * 1024; // 3MB
  static const List<String> _allowedExtensions = ['.jpg', '.jpeg', '.png'];

  bool enable = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      checkInfoCompleted();
    });
  }

  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        MSXLoading.dismiss();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().address_proof_title,
        ),
        body: SafeArea(bottom: true, child: _bodyWidget()),
      ),
    );
  }

  Widget _bodyWidget() {
    return Container(
      child: Column(
        children: [Expanded(child: _contentWidget()), _bootomBtn()],
      ),
    );
  }

  Widget _contentWidget() {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Container(
            child: Column(children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              context.l10n().sign_country_title,
              style: context.cvColors().textFirst.s14W400,
            ),
          ),
          countryWidget(),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              context.l10n().jucard_address_des,
              style: context.cvColors().textFirst.s14W400,
            ),
          ),
          addressTextViewWidget(),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n().upload_address_proof,
                style: context.cvColors().textFirst.s14W400,
              ),
              Text(
                context.l10n().upload_address_proof_image_content,
                style: context.cvColors().textThird.s10W400,
              ),
            ],
          ),
          const SizedBox(height: 12),
          getSelectImgListView()
        ])));
  }

  Widget _bootomBtn() {
    return InkWell(
      onTap: () {
        if (enable) {
          FocusScope.of(context).unfocus();
          _submitAddress();
        }
      },
      child: Container(
        height: 48,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enable
              ? context.cvColors().bgInversePrimary
              : context.cvColors().bgDisable,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(context.l10n().submint,
            style: enable
                ? context.cvColors().textInverseMain.s16W500
                : context.cvColors().textDisable.s16W500),
      ),
    );
  }

  Widget countryWidget() {
    return InkWell(
      onTap: () {
        FocusScope.of(context).unfocus();
        // _onCountry();
      },
      child: Container(
        height: 40,
        decoration: BoxDecoration(
            color: context.cvColors().bgInput,
            borderRadius: BorderRadius.circular(6)),
        padding: EdgeInsets.symmetric(horizontal: 8),
        margin: EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              MSXStockCheckKYCController().authModel?.countryName ?? '',
              style: context.cvColors().textDisable.s14W500,
            ),
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCountrySelectedDown,
                  noDark: true),
              width: 16,
              height: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget addressTextViewWidget() {
    return Container(
      decoration: BoxDecoration(
          color: context.cvColors().bgInput,
          borderRadius: BorderRadius.circular(6)),
      padding: EdgeInsets.symmetric(horizontal: 8),
      margin: EdgeInsets.symmetric(vertical: 4),
      child: TextField(
        controller: _controller,
        decoration: InputDecoration(
            hintText: context.l10n().jucard_input_address_des,
            hintStyle: context.cvColors().textIconCommonQuaternary.s14W500,
            border: InputBorder.none,
            counterText: ""),
        maxLength: 100,
        maxLines: null,
        minLines: 1,
        style: context.cvColors().textFirst.s14W500,
      ),
    );
  }

  Widget getSelectImgListView() {
    return GridView.builder(
        shrinkWrap: true,
        itemCount: screenShotList.length,
        padding: const EdgeInsets.all(0),
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 1,
        ),
        itemBuilder: _itemBuilder);
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    MSXSubmitScreenshotModel model = screenShotList[index];
    return Stack(
      children: [
        InkWell(
          onTap: () {
            if (model.imgFile == null) {
              showActionChooseBottomSheet(context, actions: [
                context.l10n().photograph,
                context.l10n().copytrade_photo_album
              ], itemClicked: (value) {
                switch (value) {
                  case 0:
                    _imagePickerUtil.getImageFromCamera(context, callback: () {
                      (value == 0 ? MSXJCPermission.camera : MSXJCPermission.photos)
                          .permissionSettingPrompt(context);
                    }).then((value) {
                      setListFile(
                          value: value, filePath: value.path, index: index);
                    });
                    break;
                  case 1:
                    _imagePickerUtil.getImageFromGallery().then((value) {
                      setListFile(
                          value: value, filePath: value.path, index: index);
                    });
                    break;
                }
              });
            } else {
              showImgDialog(context: context, filePath: model.imgFile?.path);
            }
          },
          child: Container(
            margin: const EdgeInsets.only(top: 6, right: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: context.cvColors().bgCommonQuaternary,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: context.cvColors().divideSecondLine, width: 1)),
            child: model.imgFile == null
                ? SvgPicture.asset(
                    context.asset(
                        MsximageAsset.assetSvgMsxIdentityAddressUploadIcon,
                        noDark: true),
                    width: 24,
                    height: 24,
                  )
                : Image.file(model.imgFile!),
          ),
        ),
        Positioned(
            right: 0,
            child: Offstage(
              offstage: model.imgFile == null,
              child: InkWell(
                  onTap: () {
                    setState(() {
                      if (screenShotList.length == 1) {
                        screenShotList[0] = MSXSubmitScreenshotModel(null);
                      } else {
                        screenShotList.removeAt(index);
                        bool hasAdd = screenShotList
                            .any((element) => element.imgFile == null);
                        if (!hasAdd) {
                          screenShotList.add(MSXSubmitScreenshotModel(null));
                        }
                      }
                      checkInfoCompleted();
                    });
                  },
                  child: SvgPicture.asset(
                      context.assetNoDark(
                          MsximageAsset.assetSvgMsxCopyTradeDeleteIcon),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcATop))),
            )),
      ],
    );
  }

  void setListFile({File? value, String? filePath, required int index}) {
    uploadFile(file: value, filePath: filePath, index: index);
  }

  Future<void> uploadFile(
      {File? file, String? filePath, required int index}) async {
    if (file == null) {
      return;
    }
    // 校验类型
    MSXLoading.show();
    final canUpload = await _validateAndUpload(file);
    if (!canUpload) {
      MSXLoading.dismiss();
      return;
    }

    MSXIdentityVerificationRepository.uploadFileAddress(filePath).then((value) {
      MSXLoading.dismiss();
      setState(() {
        screenShotList[index] = MSXSubmitScreenshotModel(file, netFilePath: value);
        if (screenShotList.length < 3) {
          screenShotList.add(MSXSubmitScreenshotModel(null));
        }
        checkInfoCompleted();
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  Future<bool> _validateAndUpload(File imageFile) async {
    //  检查文件类型
    final String fileName = imageFile.path.split('/').last;
    final String extension = fileName.split('.').last.toLowerCase();
    if (!_allowedExtensions.contains('.$extension')) {
      XCMToast.message(context.l10n().image_format_incorrect_tip);
      return false; // 停止后续操作
    }

    //  检查文件大小
    final int fileSize = await imageFile.length();
    if (fileSize > _maxFileSizeInBytes) {
      XCMToast.message(context.l10n().picture_cannot_than_3_mb_tip);
      return false;
    }
    return true;
  }

  void checkInfoCompleted() {
    final countryName = MSXStockCheckKYCController().authModel?.countryName ?? '';
    bool ret1 = countryName.isNotEmpty;
    bool ret2 = _controller.text.isNotEmpty;
    bool ret3 =
        screenShotList.filter((element) => element.imgFile != null).isNotEmpty;

    setState(() {
      enable = ret1 && ret2 && ret3;
    });
  }

  // 判断资料提交的步骤有没有都填充好了
  void _submitAddress() {
    final countryCode = MSXStockCheckKYCController().authModel?.countryCode ?? '';
    final countryId = MSXStockCheckKYCController().authModel?.countryId ?? '';

    // 请求
    final addressDetailed = _controller.text;

    List<Map<String, String>> images = screenShotList
        .filter((element) => element.netFilePath != null)
        .map((e) => {'imageUrl': e.netFilePath!})
        .toList();
    MSXLoading.show();
    MSXStocksApi.postAddressHumanAuth(
            countryId: countryId.toInt(),
            countryCode: countryCode,
            addressDetailed: addressDetailed,
            images: images)
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.message(context.l10n().submission_suc_wait_review_tip);
      context.pop();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }
}
