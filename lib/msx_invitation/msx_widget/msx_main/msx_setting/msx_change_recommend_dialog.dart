import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_add_recommend_dialog.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_all_recommend_list.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_all_recommend_list_dialog.dart';


void showSettingDialog(BuildContext context, VoidCallback callback) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXChangeRecommendDialog(callback: callback);
      });
}

class MSXChangeRecommendDialog extends StatefulWidget {
  final VoidCallback callback;

  const MSXChangeRecommendDialog({super.key, required this.callback});

  @override
  State<StatefulWidget> createState() => MSX_ChangeRecommendDialogState();
}

class MSX_ChangeRecommendDialogState extends State<MSXChangeRecommendDialog> {
  List<MSXInviteCodeListItemModel?> _list = [];

  final _invitationRepository = MSXInvitationRepository();

  @override
  void initState() {
    super.initState();
    _getInviteCodeList();
  }

  void _getInviteCodeList() {
    _invitationRepository.getInviteCodeList().then((value) {
      setState(() {
        value?.items?.let((self) {
          _list = self;
        });
      });
    }).onError((error, stackTrace) {});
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
                  context.l10n().all_commend,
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
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: Stack(
                children: [
                  Text(context.l10n().referrer_id,
                      style: context.font14().copyWith(
                        color: context.cvColors().textSecond,
                        fontWeight: FontWeight.w400,
                      )
                  ),
                  Positioned(
                    right: 0,
                    child: Text(
                      context.l10n().conversion_scale,
                      style: context.font14().copyWith(
                        color: context.cvColors().textSecond,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  )
                ],
              ),
            ),
            Expanded(child: MSXAllRecommendList(list: _list)),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  context
                      .l10n()
                      .created_num_and_remaining_num
                      .format([listSize, size]),
                  style: context.h8().copyWith(
                    color: context.cvColors().textThird,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
            const SizedBox(
              height: 16,
            ),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      // 编辑
                      showAllRecommendDialog(context, () {
                        _getInviteCodeList();
                        widget.callback();
                      }).then((value) {
                        if (value["needRefresh"] == true) {
                          _getInviteCodeList();
                        }
                      });
                    },
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          color:context.cvColors().bgSecond),
                      child: Text(
                        context.l10n().jc_edit,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: context.h7().copyWith(
                            color: context.cvColors().textFirst
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                    child: InkWell(
                      onTap: _list.length == 20
                          ? null
                          : () {
                        showAddDialog(
                            context, _list.last?.selfCommissionRate ?? 0)
                            .then((value) {
                          if (value["needRefresh"] == true) {
                            _getInviteCodeList();
                          }
                        });
                      },
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            color: _list.length == 20
                                ? context.cvColors().textFirst.withValues(alpha: 0.2)
                                : context.cvColors().textFirst),
                        child: Text(
                          context.l10n().otc_add_pay_method_add_text,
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
                    ))
              ],
            )
          ],
        ),
      ),
    );
  }
}
