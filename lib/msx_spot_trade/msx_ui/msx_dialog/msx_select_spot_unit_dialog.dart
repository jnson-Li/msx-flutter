import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

void showUnitSelectDialog(BuildContext context,
    {required String initUnit,
    required String unit1,
    required String unit2,
    ValueChanged<int>? onClick}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_8))),
      builder: (context) {
        return MSXUnitSelectDialog(
            initUnit: initUnit, unit1: unit1, unit2: unit2, onClick: onClick);
      });
}

class MSXUnitSelectDialog extends StatefulWidget {
  const MSXUnitSelectDialog(
      {super.key,
      required this.initUnit,
      required this.unit1,
      required this.unit2,
      this.onClick});

  final String initUnit;
  final String unit1;
  final String unit2;

  ///
  final ValueChanged<int>? onClick;

  @override
  State<StatefulWidget> createState() => MSXUnitSelectDialogState();
}

class MSXUnitSelectDialogState extends State<MSXUnitSelectDialog> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
            child: Padding(
                padding: EdgeInsets.fromLTRB(
                  MSXUIConstants.px_20,
                  0,
                  MSXUIConstants.px_20,
                  MediaQuery.of(context).padding.bottom + MSXUIConstants.px_20,
                ),
                child: Column(
                  children: [
                    MSXCommonDialogHeaderWidget(
                      title: context.l10n().futures_unit_setting,
                      isShowCloseBtn: false,
                      titleOnLeft: true,
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    getItem(
                        title: context.l10n().count, //数量
                        coin: widget.unit2,
                        isSelect: widget.initUnit == widget.unit2,
                        clickBack: () {
                          widget.onClick?.call(0);
                          context.pop();
                        }),
                    const SizedBox(
                      height: 4,
                    ),
                    getItem(
                        title: context.l10n().spot_entrust_amount_title, //成交额
                        coin: widget.unit1,
                        isSelect: widget.initUnit == widget.unit1,
                        clickBack: () {
                          // Navigator.of(context).pop({'index': 1});
                          widget.onClick?.call(1);
                          context.pop();
                        }),
                  ],
                )),
          )
        ],
      ),
    );
  }

  Widget getItem(
      {required String title,
      required String coin,
      required bool isSelect,
      required VoidCallback clickBack}) {
    return InkWell(
      onTap: () {
        clickBack();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
        child: Row(
          children: [
            Text(
              coin,
              style: context.cvColors().textFirst.s16W400,
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              ),
            ),
            const SizedBox(
              width: MSXUIConstants.px_4,
            ),
            Text(
              '($title)',
              style: context.cvColors().textFirst.s16W400,
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              ),
            ),
            const Spacer(),
            SvgPicture.asset(
              context.assetNoDark(isSelect
                  ? MsximageAsset.assetSvgMsxIconsCommonCircleSelected
                  : MsximageAsset.assetSvgMsxIconsCommonCircleUnselected),
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(
                  isSelect
                      ? context.cvColors().textFirst
                      : context.cvColors().textThird,
                  BlendMode.srcATop),
            )
          ],
        ),
      ),
    );
  }
}
