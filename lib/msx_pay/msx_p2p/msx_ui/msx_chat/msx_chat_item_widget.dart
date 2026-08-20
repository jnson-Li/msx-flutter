import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:intl/intl.dart';

import 'package:msx/cex_copy_trade/msx_widget/msx_show_img_alert.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_play_video_alert.dart';

class MSXChatItemWidget extends StatelessWidget {
  const MSXChatItemWidget({super.key, this.model});

  final MSXP2pMessageItem? model;

  @override
  Widget build(BuildContext context) {
    switch (model?.type) {
      case 1:
        return Stack(
          children: [
            Visibility(
                visible: model?.receiveUserId.toString() != '0' &&
                    model?.sendUserId.toString() != '0' &&
                    model?.sendUserId.toString() != MSXUserInfoManager().userId &&
                    model?.type == 1,
                child: _leftMessage(context, content: model?.contentStr)),
            Visibility(
                visible: model?.receiveUserId.toString() != '0' &&
                    model?.sendUserId.toString() != '0' &&
                    model?.sendUserId.toString() == MSXUserInfoManager().userId &&
                    model?.type == 1,
                child: _rightMessage(context, content: model?.contentStr)),
            Visibility(
                visible: model?.receiveUserId.toString() == '0' ||
                    model?.sendUserId.toString() == '0',
                child: _systemWidget(context,
                    time: DateFormat('yyyy-MM-dd HH:mm:ss').format(
                        DateTime.fromMillisecondsSinceEpoch(
                            model?.createTime ?? 0)),
                    content: model?.contentStr))
          ],
        );
      case 2:
        return Stack(
          children: [
            Visibility(
                visible:
                    model?.sendUserId.toString() != MSXUserInfoManager().userId &&
                        model?.type == 2,
                child: _leftImg(context, content: model?.contentStr)),
            Visibility(
                visible:
                    model?.sendUserId.toString() == MSXUserInfoManager().userId &&
                        model?.type == 2,
                child: _rightImg(context, content: model?.contentStr)),
          ],
        );
      case 3:
        return Stack(
          children: [
            Visibility(
                visible:
                    model?.sendUserId.toString() != MSXUserInfoManager().userId &&
                        model?.type == 3,
                child: _leftVideo(
                  context,
                )),
            Visibility(
                visible:
                    model?.sendUserId.toString() == MSXUserInfoManager().userId &&
                        model?.type == 3,
                child: _rightVideo(
                  context,
                )),
          ],
        );
      default:
        return Container();
    }
  }

  Widget _leftMessage(BuildContext context, {String? content}) {
    return Container(
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(top: 10),
      constraints: const BoxConstraints(maxWidth: 290),
      decoration: BoxDecoration(
          color: context.cvColors().mainA40,
          borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(6),
              topRight: Radius.circular(6),
              bottomRight: Radius.circular(6))),
      child: Text(content ?? '', style: context.font16()),
    );
  }

  Widget _leftVideo(
    BuildContext context,
  ) {
    return InkWell(
        onTap: () {
          playVideoDialog(context, filePath: model?.contentStr);
        },
        child: Container(
          margin: const EdgeInsets.only(top: 20),
          child: Container(
            width: 160,
            margin: const EdgeInsets.only(top: 20),
            constraints: const BoxConstraints(maxHeight: 210),
            child: Stack(
              children: [
                model?.videoThumb.isNotNullOrEmpty == true
                    ? Image.file(
                        File(model?.videoThumb ?? ''),
                        fit: BoxFit.fill,
                        width: 160,
                      )
                    : Container(
                        width: 160,
                        constraints: const BoxConstraints(maxHeight: 210),
                        child: Text(
                          context.l10n().k_line_data_loading,
                          style: context.h3(),
                        ),
                      ),
                Center(
                  child: Image.asset(
                    context.asset(MsximageAsset.assetPngMsxIdentityVideoPlay,
                        noDark: true),
                    width: 60,
                    height: 60,
                  ),
                ),
              ],
            ),
          ),
        ));
  }

  Widget _rightVideo(
    BuildContext context,
  ) {
    return InkWell(
      onTap: () {
        playVideoDialog(context, filePath: model?.contentStr);
      },
      child: Container(
        margin: const EdgeInsets.only(top: 20),
        alignment: Alignment.centerRight,
        child: Container(
          width: 160,
          margin: const EdgeInsets.only(top: 20),
          alignment: Alignment.center,
          child: Stack(
            children: [
              model?.videoThumb.isNotNullOrEmpty == true
                  ? Image.file(
                      File(model?.videoThumb ?? ''),
                      fit: BoxFit.fill,
                      width: 160,
                    )
                  : Container(
                      width: 160,
                      alignment: Alignment.center,
                      constraints: const BoxConstraints(maxHeight: 210),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 90),
                        child: Text(
                          context.l10n().k_line_data_loading,
                          style: context.h3(),
                        ),
                      ),
                    ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Image.asset(
                    context.asset(MsximageAsset.assetPngMsxIdentityVideoPlay,
                        noDark: true),
                    width: 60,
                    height: 60,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _leftImg(BuildContext context, {String? content}) {
    return InkWell(
      onTap: () {
        showImgDialog(context: context, filePath: content, isNetPath: true);
      },
      child: content.isNullOrEmpty
          ? Container()
          : Container(
              width: 160,
              margin: const EdgeInsets.only(top: 20),
              constraints: const BoxConstraints(maxHeight: 210),
              child: MSXJCNetWorkImage(content ?? '',
                  placeholderWidget: Container(
                    width: 160,
                    height: 210,
                    color: context.cvColors().bgFirst,
                    alignment: Alignment.center,
                    child: Text(
                      context.l10n().pic_is_loading,
                      style: context.h3().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                  )),
            ),
    );
  }

  Widget _rightImg(BuildContext context, {String? content}) {
    return InkWell(
      onTap: () {
        showImgDialog(context: context, filePath: content, isNetPath: true);
      },
      child: content.isNullOrEmpty
          ? Container()
          : Container(
              margin: const EdgeInsets.only(top: 20),
              alignment: Alignment.centerRight,
              child: Container(
                width: 160,
                constraints: const BoxConstraints(maxHeight: 210),
                child: MSXJCNetWorkImage(content ?? '',
                    placeholderWidget: Container(
                      width: 160,
                      height: 210,
                      color: context.cvColors().bgFirst,
                      alignment: Alignment.center,
                      child: Text(
                        context.l10n().pic_is_loading,
                        style: context.h3().copyWith(
                            color: context.cvColors().textDisable),
                      ),
                    )),
              ),
            ),
    );
  }

  Widget _rightMessage(BuildContext context, {String? content}) {
    return Container(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.all(10),
        margin: const EdgeInsets.only(top: 10),
        constraints: const BoxConstraints(maxWidth: 290),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(6),
                bottomLeft: Radius.circular(6))),
        child: Text(content ?? '', style: context.font16()),
      ),
    );
  }

  Widget _systemWidget(BuildContext context, {String? time, String? content}) {
    return Container(
      alignment: Alignment.center,
      child: Column(
        children: [
          const SizedBox(
            height: 8,
          ),
          Text(
            time ?? '',
            style: context.font12(),
          ),
          const SizedBox(
            height: 10,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: BorderRadius.circular(5)),
            child: Text(content ?? '',
                style: context.font12().copyWith(
                    color: context.cvColors().textSecond)),
          ),
        ],
      ),
    );
  }
}
