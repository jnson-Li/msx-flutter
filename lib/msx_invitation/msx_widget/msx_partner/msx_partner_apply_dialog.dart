import 'package:date_format/date_format.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';

Future showApplyInfo(BuildContext context, List<MSXChannelApply>? applyList) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXShowApplyInfoListDialog(
          applyList: applyList,
        );
      });
}

// ignore: must_be_immutable
class MSXShowApplyInfoListDialog extends StatefulWidget {
  List<MSXChannelApply>? applyList;
  MSXShowApplyInfoListDialog({super.key, required this.applyList});

  @override
  State<StatefulWidget> createState() {
    return MSX_ShowApplyInfoListDialog();
  }
}

class MSX_ShowApplyInfoListDialog extends State<MSXShowApplyInfoListDialog> {
  @override
  Widget build(BuildContext context) {
    var screenHight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHight * 0.5,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: context.cvColors().bgFirst),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 20, right: 16),
            child: Row(
              children: [
                Expanded(
                    child: Text(
                  // context.l10n().partner_jc_apply_look_result, //
                  context.l10n().apply_records,
                  style: context.h2(),
                )),
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: Image.asset(
                      width: 20,
                      height: 20,
                      context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                )
              ],
            ),
          ),
          Container(
            height: 40,
            padding: const EdgeInsets.only(left: 16, top: 20, right: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().partner_jc_apply_time, //
                  style: context.h4(),
                ),
                Text(
                  context.l10n().partner_jc_apply_look_result, //
                  style: context.h4(),
                ),
                Text(
                  context.l10n().partner_jc_apply_remark, //
                  style: context.h4(),
                )
              ],
            ),
          ),
          Expanded(
              child: ListView(
            children: getApplyList(),
          )),
        ],
      ),
    );
  }

  List<Widget> getApplyList() {
    List<Widget> list = [];
    widget.applyList?.forEach((element) {
      list.add(_bulidItemList(element));
    });
    return list;
  }

  Widget _bulidItemList(MSXChannelApply item) {
    String result = '';
    Color resultColor = context.cvColors().blue;
    int auditStatus = item.auditStatus ?? 0;
    switch (auditStatus) {
      case 0:
        {
          result = context.l10n().partner_jc_apply_auding;
          resultColor = context.cvColors().main;
          break;
        }
      case 1:
        {
          result = context.l10n().partner_jc_apply_auding_success;
          resultColor = context.cvColors().green;
          break;
        }
      case 2:
        {
          result = context.l10n().partner_jc_apply_auding_failure;
          resultColor = context.cvColors().red;
          break;
        }
      default:
        break;
    }
    var time = item.time ?? 0;
    var formats = [yyyy, '-', mm, '-', dd, " ", HH, ":", nn, ":", ss];
    var date = DateTime.fromMillisecondsSinceEpoch(time.toInt());
    var dateString = formatDate(date, formats);
    var screenWidth = MediaQuery.of(context).size.width;

    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 8),
      // height: 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: (screenWidth - 32) * 0.35,
            child: Text(
              dateString,
              style: context
                  .h4()
                  .apply(color: context.cvColors().textFirst),
              maxLines: 2,
            ),
          ),
          Text(
            result,
            style: context.h4().apply(color: resultColor),
          ),
          SizedBox(
            width: (screenWidth - 32) * 0.3,
            child: Text(
              item.rejectionReason ?? '',
              style: context.h4(),
              textAlign: TextAlign.right,
            ),
          )
        ],
      ),
    );
  }
}
