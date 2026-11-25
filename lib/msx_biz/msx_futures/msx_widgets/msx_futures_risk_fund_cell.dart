import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_index_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_risk_fund_model.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';

class MSXJCFuturesRiskFundCell extends ConsumerStatefulWidget {
  const MSXJCFuturesRiskFundCell({
    super.key,
    this.riskFundModel,
    this.indexRootModel,
    required this.coinType,
  });

  final MSXRiskFundModel? riskFundModel;

  //
  final MSXIndexRoot? indexRootModel;

  //
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesRiskFundCellState();
  }
}

class MSX_JCFuturesRiskFundCellState extends ConsumerState<MSXJCFuturesRiskFundCell> {
  MSXKlineMarketType? get _coinType {
    return widget.coinType;
  }

  MSXRiskFundModel? get _riskFundModel {
    return widget.riskFundModel;
  }

  MSXIndexRoot? get _indexRootModel {
    return widget.indexRootModel;
  }

  //
  final _defaultDftData = DateFormat('yyyy-MM-dd');

  //
  final _defaultDftTime = DateFormat('HH:mm:ss');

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
    late String createdTime = "--";
    if (_riskFundModel?.createdTime != null) {
      createdTime = _defaultDftData.format(DateTime.fromMillisecondsSinceEpoch(
          _riskFundModel?.createdTime ?? 0));
    } else if (_indexRootModel?.t != null) {
      createdTime = _defaultDftData
          .format(DateTime.fromMillisecondsSinceEpoch(_indexRootModel?.t ?? 0));
    }
    late String amount = "--";
    if (_riskFundModel?.amount != null) {
      amount = _riskFundModel?.amount ?? "--";
    } else if (_indexRootModel?.c != null) {
      amount = _indexRootModel?.c ?? "--";
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(createdTime,
                style: valueTextStyle(context),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                ),
            ),
          ],
        ),
        const Expanded(child: SizedBox()),
        Row(
          children: [
            Text(amount,
                style: valueTextStyle(context),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
          ],
        )
      ],
    );
  }

  Widget _secondRow() {
    late String createdTime = "--";
    if (_riskFundModel?.createdTime != null) {
      createdTime = _defaultDftTime.format(DateTime.fromMillisecondsSinceEpoch(
          _riskFundModel?.createdTime ?? 0));
    } else if (_indexRootModel?.t != null) {
      createdTime = _defaultDftTime
          .format(DateTime.fromMillisecondsSinceEpoch(_indexRootModel?.t ?? 0));
    }
    late String coinValue = "--";
    if (_riskFundModel?.coin != null) {
      coinValue = _riskFundModel?.coin?.toUpperCase() ?? "--";
    } else {
      if (_coinType == MSXKlineMarketType.uType ||
          _coinType == MSXKlineMarketType.forceType ||
          _coinType == MSXKlineMarketType.simUType ||
          _coinType == MSXKlineMarketType.deUType) {
        coinValue = "USDT";
      } else {
        coinValue = "USD";
      }
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          createdTime,
          style: titleTextStyle2(context),
        ),
        const Expanded(child: SizedBox()),
        Text(
          coinValue,
          style: titleTextStyle2(context),
        ),
      ],
    );
  }
}

class MSXJCFuturesRiskFundCellShimmer extends StatelessWidget {
  const MSXJCFuturesRiskFundCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.all(16),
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
