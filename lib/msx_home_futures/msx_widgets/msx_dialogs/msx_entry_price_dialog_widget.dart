import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 持仓均价弹窗里的自定义ui
class MSXEntryPriceDialogWidget extends ConsumerStatefulWidget {
  const MSXEntryPriceDialogWidget(
      {super.key,
      this.entryPrice,
      required this.coinType,
      required this.positionModel,
      this.symbolModel});

  final String? entryPrice; //持仓均价
  final MSXKlineMarketType coinType;
  final MSXFuturesPositionModel positionModel;
  final MSXFuturesSymbolModel? symbolModel;

  @override
  ConsumerState<MSXEntryPriceDialogWidget> createState() =>
      MSX_EntryPriceDialogWidgetState();
}

class MSX_EntryPriceDialogWidgetState
    extends ConsumerState<MSXEntryPriceDialogWidget> {
  String? _breaevenPrice;

  late MSXFuturesPositionModel? _positionModel;

  @override
  void initState() {
    super.initState();
    _positionModel = widget.positionModel;
    updateBreaevenPrice(_positionModel);
  }

  void updateBreaevenPrice(MSXFuturesPositionModel? model) {
    var takerFee = ref
        .read(futuresStateProvider(type: widget.coinType))
        .stepRateM
        .takerFee;
    model?.let((self) {
      setState(() {
        _breaevenPrice = MSXFuturesPositionMath(
                coinType: widget.coinType,
                position: self,
                symbolM: widget.symbolModel)
            .mathBreaevenPrice(takerFee);
      });
    });
  }

  //盈亏平衡价
  @override
  Widget build(BuildContext context) {
    ref.listen(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.allPositionList), (previous, next) {
      _positionModel = next.firstWhereOrNull((element) =>
          element.symbol == _positionModel?.symbol &&
          _positionModel?.positionSide == element.positionSide);
      updateBreaevenPrice(_positionModel);
    });
    return SafeArea(
      child: Padding(
        padding:
            EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        child: _getBody(context),
      ),
    );
  }

  Widget _getBody(BuildContext context) {
    return Column(
      children: [
        const SizedBox(
          height: 16,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context.l10n().futures_entry_price,
                style: context.cvColors().textThird.s12W400),
            Text(widget.entryPrice ?? '',
                style: context.cvColors().textFirst.s12W500),
          ],
        ),
        const SizedBox(
          height: 4,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context.l10n().breakeven_price,
                style: context.cvColors().textThird.s12W400),
            Text(_breaevenPrice ?? '',
                style: context.cvColors().textFirst.s12W500),
          ],
        ),
        const SizedBox(
          height: 16,
        ),
        Text(context.l10n().futures_entry_price_tips,
            style: context.cvColors().textFirst.s12W400),
        const SizedBox(
          height: 32,
        ),
        MSXCommonButton(
          context.l10n().ok,
          btnStyle: MSXCommonButtonStyle.black,
          height: 48,
          borderRadius: 24,
          onTap: () {
            Navigator.of(context).pop();
          },
        )
      ],
    );
  }
}
