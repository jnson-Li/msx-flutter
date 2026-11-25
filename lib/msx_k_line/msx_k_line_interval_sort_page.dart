import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:reorderables/reorderables.dart';

class MSXKlineIntervalSortPage extends ConsumerStatefulWidget {
  const MSXKlineIntervalSortPage({super.key, required this.marketType});

  /// 市场类型 1:现货、2:U本位、3:U本位交割、4:预测合约、5:币本位、6:币本位交割、7:U本位模拟、8:币本位模拟、9:杠杆、10: onChain
  final String marketType;

  @override
  ConsumerState<MSXKlineIntervalSortPage> createState() =>
      MSX_KlineIntervalSortPageState();
}

class MSX_KlineIntervalSortPageState extends ConsumerState<MSXKlineIntervalSortPage> {
  /// 市场类型
  late MSXKlineMarketType _marketType;

  @override
  void initState() {
    super.initState();
    _marketType =
        MSXKlineMarketType.fromString(widget.marketType) ?? MSXKlineMarketType.spot;
  }

  @override
  Widget build(BuildContext context) {
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    List<MSXKlineInterval> items;
    switch (_marketType) {
      case MSXKlineMarketType.onChainType:
        items = mKlineDataParamsWatcher?.onChainSortIntervals ?? [];
        break;
      case MSXKlineMarketType.stock:
        items = mKlineDataParamsWatcher?.stockSortIntervals ?? [];
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        items = mKlineDataParamsWatcher?.spotSortIntervals ?? [];
        break;
      default:
        items = mKlineDataParamsWatcher?.futuresSortIntervals ?? [];
        break;
    }
    return Scaffold(
      appBar: null,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MSXJCAppBar(
              title: context.l10n().k_line_sort_interval,
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: context.cvColors().bgSecond,
              child: Text(
                context.l10n().internal_sort_desc,
                style: context.h4(),
              ),
            ),
            Expanded(
              child: ReorderableTable(
                onReorder: (oldIndex, newIndex) {
                  final item = items.removeAt(oldIndex);
                  items.insert(newIndex, item);
                  final paramsState =
                      ref.read(klineDataParamsProvider.notifier);
                  switch (_marketType) {
                    case MSXKlineMarketType.onChainType:
                      paramsState.updateOnChainSortIntervals(items);
                      break;
                    case MSXKlineMarketType.stock:
                      paramsState.updateStockSortIntervals(items);
                      break;
                    case MSXKlineMarketType.spot:
                    case MSXKlineMarketType.margin:
                      paramsState.updateSpotSortIntervals(items);
                      break;
                    default:
                      paramsState.updateFuturesSortIntervals(items);
                      break;
                  }
                },
                children: items.map((e) {
                  return ReorderableTableRow(
                    key: ObjectKey(e.value),
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        height: 44,
                        padding: const EdgeInsets.only(left: 16),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          e.l10n(context),
                          style: context
                              .h7()
                              .copyWith(fontWeight: MSXFontWeightXT.regular),
                        ),
                      ),
                      Container(
                        height: 12,
                        padding: const EdgeInsets.only(right: 16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 15,
                              height: 2,
                              color: context.cvColors().textDisable,
                            ),
                            Container(
                              width: 15,
                              height: 2,
                              color: context.cvColors().textDisable,
                            ),
                            Container(
                              width: 15,
                              height: 2,
                              color: context.cvColors().textDisable,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
                ).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
