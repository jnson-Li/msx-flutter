import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:flutter_svg/svg.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_add_recommend_dialog.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_all_recommend_detail_list.dart';
import 'package:msx/generated/jc_assets.dart';

///全部推荐的列表，可以修改的
Future showAllRecommendDialog(BuildContext context, VoidCallback callback,
    {MSXProfileInfo? profileInfo}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXRecommendListEditDialog(
            callback: callback, profileInfo: profileInfo);
      });
}

class MSXRecommendListEditDialog extends StatefulWidget {
  final VoidCallback callback;

  /// 用户返佣信息，透传给新建方案弹窗展示返佣基数
  final MSXProfileInfo? profileInfo;

  const MSXRecommendListEditDialog(
      {super.key, required this.callback, this.profileInfo});

  @override
  State<StatefulWidget> createState() => MSX_RecommendListEditState();
}

class MSX_RecommendListEditState extends State<MSXRecommendListEditDialog> {
  List<MSXInviteCodeListItemModel?> _list = [];

  final _invitationRepository = MSXInvitationRepository();

  @override
  void initState() {
    super.initState();
    _getInviteCodeList();
  }

  /// 拉取邀请码列表；失败提示由请求层统一弹出，这里保留已有列表并记录上下文；弹窗关闭后不再刷新
  void _getInviteCodeList() {
    _invitationRepository.getInviteCodeList().then((value) {
      if (!mounted) return;
      setState(() {
        value?.items?.let((self) {
          _list = self;
        });
      });
    }).onError((error, stackTrace) {
      debugPrint("邀请码列表加载失败 errorType=${error.runtimeType}");
    });
  }

  @override
  Widget build(BuildContext context) {
    var screenHeight = MediaQuery.of(context).size.height;
    var size = _list.isEmpty ? "20" : (20 - _list.length).toString();
    final listSize = _list.length.toString();
    return Container(
      height: screenHeight * 0.8,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 6, 20, Platform.isAndroid ? 20 : 32),
        child: Column(
          children: [
            Center(
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                width: 33,
                height: 4,
              ),
            ),
            const SizedBox(height: 16),
            // 标题和关闭按钮
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().invitation_update_recommend_setting,
                  style: context.h10().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: Icon(
                    Icons.close,
                    size: 24,
                    color: context.cvColors().textFirst,
                  ),
                ),
              ],
            ),
            Expanded(
                child: MSXAllRecommendDetailList(
                  list: _list,
                  isPartner: widget.profileInfo?.isPartner == true,
                  callback: () {
                    _getInviteCodeList();
                    widget.callback();
                  },
                )),
            Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    // "${context.l10n().remaining_num_commend}$size",
                    context
                        .l10n()
                        .created_num_and_remaining_num
                        .format([listSize, size]),
                    style: context.h4().copyWith(
                      color: context.cvColors().textThird
                    ),
                  ),
                )),
            const SizedBox(height: 16),
            InkWell(
              onTap: _list.length == 20
                  ? null
                  : () {
                showAddDialog(
                    context, _list.isEmpty ? null : _list.last,
                    profileInfo: widget.profileInfo)
                    .then((value) {
                  // 点关闭或下滑收起时返回 null，只有新增成功才刷新
                  if (value is Map && value["needRefresh"] == true) {
                    widget.callback();
                    _getInviteCodeList();
                  }
                });
              },
              child: Container(
                height: 48,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: _list.length == 20
                        ? context.cvColors().textFirst.withValues(alpha: 0.2)
                        : context.cvColors().textFirst),
                child: AutoSizeText(
                  context.l10n().add_new_commend,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 16,
                      color: _list.length == 20
                          ? context.cvColors().textFirst
                          : context.cvColors().textInverseMain,
                      fontWeight: MSXFontWeightXT.medium),
                ),
              ),
            ).intoContainer(width: double.infinity)
          ],
        ),
      ),
    );
  }
}
