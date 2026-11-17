import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_futures_pair_selection.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';

class MSXFutureDrawerSearchHistory extends StatefulWidget {
  const MSXFutureDrawerSearchHistory({
    super.key,
    required this.controller,
  });

  final MSXFutureDrawerSearchController controller;

  @override
  State<MSXFutureDrawerSearchHistory> createState() =>
      MSX_JuFutureDrawerSearchHistoryState();
}

class MSX_JuFutureDrawerSearchHistoryState
    extends State<MSXFutureDrawerSearchHistory> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n().lasted_look,
                  style: context.cvColors().textFirst.s16W500,
                ),
              ),
              InkWell(
                onTap: widget.controller.deleteHistoryData,
                child: SvgPicture.asset(
                  width: 20,
                  height: 20,
                  context.assetNoDark(MsximageAsset.assetSvgMsxQuotaSearchHistoryDelete),
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textThird,
                    BlendMode.srcATop,
                  ),
                ),
              )
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.controller.historyData.map((e) {
              return MSX_HistoryItemWidget(
                infoItem: e,
                coinType: widget.controller.coinType,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class MSX_HistoryItemWidget extends StatelessWidget {
  final MSXFuturesSymbolModel infoItem;
  final MSXKlineMarketType coinType;

  const MSX_HistoryItemWidget({super.key, 
    required this.infoItem,
    required this.coinType,
  });

  @override
  Widget build(BuildContext context) {
    final symbolName = coinType.getSliderViewShowName(infoItem.symbol,
        futuresConfig: MSXFuturesSymbolModel.fromNativeModel(infoItem));
    final typeName = coinType.getPerpetualName(
        context, infoItem.symbol, MSXFuturesSymbolModel.fromNativeModel(infoItem));
    if (symbolName.isNullOrEmpty) {
      return const SizedBox.shrink();
    }
    return InkWell(
      onTap: () => context.popHybrid(MSXFuturesPairSelection(
        marketType: coinType,
        symbolModel: infoItem,
      )),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border.all(color: context.cvColors().borderSubtle, width: 1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: MSXPerpetualTagWidget(
          leftTitle: symbolName,
          leftTextStyle: context.cvColors().textFirst.s12W500,
          rightTitle: typeName,
        ),
      ),
    );
  }
}
