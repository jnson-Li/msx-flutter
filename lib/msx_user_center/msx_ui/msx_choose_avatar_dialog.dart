import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/cex_copy_trade/msx_repository/msx_copy_futures_repository.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:image_picker/image_picker.dart';
import 'package:screenshot/screenshot.dart';

/// 选择默认头像弹框
Future showAvatarBottomSheet(
    {required BuildContext context,
    List<String?>? avatarList,
    String? selectedUrl,
    ValueChanged<String>? onClick}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: true,
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXChooseAvatarBottomSheet(
          avatarList: avatarList,
          onClick: onClick,
          selectedUrl: selectedUrl,
        );
      });
}

class MSXChooseAvatarBottomSheet extends StatefulWidget {
  const MSXChooseAvatarBottomSheet(
      {super.key, this.avatarList, this.onClick, this.selectedUrl});

  /// 头像列表
  final List<String?>? avatarList;

  /// 选中的图片url
  final String? selectedUrl;

  final ValueChanged<String>? onClick;

  @override
  State<MSXChooseAvatarBottomSheet> createState() =>
      MSX_ChooseAvatarBottomSheetState();
}

class MSX_ChooseAvatarBottomSheetState extends State<MSXChooseAvatarBottomSheet> {
  int selecetedIndex = -1;
  String? headImg = MSXUserInfoManager().getUserInfo()?.headImgUrl;

  final MSXImagePickerUtil _imagePickerUtil = MSXImagePickerUtil();

  bool enable = false;

  @override
  void initState() {
    var index = widget.avatarList?.indexWhere((e) {
          return e == widget.selectedUrl;
        }) ?? -1;
    selecetedIndex = index;
    super.initState();
    updateEnable();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 0, bottom: 16),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
      child: Column(
        // mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 3,
            margin: const EdgeInsets.only(top: 6, bottom: 3),
            decoration: BoxDecoration(
              color: context.cvColors().borderSubtle,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 8),
              child: Text(context.l10n().user_center_personal,
                  style: context.cvColors().textFirst.s18W600),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: MSXUserHeadWidget(
              imageUrl: headImg,
              size: 72,
            ),
          ),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    systemPhoto(0);
                  },
                  child: Container(
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: context.cvColors().bgSecond,
                    ),
                    child: Text(context.l10n().photo,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: InkWell(
                  onTap: () {
                    systemPhoto(1);
                  },
                  child: Container(
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: context.cvColors().bgSecond,
                    ),
                    child: Text(context.l10n().album_selection,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ),
              ),
            ],
          ),
          Container(
              margin: EdgeInsets.only(top: 24, bottom: 16),
              alignment: Alignment.centerLeft,
              child: Text(context.l10n().choose,
                  style: context.cvColors().textFirst.s14W600)),
          Expanded(
            child: SingleChildScrollView(
              physics: ClampingScrollPhysics(),
              child: Column(
                children: _buildAvatarRows(),
              ),
            ),
          ),
          SizedBox(height: 40),
          Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().user_center_choose_head_tip.format(
                      ['${MSXUserInfoManager().getUserInfo()?.maxImgTimes ?? 3}']),
                  style: context.cvColors().textSecond.s12W400,
                ),
                Text(
                  '${'${MSXUserInfoManager().getUserInfo()?.imgTimesRemaining ?? 1}/${MSXUserInfoManager().getUserInfo()?.maxImgTimes ?? 3}'}',
                  style: context.cvColors().textSecond.s12W400,
                ),
              ]
          ),
          SizedBox(height: 10),
          MSXCommonButton(
            height: 40,
            context.l10n().submint,
            enable: enable,
            enableBackgroundColor: context.cvColors().bgInversePrimary,
            disableBackgroundColor: context.cvColors().bgDisable,
            enableTextColor: context.cvColors().textInverseMain,
            disableTextColor: context.cvColors().textDisable,
            onTap: () {
              if (headImg?.isEmpty ?? true) {
                context.popHybrid();
                return;
              }
              widget.onClick?.call(headImg!);
              context.popHybrid();
            },
          )
        ],
      ),
    );
  }

  /// 默认头像
  List<Widget> _buildAvatarRows() {
    final avatarList = widget.avatarList ?? [];
    final rows = <Widget>[];

    for (int i = 0; i < avatarList.length - 1; i += 4) {
      final rowItems = <Widget>[];

      for (int j = 0; j < 4 && (i + j) < avatarList.length; j++) {
        final index = i + j;

        Widget avatarWidget = InkWell(
          onTap: () {
            setState(() {
              selecetedIndex = index;
              headImg = avatarList[selecetedIndex];
              updateEnable();
            });
          },
          child: Container(
            width: 56,
            height: 56,
            decoration: selecetedIndex == index ? BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: context.cvColors().textFirst,
                width: 1,
              )
            ): null,
            child: MSXUserHeadWidget(
              imageUrl: avatarList[index],
              size: 56,
            ),
          ),
        );

        rowItems.add(avatarWidget);
      }

      // 如果这一行不足4个，用空的Container填充
      while (rowItems.length < 4) {
        rowItems.add(Container(width: 56, height: 56));
      }

      rows.add(
        Container(
          margin: EdgeInsets.only(bottom: i + 4 < avatarList.length ? 20 : 0),
          child: Row(
            children: [
              // 第一列：靠左
              rowItems[0],
              // 中间区域：平分剩余空间
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    rowItems[1],
                    rowItems[2],
                  ],
                ),
              ),
              // 第四列：靠右
              rowItems[3],
            ],
          ),
        ),
      );
    }

    return rows;
  }

  void systemPhoto(int index) {
    _imagePickerUtil
        .getImageToCrop(
      titleBgColor: const Color(0xFF262626),
      callback: () {
        (index == 0 ? MSXJCPermission.camera : MSXJCPermission.photos)
            .permissionSettingPrompt(context);
      },
      imageSource: index == 0 ? ImageSource.camera : ImageSource.gallery,
      toolbarTitle: context.l10n().cropping,
      doneButtonTitle: context.l10n().finish,
      cancelButtonTitle: context.l10n().cancel,
    )
        .then((value) {
      if (value == null) {
        return;
      }
      uploadImg(value);
    });
  }

  /// 上传头像文件
  void uploadImg(String img) {
    EasyLoading.show();
    MSXCopyFuturesRepository.uploadFileUserCenter(img).then((valueHeadImg) {
      setState(() {
        headImg = valueHeadImg;
        selecetedIndex = -1;
        updateEnable();
      });
      MSXLoading.dismiss();
    }).onError((error, stackTrace) {
      if (error is MSXJCBizError) {
        XCMToast.error(error.message);
      } else {
        XCMToast.error(context.l10n().upload_photo_fial);
      }
      MSXLoading.dismiss();
    });
  }

  void updateEnable() {
    final imgTimesRemaining =
        MSXUserInfoManager().getUserInfo()?.imgTimesRemaining ?? 0;
    enable = headImg != MSXUserInfoManager().getUserInfo()?.headImgUrl &&
        imgTimesRemaining > 0;
  }
}
