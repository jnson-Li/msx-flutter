import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

/// 保证金模式弹窗
void showCalculatorMarginTypeDialog(
  BuildContext context, {
  required MSXCalculatorMarginTypeDialog dialog,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      enableDrag: false,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return dialog;
      });
}

class MSXCalculatorMarginTypeDialog extends ConsumerStatefulWidget {
  const MSXCalculatorMarginTypeDialog({
    super.key,
    required this.leverType,
    required this.onTap,
  });
  final MSXLeverageType leverType;
  final Function(MSXLeverageType) onTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_CalculatorMarginTypeDialogState();
}

class MSX_CalculatorMarginTypeDialogState extends ConsumerState<MSXCalculatorMarginTypeDialog> {
  bool _isSelectedCross = false; // 调整后是否为全仓

  @override
  void initState() {
    super.initState();
    _isSelectedCross = widget.leverType == MSXLeverageType.CROSS;
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Widget _body() {
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 40),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // _topWidget(),
          _titleWidget(),
          const SizedBox(height: 20),
          _buttonsWidget(),
          InkWell(
            onTap: () {
              widget.onTap(_isSelectedCross ? MSXLeverageType.CROSS : MSXLeverageType.ISOLATED);
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              height: 48,
              margin: const EdgeInsets.only(left: 16, right: 16, top: 30),
              decoration: BoxDecoration(color: context.cvColors().btnPrimary, borderRadius: BorderRadius.circular(50)),
              child: Center(
                child: Text(
                  context.l10n().confirm,
                  style: context.h2().copyWith(color: context.cvColors().textInverseMain, fontWeight: MSXFontWeightXT.w500),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _topWidget() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Row(
        children: [
          Expanded(
              child: Text(
               context.l10n().futures_lever,
            style:
                TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.cvColors().textFirst),
          )),
          InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            child: Image.asset(width: 20, height: 20, context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
          ),
        ],
      ),
    );
  }


  Widget _titleWidget(){
    return Center(
      child: Text(
        context.l10n().futures_margin_type,
        style:
        TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.cvColors().textFirst),
      ),
    );
  }

  /// 全仓&逐仓
  Widget _buttonsWidget() {
    return Row(
      children: [
        const SizedBox(width: 16),
        _buttonItem(isCross: true, isSelected: _isSelectedCross),
        const SizedBox(width: 16),
        _buttonItem(isCross: false, isSelected: !_isSelectedCross),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buttonItem({
    required bool isCross,
    required bool isSelected,
  }) {
    Color bgColor = isSelected ? context.cvColors().bgFirst : context.cvColors().inputBackground;
    Color titleColor = context.cvColors().textFirst;
    return Flexible(
      child: Stack(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isSelectedCross = isCross;
              });
            },
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(5),
                border:
                    !isSelected ? null : Border.fromBorderSide(BorderSide(color: context.cvColors().main, width: 1)),
              ),
              child: Center(
                child: Text(
                  isCross ? context.l10n().full_warehouse : context.l10n().futures_isolated,
                  style: context.h3().copyWith(color: titleColor),
                ),
              ),
            ),
          ),
          if (isSelected)
            Positioned(
              bottom: 0,
              right: 0,
              child: SvgPicture.asset(
                MsximageAsset.assetSvgMsxIconsFuturesUnitSelect,
                width: 23,
                colorFilter: ColorFilter.mode(context.cvColors().main, BlendMode.dstIn),
              ),
            ),
        ],
      ),
    );
  }
}
