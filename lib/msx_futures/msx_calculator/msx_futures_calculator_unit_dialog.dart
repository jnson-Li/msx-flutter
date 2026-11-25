import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

///单位设置的弹窗
void showCalculatorUnitDialog({
  required BuildContext context,
  required MSXCalculatorUnitDialog dialog,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return dialog;
      });
}

class MSXCalculatorUnitDialog extends ConsumerStatefulWidget {
  final MSXKlineMarketType coinType;
  final MSXFuturesSymbolModel symbolM;
  final List<MSXUnitType> unitSet;
  final MSXUnitType selelctUnit;
  final Function(MSXUnitType) onTapUnit;
  final bool isShowSubTitle;
  const MSXCalculatorUnitDialog({
    super.key,
    required this.coinType,
    required this.symbolM,
    required this.unitSet,
    required this.selelctUnit,
    required this.onTapUnit,
    this.isShowSubTitle = false,
  });
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_CalculatorUnitDialogState();
}

class MSX_CalculatorUnitDialogState extends ConsumerState<MSXCalculatorUnitDialog> {
  @override
  Widget build(BuildContext context) {
    List<Widget> rowChildren = [];
    for (var unit in widget.unitSet) {
      switch (unit) {
        case MSXUnitType.cont:
          rowChildren.add(_rowItemBody(type: unit));
          break;
        case MSXUnitType.amount:
          rowChildren.add(_rowItemBody(type: unit));
          break;
        case MSXUnitType.costValue:
          rowChildren.add(widget.isShowSubTitle
              ? _rowItemBody(type: unit, subTitle: context.l10n().futures_cost_value_tips)
              : _rowItemBody(type: unit, title: context.l10n().count));
          break;
        case MSXUnitType.nominalValue:
          rowChildren.add(widget.isShowSubTitle
              ? _rowItemBody(type: unit, subTitle: context.l10n().futures_nominal_value_tips)
              : _rowItemBody(type: unit, title: context.l10n().count));
          break;
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(
                context.l10n().futures_unit_setting,
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: context.cvColors().textFirst),
              )),
              InkWell(
                onTap: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(5.0),
                  child: Image.asset(width: 20, height: 20, context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                ),
              )
            ],
          ),
          ...rowChildren,
        ],
      ),
    );
  }

  Widget _rowItemBody({required MSXUnitType type, String? title, String subTitle = ""}) {
    title ??= type.getName(context);
    final unitType = widget.selelctUnit;
    final unitText = widget.coinType.amountsUnit(ref: ref, unitType: type, symbolModel: widget.symbolM);
    return Stack(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(0, 10, 0, 10),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border:
                  unitType != type ? null : Border.fromBorderSide(BorderSide(color: context.cvColors().main, width: 1)),
              color: unitType == type ? context.cvColors().bgFirst : context.cvColors().bgIconBg),
          child: InkWell(
            onTap: () {
              widget.onTapUnit(type);
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
              constraints: const BoxConstraints(minHeight: 60),
              child: Center(
                  child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                              color: context.cvColors().textFirst,
                              fontWeight: FontWeight.w600,
                              fontSize: 14),
                        ),
                        if (subTitle.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 6, 6, 0),
                            child: Text(
                              subTitle,
                              style: TextStyle(
                                  color: context.cvColors().textSecond,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 12),
                              strutStyle: const StrutStyle(height: 1.2),
                            ),
                          ),
                        ]
                      ],
                    ),
                  ),
                  Text(
                    unitText,
                    style: TextStyle(
                        color: context.cvColors().textFirst, fontWeight: FontWeight.w500, fontSize: 12),
                  ),
                ],
              ),
              ),
            ),
          ),
        ),
        if (type == unitType) ...[
          Positioned(
            bottom: 10,
            right: 0,
            child: SvgPicture.asset(
              MsximageAsset.assetSvgMsxIconsFuturesUnitSelect,
              width: 23,
              colorFilter: ColorFilter.mode(context.cvColors().main, BlendMode.dstIn),
            ),
          ),
        ]
      ],
    );
  }
}
