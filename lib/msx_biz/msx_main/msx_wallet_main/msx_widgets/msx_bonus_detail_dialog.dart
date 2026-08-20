import 'dart:io';

import 'package:intl/intl.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_table_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXBonusDetailPage extends ConsumerStatefulWidget {
  const MSXBonusDetailPage({Key? key, this.data}) : super(key: key);

  final List<MSXFuturesTrialFund>? data;

  @override
  ConsumerState<MSXBonusDetailPage> createState() => MSXBonusDetailPageState();
}

class MSXBonusDetailPageState extends ConsumerState<MSXBonusDetailPage> {
  @override
  Widget build(BuildContext context) {
    List<List<String>> rowsData = [];
    for (var item in widget.data!) {
      rowsData.add([
        "${item.bonus} ${item.currency?.toUpperCase()}",
        "${(item.disRate!.decimal * 100.decimal).toString().toPercentsString(mode: MSXRoundingMode.truncate, scale: 0)}%",
        (DateFormat('yyyy-MM-dd HH:mm:ss')
            .format(DateTime.fromMillisecondsSinceEpoch(item.expireTime ?? 0)))
      ]);
    }
    var textStyle = context.h4().copyWith(
        color: context.cvColors().textFirst,
        fontWeight: MSXFontWeightXT.medium);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height / 3 * 2, // 设置最大高度
      ),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        color: context.cvColors().bgFirst,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 24, 16, Platform.isAndroid ? 20 : 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n().trial_bonus_detail,
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: context.cvColors().textFirst),
                  ),
                ),
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: Image.asset(
                      width: 20,
                      height: 20,
                      context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                ),
              ],
            ),
            const SizedBox(
              height: 23,
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  MSXJCTableWidget(
                    rowHeight: 45,
                    headerBgColor: context.cvColors().bgFirst,
                    headers: [
                      MSXJCTableHeader(
                          title: context.l10n().futures_contract_bill),
                      MSXJCTableHeader(title: context.l10n().deduction_ratio),
                      MSXJCTableHeader(
                          title: context.l10n().spot_lock_time_expired),
                    ],
                    rows: rowsData,
                    headerStyle: textStyle,
                    rowStyle: textStyle,
                    isChangeRowBg: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


bool isBottomSheetOpen = false;

void showBonusDetailDialog({
  required BuildContext context,
  List<MSXFuturesTrialFund>? data,
}) {
  if (!isBottomSheetOpen) {
    isBottomSheetOpen = true;
    showModalBottomSheet(
        isScrollControlled: true,
        isDismissible: true,
        context: context,
        barrierColor: context.cvColors().toastBackground,
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
        builder: (context) {
          return MSXBonusDetailPage(data: data);
        }).whenComplete(() {
      // 当底部弹出框关闭时，将标志位设置为false
      isBottomSheetOpen = false;
    });
  }
}

