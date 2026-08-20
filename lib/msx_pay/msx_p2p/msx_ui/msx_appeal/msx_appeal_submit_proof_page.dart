import 'dart:io';

import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/cex_copy_trade/msx_widget/msx_show_img_alert.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/generated/jc_assets.dart';

///提交申诉材料页面
class MSXAppealSubmitProofPage extends StatefulWidget {
  const MSXAppealSubmitProofPage({super.key, required this.id});

  final String id;

  @override
  State<StatefulWidget> createState() {
    return MSXAppealSubmitProofPageState();
  }
}

class MSXAppealSubmitProofPageState extends State<MSXAppealSubmitProofPage> {
  final TextEditingController _controller = TextEditingController();

  ///上传截图的列表
  List<MSXSubmitScreenshotModel> screenShotList = [MSXSubmitScreenshotModel(null)];

  final MSXImagePickerUtil _imagePickerUtil = MSXImagePickerUtil();

  final _identityRepository = MSXIdentityVerificationRepository();

  final MSXP2pRepository _otcRepository = MSXP2pRepository();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().otc_appeal_detail_submit_proof,
      ),
      body: SafeArea(
        child: _getBody(context),
      ),
    );
  }

  Widget _getBody(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n().otc_appeal_detail_submit_proof_dec,
                      style: context.h3().copyWith(
                          color: context.cvColors().textDisable)),
                  const SizedBox(
                    height: 12,
                  ),
                  Container(
                    height: 158,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: context.cvColors().inputBackground,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: TextField(
                        style: context.h2().copyWith(
                            color: context.cvColors().textFirst),
                        controller: _controller,
                        maxLines: null,
                        textAlign: TextAlign.start,
                        cursorColor: context.cvColors().main,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.all(0),
                          isCollapsed: true,
                          border: InputBorder.none,
                        )),
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  Text(context.l10n().otc_appeal_detail_submit_proof_upload_tips,
                      style: context.h3().copyWith(
                          color: context.cvColors().textDisable)),
                  const SizedBox(
                    height: 12,
                  ),
                  GridView.builder(
                      shrinkWrap: true,
                      itemCount: screenShotList.length,
                      padding: const EdgeInsets.all(0),
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: 1,
                      ),
                      itemBuilder: _itemBuilder)
                ],
              ),
            )),
            InkWell(
              onTap: () {
                if (_controller.text.toString().isNotEmpty &&
                    screenShotList
                        .filter((element) => element.netFilePath != null)
                        .isNotEmpty) {
                  submitAppealproof();
                }
              },
              child: Container(
                height: 40,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: _controller.text.toString().isNotEmpty &&
                            screenShotList
                                .filter((element) => element.netFilePath != null)
                                .isNotEmpty
                        ? context.cvColors().main
                        : context.cvColors().mainA40,
                    borderRadius: BorderRadius.circular(5)),
                child: Text(
                  context.l10n().submint,
                  style: context.h2().copyWith(
                        color: context.cvColors().textBlack,
                        fontWeight: MSXFontWeightXT.medium2,
                      ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  //申请成为带单员
  void submitAppealproof() {
    String images = screenShotList
        .filter((element) => element.netFilePath != null)
        .map((e) => e.netFilePath)
        .joinToString(separator: ',');
    MSXLoading.show();
    _otcRepository
        .submitAppealproof(
            appealId: widget.id,
            message: _controller.text.toString(),
            images: images)
        .then((value) {
      MSXLoading.dismiss();
      if (value != null) {
        context.popHybrid();
      }
    }).onError((error, stackTrace) => MSXLoading.dismiss());
  }

  void setListFile({File? value, String? filePath, required int index}) {
    uploadFile(file: value, filePath: filePath, index: index);
  }

  void uploadFile({File? file, String? filePath, required int index}) {
    MSXLoading.show();
    if (filePath != null) {
      _identityRepository.upLoadFile(filePath: filePath).then((value) {
        MSXLoading.dismiss();
        setState(() {
          screenShotList[index] =
              MSXSubmitScreenshotModel(file, netFilePath: value);
          if (screenShotList.length < 5) {
            screenShotList.add(MSXSubmitScreenshotModel(null));
          }
        });
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    }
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
                color: context.cvColors().inputBackground,
                borderRadius: BorderRadius.circular(3)),
            child: model.imgFile == null
                ? SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxCopyAddIcon))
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
                      }
                    });
                  },
                  child: SvgPicture.asset(context
                      .asset(MsximageAsset.assetSvgMsxCopyTradeDeleteIcon))),
            )),
      ],
    );
  }
}
