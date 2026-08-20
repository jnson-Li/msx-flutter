import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

class MSXFavStocksEmptyItem extends StatefulWidget {
  const MSXFavStocksEmptyItem(
      {super.key, this.bean, this.selected = true, this.onSelected});

  final MSXStocksMarketModel? bean;

  final bool selected;

  final Function(bool selected)? onSelected;

  @override
  State<MSXFavStocksEmptyItem> createState() => MSX_FavStocksEmptyItemState();
}

class MSX_FavStocksEmptyItemState extends State<MSXFavStocksEmptyItem> {
  /// 列表页面控制器
  late MSXFavStockController controller;
  bool selected = true;

  @override
  void initState() {
    super.initState();
    selected = widget.selected;
    controller = favStockController;
  }

  @override
  Widget build(BuildContext context) {
    final symbol = widget.bean?.symbol;
    if (symbol == null) {
      return const SizedBox.shrink();
    }
    final stockName = symbol.displayName?.split('/')[0] ?? '--';
    final quoteCurrency = symbol.quoteCurrency?.toUpperCase() ?? '';

    return InkWell(
      onTap: () {
        setState(() {
          selected = !selected;
        });
        widget.onSelected?.call(selected);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.px_12,
        ),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border: BoxBorder.all(color: context.cvColors().borderStrong),
        ),
        alignment: Alignment.center,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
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
                  Obx(() {
                    MSXStocksTicker24h? ticker = widget.bean?.ticker.value;
                    return _buildChangeRateButton(ticker);
                  }),
                ],
              ),
            ),
            const SizedBox(width: 4),
            selected
                ? SvgPicture.asset(
                    width: 20,
                    height: 20,
                    context.asset(MsximageAsset.assetSvgMsxQuotaFavEmptyItemCheck),
                  )
                : SvgPicture.asset(
                    width: 20,
                    height: 20,
                    context
                        .assetNoDark(MsximageAsset.assetSvgMsxIconsCommonCircleUnselected),
                    colorFilter: ColorFilter.mode(
                      selected
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird,
                      BlendMode.srcATop,
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  /// 涨跌幅
  Widget _buildChangeRateButton(MSXStocksTicker24h? ticker) {
    String changeRate = ticker?.changeRate != null
        ? '${ticker?.changeRate?.contains('-') == true ? '' : '+'}${stringToPercentValue(ticker?.changeRate)}'
        : '--';

    final isNegative = changeRate.contains('-') == true;
    final color =
        isNegative ? context.cvColors().negative : context.cvColors().positive;

    return AutoSizeText(
      changeRate,
      minFontSize: 8,
      textAlign: TextAlign.center,
      style: color.s12W400,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
