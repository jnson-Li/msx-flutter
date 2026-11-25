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
    this.showTable = false,
  });

  //
  final MSXFundingRatesModel model;

  //
  final MSXFuturesSymbolModel? infoItem;
  final bool showTable;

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
    if (widget.showTable) {
      return MSXFuturesFundingRateTableRow(
        values: [_createdTime, _contractName, _collectionInterval, _rate],
      );
    }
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

  String get _createdTime => _defaultDft
      .format(DateTime.fromMillisecondsSinceEpoch(_model.createdTime ?? 0));

  String get _contractName =>
      _infoItem?.historyShowName(context) ?? _model.symbol ?? '--';

  String get _collectionInterval {
    final hours = (_model.collectionInternal ?? 0) / 3600;
    return context.l10n().copytrade_hold_time.format([
      hours.decimal.scaleString(digits: 0),
    ]);
  }

  String get _rate {
    final rate = Decimal.tryParse(_model.fundingRate ?? '');
    if (rate == null) return '--';
    final value = (rate * 100.decimal).scaleString(digits: 4);
    return '$value%';
  }

  Widget _firstRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(_createdTime,
                style: titleTextStyle2(context),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
          ],
        ),
        const Expanded(child: SizedBox()),
        Row(
          children: [
            Text(_collectionInterval,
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _contractName,
          style: valueTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        Text(
          _rate,
          style: valueTextStyle(context),
        ),
      ],
    );
  }
}

/// 资金费率表头和明细共用列宽，文字和数值分别对齐。
class MSXFuturesFundingRateTableRow extends StatelessWidget {
  const MSXFuturesFundingRateTableRow({
    super.key,
    required this.values,
    this.isHeader = false,
  });

  static const double minWidth = 600;

  final List<String> values;
  final bool isHeader;

  @override
  Widget build(BuildContext context) {
    const columnFlex = [30, 28, 21, 21];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: isHeader ? context.cvColors().bgSecond : null,
        border: Border(
          bottom: BorderSide(color: context.cvColors().borderSubtle, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          for (var index = 0; index < columnFlex.length; index++)
            Expanded(
              flex: columnFlex[index],
              child: Text(
                values[index],
                textAlign: index < 2 ? TextAlign.start : TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: isHeader
                    ? valueTextStyle(context)
                        .copyWith(color: context.cvColors().textSecond)
                    : index == 0 || index == 2
                        ? titleTextStyle2(context)
                        : valueTextStyle(context),
              ),
            ),
        ],
      ),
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
