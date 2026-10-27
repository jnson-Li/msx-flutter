import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/cex_copy_trade/msx_repository/msx_copy_futures_repository.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:image_picker/image_picker.dart';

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
        final maxSheetHeight = MediaQuery.of(context).size.height * 0.8;
        return MSXChooseAvatarBottomSheet(
          avatarList: avatarList,
          onClick: onClick,
          selectedUrl: selectedUrl,
          maxHeight: maxSheetHeight,
        );
      });
}

class MSXChooseAvatarBottomSheet extends StatefulWidget {
  const MSXChooseAvatarBottomSheet(
      {super.key, this.avatarList, this.onClick, this.selectedUrl, this.maxHeight});

  /// 头像列表
  final List<String?>? avatarList;

  /// 选中的图片url
  final String? selectedUrl;

  final ValueChanged<String>? onClick;

  /// 弹窗最大高度
  final double? maxHeight;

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
    final sheet = Container(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 5, bottom: 16),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
      child: Column(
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
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(context.l10n().user_center_personal,
                      style: context.cvColors().textFirst.s18W500),

                InkWell(
                  onTap: () {
                    context.popHybrid();
                  },
                  child: Container(
                    height: 32,
                    width: 32,
                    alignment: Alignment.center,
                    
                    child: Icon(Icons.close,
                        size: 22, color: context.cvColors().textFirst),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.all(24),
            child: MSXUserHeadWidget(
              imageUrl: headImg,
              size: 72,
            ),
          ),
          Row(
            children: [
              const SizedBox(width: 16),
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
              const SizedBox(width: 16),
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
              const SizedBox(width: 16),
            ],
          ),
          Container(
              margin: const EdgeInsets.only(top: 24, bottom: 16),
              alignment: Alignment.centerLeft,
              child: Text(context.l10n().choose,
                  style: context.cvColors().textFirst.s14W600)),
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                children: _buildAvatarRows(),
              ),
            ),
          ),
          // const SizedBox(height: 60),
          MSXCommonButton(
            height: 40,
            context.l10n().submint,
            borderRadius: 20,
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
          ),
          const SizedBox(height: 20),
          
          Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().user_center_choose_head_tip.format(
                      ['${MSXUserInfoManager().getUserInfo()?.maxImgTimes ?? 3}']),
                  style: context.cvColors().textSecond.s12W400,
                ),
                Text(
                  '${MSXUserInfoManager().getUserInfo()?.imgTimesRemaining ?? 1}/${MSXUserInfoManager().getUserInfo()?.maxImgTimes ?? 3}',
                  style: context.cvColors().textSecond.s12W400,
                ),
              ]
          ),

          const SizedBox(height: 25),
        ],
      ),
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: widget.maxHeight ?? double.infinity),
      child: sheet,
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

        // 头像单元格：选中时在原有边框基础上，右下角叠加选中标记图标
        Widget avatarWidget = InkWell(
          onTap: () {
            setState(() {
              selecetedIndex = index;
              headImg = avatarList[selecetedIndex];
              updateEnable();
            });
          },
          child: SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 边框容器：选中时显示描边
                Container(
                  width: 56,
                  height: 56,
                  decoration: selecetedIndex == index ? BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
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
                // 选中标记：右下角显示选中圆圈图标
                if (selecetedIndex == index)
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxJupayCurrencySelectedCircle),
                      width: 20,
                      height: 20,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                    ),
                  ),
              ],
            ),
          ),
        );

        rowItems.add(avatarWidget);
      }

      // 如果这一行不足4个，用空的Container填充
      while (rowItems.length < 4) {
        rowItems.add(const SizedBox(width: 56, height: 56));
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

  /// 上传头像文件：上传成功返回图片地址后，先预加载新头像图片，
  /// 加载成功后再执行 setState 更新头像展示，避免头像先切换为加载中状态
  void uploadImg(String img) {
    EasyLoading.show();
    MSXCopyFuturesRepository.uploadFileUserCenter(img).then((valueHeadImg) {
      // 异步回调返回后需确认弹窗仍在页面中，避免销毁后使用 context
      if (!mounted) {
        MSXLoading.dismiss();
        return;
      }
      // 上传结果为空时视为失败，提示错误
      if (valueHeadImg == null || valueHeadImg.isEmpty) {
        XCMToast.error(context.l10n().upload_photo_fial);
        MSXLoading.dismiss();
        return;
      }
      // 使用 CachedNetworkImageProvider 预加载：与 MSXUserHeadWidget 展示头像
      // 使用的缓存一致，文件会写入 flutter_cache_manager 磁盘缓存，
      // 避免用 NetworkImage 预加载到内置 ImageCache 后展示时仍重复下载
      _preloadNewHeadImg(CachedNetworkImageProvider(valueHeadImg), valueHeadImg);
    }).onError((error, stackTrace) {
      if (error is MSXJCBizError) {
        XCMToast.error(error.message);
      } else if (mounted) {
        XCMToast.error(context.l10n().upload_photo_fial);
      }
      MSXLoading.dismiss();
    });
  }

  /// 预加载新头像图片：加载成功后才执行 setState 更新头像展示；
  /// 加载失败不更新头像，仅提示错误并关闭 loading
  void _preloadNewHeadImg(ImageProvider provider, String url) {
    var loadFailed = false;
    precacheImage(
      provider,
      context,
      // precacheImage 的 Future 在加载失败时同样会 complete，
      // 通过 onError 标记失败，避免把失败当成功更新头像
      onError: (error, stackTrace) {
        loadFailed = true;
      },
    ).then((_) {
      // 异步回调返回后需确认弹窗仍在页面中，避免销毁后使用 context 或 setState
      if (!mounted) {
        MSXLoading.dismiss();
        return;
      }
      if (loadFailed) {
        XCMToast.error(context.l10n().upload_photo_fial);
        MSXLoading.dismiss();
        return;
      }
      setState(() {
        headImg = url;
        selecetedIndex = -1;
        updateEnable();
      });
      // 延迟到下一帧渲染完成后再关闭 loading：
      // 保证新头像已经绘制出来（CachedNetworkImage 从预加载缓存中同步取图），
      // 避免 loading 先消失而头像仍是默认占位图，让用户误认为图片未更换
      WidgetsBinding.instance.addPostFrameCallback((_) {
        MSXLoading.dismiss();
      });
    });
  }

  void updateEnable() {
    final imgTimesRemaining =
        MSXUserInfoManager().getUserInfo()?.imgTimesRemaining ?? 0;
    enable = headImg != MSXUserInfoManager().getUserInfo()?.headImgUrl &&
        imgTimesRemaining > 0;
  }
}
