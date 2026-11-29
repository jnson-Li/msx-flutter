import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_positions_total_pnl.dart';

class MSXJCPositionTitleView extends ConsumerStatefulWidget {
  const MSXJCPositionTitleView({
    super.key,
    required this.closeAllBlock,
    required this.coinType,
  });

  // 全部平仓
  final GestureTapCallback closeAllBlock;

  // 币种
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCPositionTitleViewState();
  }
}

class MSX_JCPositionTitleViewState extends ConsumerState<MSXJCPositionTitleView> {
  // 币种
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  @override
  Widget build(BuildContext context) {
    final positions = ref.watch(
        futuresStateProvider(type: _coinType).select((v) => v.allPositionList));
    final positionCount =
        positions.where((position) => position.positionSize.decimal > 0.decimal).length;
    return Column(
      children: [
        _hideCancelLayout(hasPositions: positionCount > 0),
        if (shouldShowTotalPnl(positionCount))
          MSXPositionsTotalPnlWidget(coinType: _coinType),
      ],
    );
  }

  Widget _hideCancelLayout({required bool hasPositions}) {
    final isHideOther = ref.watch(hideOtherSymbolProvider);
    return Container(
      height: 40,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // decoration: BoxDecoration(
      //     border: Border(
      //         bottom: BorderSide(color: context.cvColors().inputBackground)
      //     )
      // ),
      child: Row(
        children: [
          Expanded(
            child: MSXCheckboxView(
              value: isHideOther,
              paddingTop: 0,
              title: context.l10n().futures_hidden_contract_other,
              size: 12,
              titleFlexible: true,
              textStyle: context.cvColors().textFirst.s12W400,
              onChanged: (value) {
                ref
                    .read(hideOtherSymbolProvider.notifier)
                    .update((state) => !state);
              },
            ),
          ),
          const SizedBox(
            width: 20,
          ),
          hasPositions
              ? InkWell(
                  onTap: widget.closeAllBlock,
                  child: listRightBtn(
                    context,
                    title: context.l10n().futures_close_contract_all,
                    textColor: context.cvColors().textFirst,
                  ),
                )
              : const SizedBox(),
        ],
      ),
    );
  }
}
