import 'package:date_format/date_format.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';

Future showApplyRecordInfo(BuildContext context, List<MSXChannelApply>? applyList) {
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
      padding: const EdgeInsets.only(top: 8, bottom: 8,left: 16,right: 16),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: context.cvColors().bgFirst),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Center(
              child: Container(
                width: 33,
                height: 4,
                decoration: BoxDecoration(
                  color: context.cvColors().borderDefault,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Text(
            context.l10n().apply_records,
            style: context.cvColors().textFirst.s18W500,
          ),
          const SizedBox(
            height: 16,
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
          resultColor = context.cvColors().textWarning;
          break;
        }
      case 1:
        {
          result = context.l10n().partner_jc_apply_auding_success;
          resultColor = context.cvColors().textSuccess;
          break;
        }
      case 2:
        {
          result = context.l10n().partner_jc_apply_auding_failure;
          resultColor = context.cvColors().textError;
          break;
        }
      default:
        break;
    }
    var time = item.time ?? 0;
    var formats = [yyyy, '-', mm, '-', dd, " ", HH, ":", nn, ":", ss];
    var date = DateTime.fromMillisecondsSinceEpoch(time.toInt());
    var dateString = formatDate(date, formats);

    return Container(
      padding: const EdgeInsets.only(top: 16, bottom: 16),
      
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateString,
                  style: context.cvColors().textFirst.s14W400,
                ),
                // 拒绝原因
                Text(
                  item.rejectionReason ?? '',
                  style: context.cvColors().textSecond.s12W400,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const SizedBox(
            width: 12,
          ),

          Container(
            padding: const EdgeInsets.only(left: 5, right: 5),
            decoration: BoxDecoration(
             borderRadius: BorderRadius.circular(3),
             color: resultColor.withOpacity(0.1),
            ),
            child: Text(
              result,
              style: context.h4().apply(color: resultColor),
              textAlign: TextAlign.right,
            ),
          )
          
        ],
      ),
    );
  }
}
