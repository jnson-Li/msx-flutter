import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

class MSXHomeFavStockEmptyItem extends StatefulWidget {
  const MSXHomeFavStockEmptyItem({super.key, this.bean});

  final MSXStocksMarketModel? bean;

  @override
  State<MSXHomeFavStockEmptyItem> createState() => MSX_HomeFavStockEmptyItemState();
}

class MSX_HomeFavStockEmptyItemState extends State<MSXHomeFavStockEmptyItem> {
  /// 列表页面控制器
  late MSXMarketRankingListController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<MSXMarketRankingListController>();
  }

  @override
  Widget build(BuildContext context) {
    MSXSpotMarketConfig? symbol = widget.bean?.symbol;
    final stockName = symbol?.displayName?.split('/')[0] ?? '--';
    final quoteCurrency = symbol?.quoteCurrency?.toUpperCase() ?? '';

    var selected = controller.addStockToOptionalSymbolList.firstWhereOrNull(
            (element) => element == widget.bean?.symbol.symbol) !=
        null;
    return InkWell(
      onTap: () {
        setState(() {
          if (selected) {
            controller.addStockToOptionalSymbolList
                .remove(widget.bean?.symbol.symbol);
          } else {
            widget.bean?.symbol.symbol?.let(
              (self) => controller.addStockToOptionalSymbolList.add(self),
            );
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.px_12,
        ),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border:
              BoxBorder.all(color: context.cvColors().borderStrong, width: 0.5),
        ),
        alignment: Alignment.centerLeft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          stockName,
                          style: context.cvColors().textFirst.s16W500,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '/$quoteCurrency',
                        style: context.cvColors().textThird.s12W400,
                        maxLines: 1,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.bean?.ticker.value?.changeRate ?? '--',
                    style:
                        (widget.bean?.ticker.value?.changeRate?.contains('-') ==
                                true)
                            ? context.cvColors().negative.s12W500
                            : context.cvColors().positive.s12W500,
                  ),
                ],
              ),
            ),
            SvgPicture.asset(
              selected
                  ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                  : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcATop,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
