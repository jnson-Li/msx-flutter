import 'dart:io';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/generated/jc_assets.dart';

Future showApplyFailDialog(BuildContext context, String remark) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        //防止键盘遮挡输入框和dialog
        return MSXApplyFailDialog(remark);
      });
}


class MSXApplyFailDialog extends StatefulWidget {

  String remark;

  @override
  State<MSXApplyFailDialog> createState() => MSXApplyFailDialogState();

  MSXApplyFailDialog(this.remark);
}

class MSXApplyFailDialogState extends State<MSXApplyFailDialog> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child:
          Padding(
            padding: EdgeInsets.fromLTRB(20,6,20, Platform.isAndroid ? 20 : 32),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        Center(
                          child: SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                            width: 33,
                            height: 4,
                          ),
                        ),
                        Center(
                          child: Text(
                              context.l10n().partner_jc_apply_dialog_fail_title,
                              style:context.h10().copyWith(
                                  height: 2.8,
                                  color: context.cvColors().textFirst)),
                        ),
                        const SizedBox(
                          height: 12,
                        ),
                      ],
                    ),

                ),
                Text(context.l10n().partner_jc_apply_dialog_fail_hint,
                    style: context.font16().copyWith(
                      height: 1.4
                    ),),
                SizedBox(height: 12,),
                Container(
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: context.cvColors().bgCommonQuaternary),
                  child: SizedBox(
                    width: MediaQuery.of(context).size.width,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.l10n().remark,
                            style: context.h4().copyWith(
                              color: context.cvColors().textThird,
                              fontWeight: MSXUIConstants.fontWeight400,
                            ),
                          ),
                          SizedBox(height: 4,),
                          Text(widget.remark,
                            style: context.h4().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: MSXUIConstants.fontWeight500
                            ),
                          )
                        ],
                      ),
                      ),
                  ),
                ),
                SizedBox(height: 16,),
                InkWell(
                  onTap: (){
                    MSXInvitationUtils.getApplyH5Url();
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    // padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 16),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(1000),
                        color: context.cvColors().main),
                    child: Center(
                      child: Text(
                        context.l10n().copytrade_resubmit,
                        style: context.font15().copyWith(
                            color: context.cvColors().textWhite,
                            fontWeight: MSXUIConstants.fontWeight500
                        ),
                      ),
                    ),
                  ).intoSizedBox(height: 48),
                )

              ],
            ),
      ),
    );
  }
}
