import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

class MSXEtfEntranceWidget extends StatelessWidget {
  MSXEtfEntranceWidget(
      {super.key, this.currentMarketEtf, required this.symbolChanged});

  final List<MSXETFMarketConfig>? currentMarketEtf;

  ///点击条目返回市场名称,bizType,是否是etf
  ///key:symbol,bizType,isEtf
  final ValueChanged<Map<String, dynamic>> symbolChanged;

  final _quotaRepository = MSXQuotaRepo();

  @override
  Widget build(BuildContext context) {
    MSXETFMarketConfig? itemLeft;
    MSXETFMarketConfig? itemRight;
    if (currentMarketEtf != null) {
      if (currentMarketEtf?.isNotEmpty == true) {
        final sortedMarkets = currentMarketEtf
            ?.sorted(
                (a, b) => (b.maxLeverage ?? 0).compareTo(a.maxLeverage ?? 0))
            .toList();

        sortedMarkets?.forEach((element) {
          var config = MSXSpotMarketConfigRepository()
              .getSpotMarketConfig(symbol: element.symbol ?? '');
          if(config != null){
            if (itemLeft == null) {
              if (element.direction == MSXLongShortDirection.LONG) {
                if (_quotaRepository.meetWithConfigForETF(config)) {
                  itemLeft = element;
                }
              }
            }
            if (itemRight == null) {
              if (element.direction == MSXLongShortDirection.SHORT) {
                if (_quotaRepository.meetWithConfigForETF(config)) {
                  itemRight = element;
                }
              }
            }
          }
        },
        );
      }
    }
    String currencyLeft = '';
    String currencyRight = '';

    if (itemLeft != null) {
      final config = MSXSpotMarketConfigRepository()
          .getSpotMarketConfig(symbol: itemLeft?.symbol ?? '');
      if (config != null) {
        currencyLeft = MSXCurrencyConfigRepository()
                .getCurrencyConfig(currency: config.baseCurrency ?? '')
                ?.displayName ??
            '';
      }
    }
    if (itemRight != null) {
      final config = MSXSpotMarketConfigRepository()
          .getSpotMarketConfig(symbol: itemRight?.symbol ?? '');
      if (config != null) {
        currencyRight = MSXCurrencyConfigRepository()
                .getCurrencyConfig(currency: config.baseCurrency ?? '')
                ?.displayName ??
            '';
      }
    }

    return Visibility(
      visible: itemLeft != null || itemRight != null,
      child: Container(
        height: 30,
        margin: const EdgeInsets.only(left: 16, right: 16, bottom: 10),
        decoration: itemLeft != null && itemRight != null
            ? BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: BorderRadius.circular(3))
            : null,
        child: itemLeft == null && itemRight != null
            ? Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 30,
                      decoration: BoxDecoration(
                          color: context.cvColors().inputBackground,
                          borderRadius: BorderRadius.circular(3)),
                      child: InkWell(
                        onTap: () {
                          var map = MSXSymbolCallbackModel().get(
                              bizType: MSXBizType.spot,
                              isEtf: true,
                              symbol: itemRight?.symbol ?? '');
                          symbolChanged.call(map);
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            const SizedBox(
                              width: 10,
                            ),
                            Text(currencyRight,
                                style: context
                                    .h4()
                                    .copyWith(fontWeight: MSXFontWeightXT.medium)),
                            const SizedBox(
                              width: 10,
                            ),
                            Expanded(
                              child: Text(
                                context.l10n().etf_go_short.format(
                                    [itemRight?.maxLeverage?.toString() ?? '']),
                                maxLines: 1, // 限制文本显示的最大行数
                                overflow:
                                    TextOverflow.ellipsis, // 根据需要添加文本溢出时的处理方式
                                style: context.h4().copyWith(
                                  height: 1,
                                    fontWeight: MSXFontWeightXT.medium,
                                    color: context.cvColors().negative),
                              ),
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(),
                  )
                ],
              )
            : itemLeft != null && itemRight == null
                ? Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 30,
                          decoration: BoxDecoration(
                              color: context.cvColors().inputBackground,
                              borderRadius: BorderRadius.circular(3)),
                          child: InkWell(
                            onTap: () {
                              var map = MSXSymbolCallbackModel().get(
                                  bizType: MSXBizType.spot,
                                  isEtf: true,
                                  symbol: itemLeft?.symbol ?? '');
                              symbolChanged.call(map);
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                const SizedBox(
                                  width: 10,
                                ),
                                Text(currencyLeft,
                                    style: context.h4().copyWith(
                                        fontWeight: MSXFontWeightXT.medium)),
                                const SizedBox(
                                  width: 10,
                                ),
                                Expanded(
                                  child: Text(
                                    context.l10n().etf_go_long.format([
                                      itemLeft?.maxLeverage?.toString() ?? ''
                                    ]),
                                    maxLines: 1, // 限制文本显示的最大行数
                                    overflow:
                                        TextOverflow.ellipsis, // 根据需要添加文本溢出时的处理方式
                                    style: context.h4().copyWith(
                                        height: 1,
                                        fontWeight: MSXFontWeightXT.medium,
                                        color: context.cvColors().positive),
                                  ),
                                ),
                                const SizedBox(
                                  width: 10,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(),
                      )
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            var map = MSXSymbolCallbackModel().get(
                                bizType: MSXBizType.spot,
                                isEtf: true,
                                symbol: itemLeft?.symbol ?? '');
                            symbolChanged.call(map);
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              const SizedBox(
                                width: 10,
                              ),
                              Text(currencyLeft,
                                  style: context.h4().copyWith(
                                      fontWeight: MSXFontWeightXT.medium)),
                              const SizedBox(
                                width: 10,
                              ),
                              Expanded(
                                child: Text(
                                  context.l10n().etf_go_long.format([
                                    itemLeft?.maxLeverage?.toString() ?? ''
                                  ]),
                                  maxLines: 1, // 限制文本显示的最大行数
                                  overflow:
                                      TextOverflow.ellipsis, // 根据需要添加文本溢出时的处理方式
                                  style: context.h4().copyWith(
                                      height: 1,
                                      fontWeight: MSXFontWeightXT.medium,
                                      color: context.cvColors().positive),
                                ),
                              ),
                              const SizedBox(
                                width: 10,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        color: context.cvColors().textIconCommonQuaternary,
                        width: 1,
                        height: 12,
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            var map = MSXSymbolCallbackModel().get(
                                bizType: MSXBizType.spot,
                                isEtf: true,
                                symbol: itemRight?.symbol ?? '');
                            symbolChanged.call(map);
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const SizedBox(
                                width: 10,
                              ),
                              Expanded(
                                child: Text(currencyRight,
                                    textAlign: TextAlign.end,
                                    style: context.h4().copyWith(
                                        fontWeight: MSXFontWeightXT.medium)),
                              ),
                              const SizedBox(
                                width: 10,
                              ),
                              Text(
                                context.l10n().etf_go_short.format(
                                    [itemRight?.maxLeverage?.toString() ?? '']),
                                maxLines: 1, // 限制文本显示的最大行数
                                overflow:
                                    TextOverflow.ellipsis, // 根据需要添加文本溢出时的处理方式
                                style: context.h4().copyWith(
                                    height: 1,
                                    fontWeight: MSXFontWeightXT.medium,
                                    color: context.cvColors().negative),
                              ),
                              const SizedBox(
                                width: 10,
                              ),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
      ),
    );
  }
}
