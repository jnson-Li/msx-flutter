import 'dart:io';

import 'package:dotted_border/dotted_border.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_krw/msx_appeal/msx_pay_appeal_controller.dart';
import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';

class MSXPayKrwAppealPage extends StatefulWidget {
  final MSXPayOrderRecordInfoArgs args;

  const MSXPayKrwAppealPage({Key? key, required this.args}) : super(key: key);

  @override
  State<MSXPayKrwAppealPage> createState() => MSX_JuPayKrwAppealPageState();
}

class MSX_JuPayKrwAppealPageState extends State<MSXPayKrwAppealPage> {
  late MSXPayAppealController controller;
  late BuildContext pageContext;
  final MSXPayKrwRepository networkRepository = MSXPayKrwRepository();
  late MSXPayOrderModel? _orderModel;

  final int _maxImages = 9;

  @override
  void initState() {
    super.initState();
    _orderModel = widget.args.orderModel;
    if (Get.isRegistered<MSXPayAppealController>()) {
      controller = Get.find<MSXPayAppealController>(); // 若未懒加载
    } else {
      controller = Get.put(MSXPayAppealController(), permanent: true);
    }
  }

  @override
  void dispose() {
    Get.delete<MSXPayAppealController>(force: true);
    super.dispose();
  }

  ///选择照片
  void takePic() {
    // context = pageContext;
    showActionChooseBottomSheet(context,
        actions: [context.l10n().photograph, context.l10n().copytrade_photo_album],
        itemClicked: (value) {
      switch (value) {
        case 0:
          controller.imagePickerUtil.value.getImageFromCamera(context, callback: () {
            (value == 0 ? MSXJCPermission.camera : MSXJCPermission.photos)
                .permissionSettingPrompt(context);
          }).then((value) {
            setListFile(filePath: value.path, file: value);
          });
          break;
        case 1:
          controller.imagePickerUtil.value.getImageFromGallery().then((value) {
            MSXP2pTemporaryVariables().checkFileType(value.path).then((type) {
              type?.let((self) {
                setListFile(filePath: value.path, file: value);
              });
            });
          });
          break;
      }
    });
  }

  /// 上传图片 不可以大于 10M
  void setListFile({String? filePath, File? file}) {
    if (MSXP2pTemporaryVariables().getFileLength(file: file) > 10) {
      XCMToast.warning(context.l10n().file_max_size_limit.format(['10M']));
      return;
    }

    uploadFile(filePath: filePath);
  }

  void uploadFile({String? filePath}) {
    MSXLoading.show();
    if (filePath != null) {
      networkRepository
          .upLoadFile(filePath: filePath, orderId: _orderModel?.orderId ?? '')
          .then((value) {
        MSXLoading.dismiss();
        if (value is String) {
          controller.uploadImagePaths.add(value);
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    pageContext = context;
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_krw_uploadVoucher,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, kJCScreenUtil.bottomBarHeight),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n().msx_pay_krw_uploadPaymentVoucher,
                        style: context.cvColors().textFirst.s16W500,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.l10n().msx_pay_krw_uploadPaymentNotice,
                        style: context.cvColors().textThird.s12W400,
                      ),
                      const SizedBox(height: 12),

                      // 图片网格
                      _buildImageGrid(context),

                      const SizedBox(height: 12),

                      // 提示信息
                      _buildRequirements(),
                    ],
                  ),
                ),
              ),
            ),

            // 底部提交按钮
            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  // 构建图片网格
  Widget _buildImageGrid(BuildContext context) {
    return Obx(() => GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1,
          ),
          itemCount: controller.uploadImagePaths.length < _maxImages
              ? controller.uploadImagePaths.length + 1
              : controller.uploadImagePaths.length,
          itemBuilder: (context, index) {
            // 显示添加按钮
            if (index == controller.uploadImagePaths.length) {
              return _buildAddButton(context);
            }
            // 显示已选择的图片
            return _buildImageItem(controller.uploadImagePaths[index], index);
          },
        ));
  }

  // 添加按钮
  Widget _buildAddButton(BuildContext context) {
    return InkWell(
        onTap: () {
          takePic();
        },
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: DottedBorder(
            color: context.cvColors().borderStrong,
            // 虚线颜色
            strokeWidth: 1,
            // 虚线宽度
            dashPattern: [4, 3],
            // [实线长度, 间隔长度]
            borderType: BorderType.RRect,
            // 圆角矩形边框
            radius: const Radius.circular(8),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add,
                    size: 24,
                    color: context.cvColors().textThird,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n().msx_pay_upload,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ],
              ),
            ),
          ),
        ));
  }

  // 图片项
  Widget _buildImageItem(String imagePath, int index) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.all(5),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: MSXJCNetWorkImage(imagePath,
                  fit: BoxFit.fill,
                  placeholderWidget: Container(
                    width: 120,
                    height: 120,
                    color: context.cvColors().bgFirst,
                    alignment: Alignment.center,
                    child: Text(
                      context.l10n().pic_is_loading,
                      style: context.h3().copyWith(color: context.cvColors().textThird),
                    ),
                  )),
            ),
          ),
          // 删除按钮
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: () => _removeImage(index),
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: context.cvColors().bgInversePrimary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close,
                  size: 16,
                  color: context.cvColors().bgFirst,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 要求说明
  Widget _buildRequirements() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().msx_pay_krw_paymentVoucherRequirements,
          style: context.cvColors().textError.s12W400,
        ),
        const SizedBox(height: 8),
        _buildRequirementItem('1、${context.l10n().msx_pay_krw_payerName}'),
        _buildRequirementItem('2、${context.l10n().msx_pay_krw_receiverBankAccount}'),
        _buildRequirementItem('3、${context.l10n().msx_pay_krw_transferAmount}'),
        _buildRequirementItem('4、${context.l10n().msx_pay_krw_transferDateTime}'),
        _buildRequirementItem('5、${context.l10n().msx_pay_krw_remarks}'),
      ],
    );
  }

  Widget _buildRequirementItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: context.cvColors().textThird.s12W400,
      ),
    );
  }

  // 底部提交按钮
  Widget _buildSubmitButton() {
    final bool hasImages = controller.uploadImagePaths.isNotEmpty;
    return Column(
      children: [
        Obx(() {
          final bool hasImages = controller.uploadImagePaths.isNotEmpty;
          return InkWell(
              onTap: () async {
                if (hasImages) {
                  MSXLoading.show();
                  final result = await networkRepository.uploadKrwOrderReceipted(
                      _orderModel?.orderId ?? '', controller.uploadImagePaths.join(','), '');
                  MSXLoading.dismiss();
                  if (result == true) {
                    XCMToast.success(context.l10n().msx_card_commit_success);
                    _orderModel?.receiptStatus = 1;
                    context.pop();
                  }
                }
              },
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                decoration: BoxDecoration(
                  color: hasImages
                      ? context.cvColors().bgInversePrimary
                      : context.cvColors().bgDisable,
                  borderRadius: BorderRadius.circular(26),
                ),
                width: double.infinity,
                height: 48,
                alignment: Alignment.center,
                child: Text(
                  context.l10n().submint,
                  style: hasImages
                      ? context.cvColors().textInverseMain.s16W500
                      : context.cvColors().textDisable.s16W500,
                ),
              ));
        }),
        const SizedBox(height: 16),
        Platform.isIOS ? const SizedBox(height: 20) : const SizedBox(height: 0),
      ],
    );
  }

  // 删除图片
  void _removeImage(int index) {
    controller.uploadImagePaths.removeAt(index);
  }
}

// 枚举：图片来源
enum ImageSource {
  camera,
  gallery,
}
