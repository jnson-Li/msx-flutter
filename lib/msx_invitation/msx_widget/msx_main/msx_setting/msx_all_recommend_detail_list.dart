import 'dart:io';

import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_friend_list_dialog.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_edit_remark_dialog.dart';
import 'package:msx/generated/jc_assets.dart';

///邀请码列表组件
class MSXAllRecommendDetailList extends StatelessWidget {
  final List<MSXInviteCodeListItemModel?> list;

  final VoidCallback callback;

  final _invitationRepository = MSXInvitationRepository();

  MSXAllRecommendDetailList(
      {super.key, required this.list, required this.callback});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: list.length,
        itemBuilder: _itemBuilder);
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final value = list[index];
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";

    return Padding(
      padding: const EdgeInsets.only(top: 13),
      child: Container(
        // margin: const EdgeInsets.symmetric(vertical: 9),
        padding: const EdgeInsets.only(left: 16, right: 16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: value?.isDefault == true
                    ? context.cvColors().textFirst
                    : context.cvColors().borderDefault,
                width: 1)),
        child: Column(children: [
         const SizedBox(
            height: 5,
          ),
          SizedBox(
            height: 48,
            child: Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                Row(
                  children: [
                    Text(value?.inviteCode ?? "--",
                        style: context.font16().copyWith(
                            fontWeight: MSXUIConstants.fontWeight500)),
                    const SizedBox(
                      width: 4,
                    ),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(
                            ClipboardData(text: value?.inviteCode ?? ""));
                        XCMToast.success(context.l10n().copy_success);
                      },
                      child: SvgPicture.asset(
                          context.asset(
                              MsximageAsset.assetSvgMsxInvitationCopyLight),
                          width: 12,
                          height: 12,
                          colorFilter: ColorFilter.mode(
            context.cvColors().textFirst, BlendMode.srcIn),),
                    ),
                  ],
                ),
                Positioned(
                  right: 0,
                  child: _getDoWidget(
                      context, value?.isDefault ?? false, value?.id),
                )
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: Row(
              children: [
                Text(
                  context.l10n().my_and_friend,
                  style: context.font14().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: FontWeight.w400),
                ),
                Expanded(
                    child: Text(
                  "${value?.getSelfRate()} / ${value?.getFriendRate()}",
                  style: context.font14().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500),
                  textAlign: TextAlign.right,
                ))
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: Row(
              children: [
                Text(
                  context.l10n().invitation_link_main,
                  style: context.font14().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: FontWeight.w400),
                ),
                const SizedBox(width: 20),
                Expanded(
                    child: Text(
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  _getRecommendStr(value?.inviteCode, isMajor: true),
                  style: context.font14().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500),
                  textAlign: TextAlign.right,
                )),
                InkWell(
                    onTap: () {
                      //复制推荐链接
                      Clipboard.setData(ClipboardData(
                          text: _getRecommendStr(value?.inviteCode,
                              isMajor: true)));
                      XCMToast.success(context.l10n().copy_success);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(
                          top: 4.0, left: 8.0, bottom: 4.0),
                      child: SvgPicture.asset(
                        context.asset(
                            MsximageAsset.assetSvgMsxInvitationCopyLight),
                        width: 12,
                        height: 12,
                        colorFilter: ColorFilter.mode(
            context.cvColors().textFirst, BlendMode.srcIn),
                      ),
                    )),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  context.l10n().remark,
                  style: context.font14().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: FontWeight.w400),
                ),
                Expanded(
                    child: Text(
                  value?.remark ?? "",
                  style: context.font14().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500),
                  textAlign: TextAlign.right,
                )),
                InkWell(
                  onTap: () {
                    // 设置备注
                    showEditRemarkDialog(
                            context, value?.remark ?? "", value?.id)
                        .then((value) {
                      if (value["needRefresh"] == true) {
                        callback();
                      }
                    });
                  },
                  child: Padding(
                    padding:
                        const EdgeInsets.only(top: 4.0, left: 8.0, bottom: 4.0),
                    child: SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxInvitationInviteRemarkEdit),
                      height: 12,
                      width: 12,
                    ),
                  ),
                )
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: Row(
              children: [
                Text(
                  context.l10n().invitation_num,
                  style: context.font14().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: FontWeight.w400),
                ),
                Expanded(
                    child: Text(
                  value?.inviteNum.toString() ?? "0",
                  style: context.font14().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500),
                  textAlign: TextAlign.right,
                )),
                InkWell(
                  onTap: () {
                    //查看邀请人的列表
                    showFriendDialog(context, value?.inviteCode);
                  },
                  child: Padding(
                    padding:
                        const EdgeInsets.only(top: 4.0, left: 8.0, bottom: 4.0),
                    child: SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxInvitationInviteFriendsIcon),
                      height: 12,
                      width: 12,
                    ),
                  ),
                )
              ],
            ),
          ),
          const SizedBox(
            height: 20,
          ),
        ]),
      ),
    );
  }

  String _getRecommendStr(String? code, {required bool isMajor}) {
    return MSXInvitationUtils.getInvitationUrl(code, isMajor: isMajor);
  }

  void setDefault(BuildContext context, num? id) {
    //设为默认
    _invitationRepository.setDefault(id).then((value) {
      XCMToast.success(context.l10n().success);
      callback();
    }).onError((error, stackTrace) {});
  }

  Widget _getDoWidget(BuildContext context, bool isDefault, num? id) {
    return InkWell(
      onTap: isDefault
          ? null
          : () {
              setDefault(context, id);
            },
      child: Container(
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: isDefault
                ? context.cvColors().main
                : context.cvColors().inputBackground,
            borderRadius: const BorderRadius.all(Radius.circular(3))),
        child: Padding(
          padding:
              const EdgeInsets.only(left: 16.0, right: 16, top: 5, bottom: 5),
          child: Text(
            isDefault
                ? context.l10n().default_text
                : context.l10n().set_default,
            style: context.h5().copyWith(
                fontWeight: MSXUIConstants.fontWeight500,
                fontSize: isDefault
                    ? 12
                    : Platform.isAndroid
                        ? 11
                        : 12,
                color: context.cvColors().textFirst),
          ),
        ),
      ),
    );
  }
}
