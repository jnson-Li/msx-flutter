import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXEtfContentWidget extends StatefulWidget {
  const MSXEtfContentWidget({super.key, this.etfMarketConfig, this.netAsset});

  final MSXETFMarketConfig? etfMarketConfig;

  final String? netAsset;

  @override
  State<MSXEtfContentWidget> createState() => MSXEtfContentWidgetState();
}

class MSXEtfContentWidgetState extends State<MSXEtfContentWidget> {
  @override
  Widget build(BuildContext context) {
    final symbol = widget.etfMarketConfig?.symbol;
    int? pricePrecision;
    if (symbol != null) {
      final config =
          MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: symbol);
      pricePrecision = config?.pricePrecision;
    }
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(context.l10n().net_worth, style: context.h5()), //净值
                  InkWell(
                    onTap: () {
                      showBasicDialog(
                          context: context,
                          title: context.l10n().hint,
                          content: context.l10n().net_worth_tips,
                          positiveText: context.l10n().ok);
                    },
                    child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxSpotInfoIcon),
                        width: 14,
                        height: 14),
                  )
                ],
              ),
              const SizedBox(
                height: 2,
              ),
              Text(
                widget.netAsset?.toDecimalString(
                        minDigits: pricePrecision ?? 0,
                        scale: pricePrecision ?? 18) ??
                    widget.etfMarketConfig?.latestNetWorth?.toDecimalString(
                        minDigits: pricePrecision ?? 0,
                        scale: pricePrecision ?? 18) ??
                    '--',
                style: context
                    .h8()
                    .copyWith(color: context.cvColors().textFirst),
              )
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n().management_fees, style: context.h5()), //管理费
              Text(
                context.l10n().manager_num.format([
                  numToPercentValueNoScale(
                      widget.etfMarketConfig?.managementRate?.toDouble())
                ]),
                style: context
                    .h8()
                    .copyWith(color: context.cvColors().textFirst),
              )
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(context.l10n().wallet_lever, style: context.h5()),
              Text(
                '${widget.etfMarketConfig?.maxLeverage ?? ''}X',
                style: context
                    .h8()
                    .copyWith(color: context.cvColors().textFirst),
              )
            ],
          )
        ],
      ),
    );
  }
}
