import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_funding_rates_model.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';

class MSXJCFuturesFundingRateCell extends ConsumerStatefulWidget {
  const MSXJCFuturesFundingRateCell({
    super.key,
    required this.model,
    required this.infoItem,
  });

  //
  final MSXFundingRatesModel model;

  //
  final MSXFuturesSymbolModel? infoItem;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesFundingRateCellState();
  }
}

class MSX_JCFuturesFundingRateCellState
    extends ConsumerState<MSXJCFuturesFundingRateCell> {
  MSXFundingRatesModel get _model {
    return widget.model;
  }

  MSXFuturesSymbolModel? get _infoItem {
    return widget.infoItem;
  }

  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {

    List<Widget> childrens = [
      _firstRow(),
      const SizedBox(
        height: 8,
      ),
      _secondRow(),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Column(
        children: childrens,
      ),
    );
  }

  Widget _firstRow() {
    final createdTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_model.createdTime ?? 0));
    final collectionInternal = (_model.collectionInternal ?? 0) / 3600;
    final collectionInternalScale =
        collectionInternal.decimal.scaleString(digits: 0);
    final collectionInternalText =
        context.l10n().copytrade_hold_time.format([collectionInternalScale]);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(createdTime,
                style: titleTextStyle2(context),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
          ],
        ),
        const Expanded(child: SizedBox()),
        Row(
          children: [
            Text(collectionInternalText, //"8小时",
                style: titleTextStyle2(context),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                ),
            ),
          ],
        )
      ],
    );
  }

  Widget _secondRow() {
    final showName = _infoItem?.historyShowName(context) ?? "--";
    final fundingRate =
        (_model.fundingRate!.decimal * 100.decimal).scaleString(digits: 4);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          showName, //"BTC_USDT SWAP",
          style: valueTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        Text(
          "$fundingRate%",
          style: valueTextStyle(context),
        ),
      ],
    );
  }
}

class MSXJCFuturesFundingRateCellShimmer extends StatelessWidget {
  const MSXJCFuturesFundingRateCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 120, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 32, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 93, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 58, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
        ],
      ),
    );
  }
}
