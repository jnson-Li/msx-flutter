// ignore_for_file: file_names

import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

final stopPLTypeProvider = StateProvider((ref) => MSXStopPLType.updown);

enum MSXStopPLType {
  updown, // 涨跌幅%
  pnl, //盈亏
  yield, // 收益率%
  ;

  String getHintText(
    BuildContext context, {
    required bool isBuyLong,
    required bool isProfit,
  }) {
    String res = "";
    switch (this) {
      case MSXStopPLType.updown:
        if (isProfit) {
          res = isBuyLong
              ? context.l10n().futures_increase
              : context.l10n().futures_decrease;
        } else {
          res = isBuyLong
              ? context.l10n().futures_decrease
              : context.l10n().futures_increase;
        }
        break;
      case MSXStopPLType.pnl:
        res = context.l10n().futures_profit_loss;
        break;
      case MSXStopPLType.yield:
        // if (isProfit) {
        //   res = isBuyLong ? context.l10n().futures_take_profit_rate : context.l10n().futures_stop_loss_rate;
        // } else {
        //   res = isBuyLong ? context.l10n().futures_stop_loss_rate : context.l10n().futures_take_profit_rate;
        // }
        res = context.l10n().futures_roi;
        break;
      default:
    }
    return res;
  }

  String getTypeUnit(String coinUnit) {
    if (this == MSXStopPLType.pnl) {
      return coinUnit;
    }
    return "%";
  }
}

///单位设置的弹窗
void showStopPLTypeDialog({
  required BuildContext context,
  required MSXFuturesStopPLTypeDialog dialog,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return dialog;
      });
}

class MSXFuturesStopPLTypeDialog extends ConsumerStatefulWidget {
  const MSXFuturesStopPLTypeDialog({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesStopPLTypeDialogState();
}

class MSX_FuturesStopPLTypeDialogState
    extends ConsumerState<MSXFuturesStopPLTypeDialog> {
  late MSXStopPLType _oldType;

  @override
  void initState() {
    super.initState();
    _oldType = ref.read(stopPLTypeProvider);
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> rowChildren = [
      _rowItemBody(
          type: MSXStopPLType.updown,
          title: "${context.l10n().futures_sliderSortViewChange}%",
          subTitle: context.l10n().futures_up_down_rate_desc),
      _rowItemBody(
          type: MSXStopPLType.pnl,
          title: context.l10n().futures_profit_loss,
          subTitle: context.l10n().futures_profit_loss_desc),
      _rowItemBody(
          type: MSXStopPLType.yield,
          title: "${context.l10n().futures_roi}%",
          subTitle: context.l10n().futures_roi_desc),
    ];

    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Row(
            //   children: [
            //     Expanded(
            //         child: Text(
            //       context.l10n().futures_profit_or_loss_setting,
            //       style: TextStyle(
            //           fontSize: 17, fontWeight: FontWeight.w600, color: context.cvColors().textFirst),
            //     )),
            //     InkWell(
            //       onTap: () {
            //         if (Navigator.of(context).canPop()) {
            //           Navigator.of(context).pop();
            //         }
            //       },
            //       child: Padding(
            //         padding: const EdgeInsets.all(5.0),
            //         child: Image.asset(width: 20, height: 20, context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
            //       ),
            //     )
            //   ],
            // ),
            const MSXCommonDialogHeaderWidget(),
            const SizedBox(
              height: 20,
            ),
            ...rowChildren,
            InkWell(
              onTap: () {
                ref
                    .read(stopPLTypeProvider.notifier)
                    .update((state) => _oldType);
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              child: SafeArea(
                  top: false,
                  child: Container(
                    margin: const EdgeInsets.only(top: 16, bottom: 0),
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgInversePrimary,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      context.l10n().confirm,
                      style: context.cvColors().textInverseMain.s16W500,
                    ),
                  )),
            )
          ],
        ),
      ),
    );
  }

  Widget _rowItemBody(
      {required MSXStopPLType type, String? title, String subTitle = ""}) {
    title ??= type.name;
    return Stack(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(0, 8, 0, 8),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              // border: _oldType != type
              //     ? null
              //     : Border.fromBorderSide(
              //         BorderSide(color: context.cvColors().main, width: 1)),
              border: _oldType != type
                  ? Border.fromBorderSide(BorderSide(
                      color: context.cvColors().borderStrong, width: 1))
                  : Border.fromBorderSide(BorderSide(
                      color: context.cvColors().borderInput, width: 1)),
              color: context.cvColors().bgFirst),
          child: InkWell(
            onTap: () {
              setState(() {
                _oldType = type;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(minHeight: 60),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context
                        .font16()
                        .medium()
                        .copyWith(color: context.cvColors().textFirst),
                  ),
                  if (subTitle.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 4, 6, 0),
                      child: Text(
                        subTitle,
                        style: context
                            .font12()
                            .regular()
                            .copyWith(color: context.cvColors().textSecond),
                      ),
                    ),
                  ]
                ],
              ),
            ),
          ),
        ),
        // if (type == _oldType) ...[
        //   Positioned(
        //     top: 10,
        //     right: 0,
        //     child: SvgPicture.asset(
        //       MsximageAsset.assetSvgMsxIconsStopPlTypeSelect,
        //       width: 23,
        //       colorFilter:
        //           ColorFilter.mode(context.cvColors().main, BlendMode.dstIn),
        //     ),
        //   ),
        // ]
      ],
    );
  }
}
