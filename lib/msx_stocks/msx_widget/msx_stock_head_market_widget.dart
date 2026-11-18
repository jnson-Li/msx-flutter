import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_state_controller.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_symbol_selection.dart';

/// 股票交易页面顶部的市场，导航按钮的显示组件
class MSXStockHeadMarketWidget extends StatefulWidget {
  const MSXStockHeadMarketWidget(
      {super.key,
      this.symbolConfig,
      this.stockTicker24h,
      required this.openSpotDrawer,
      required this.callback});

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;

  //当前市场
  final MSXSpotMarketConfig? symbolConfig;

  //当前市场的24h涨跌幅
  final MSXTickerModel? stockTicker24h;

  final VoidCallback callback;

  @override
  State<StatefulWidget> createState() {
    return MSXStockHeadMarketWidgetState();
  }
}

class MSXStockHeadMarketWidgetState extends State<MSXStockHeadMarketWidget>
    with LifecycleAware, LifecycleMixin {
  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  void didUpdateWidget(covariant MSXStockHeadMarketWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    return _getHeadMarketWidget(context);
  }

  Widget _getHeadMarketWidget(BuildContext context) {
    var showCrValue = stringToPercentValue(widget.stockTicker24h?.changeRate);
    Color crColor =
        (Decimal.tryParse(widget.stockTicker24h?.changeRate ?? '') ??
                    Decimal.zero) <
                Decimal.zero
            ? context.cvColors().negative
            : context.cvColors().positive;

    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              //左侧市场名称以其图表
              InkWell(
                onTap: () {
                  widget.openSpotDrawer.call(const Pair(MSXBizType.stock, 0));
                },
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: kJCScreenUtil.screenWidth - 220),
                      child: AutoSizeText(
                        widget.symbolConfig?.displayName ?? '',
                        style: context.cvColors().textFirst.s18W600,
                        maxLines: 10,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(
                      width: MSXUIConstants.px_4,
                    ),
                    context.walletDropDownImage(height: 16,width: 16),
                  ],
                ),
              ),
              GetBuilder<MSXStockStateController>(
                tag: 'stockTradePageTag',
                id: MSXStockStateController.stockStateUpdateId,
                builder: (controller) {
                  String tagName = controller.getTagName(context);
                  return Visibility(
                    visible: tagName.isNotEmpty,
                    child: Container(
                      height: 18,
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(4),
                        ),
                        border: Border.all(
                          color: controller.getTagBorderColor(context),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        tagName,
                        style: controller.getTagColor(context).s10W500,
                      ),
                    ),
                  );
                },
              ),
              const Spacer(),
              InkWell(
                key: const ValueKey('trade-full-kline-link'),
                onTap: !isUsableSpotSymbol(widget.symbolConfig) ? null : () {
                  // 旧股票入口也要求真实配置就绪，不把空字符串传给行情页。
                  final config = widget.symbolConfig;
                  if (!isUsableSpotSymbol(config)) return;
                  context.push(MSXRouterManifest.stockKLineMainPage(
                      symbol: config!.symbol!));
                },
                child: Container(
                  margin: const EdgeInsets.only(
                    left: 12,
                  ),
                  child: _getSvgPicture(context.asset(
                      MsximageAsset.assetSvgMsxSpotToKlineIcon,
                      noDark: true)),
                ),
              ),
              InkWell(
                  onTap: () {
                    widget.callback();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(left: 12, right: 16),
                    child: _getSvgPicture(context
                        .asset(MsximageAsset.assetSvgMsxSpotMoreIcon, noDark: true)),
                  ))
            ],
          ),

          //涨跌幅
          Container(
            margin: const EdgeInsets.only(top: 2),
            child: Row(
              children: [
                Text(
                  '${widget.symbolConfig?.baseCurrency?.toUpperCase() ?? ''}.${widget.symbolConfig?.market ?? ''}', // ws不停的变动的
                  style: context.cvColors().textThird.s12W400,
                ),
                const SizedBox(width: 4),
                Visibility(
                  // visible: widget.symbolConfig?.stockMarketType ==
                  //     MSXStockMarketType.hk,
                  visible: true,
                  child: Text(
                    showCrValue, // ws不停的变动的
                    style: crColor.s12W600,
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 获取图片
  SvgPicture _getSvgPicture(imagePath, {Color? color}) {
    return SvgPicture.asset(
      imagePath,
      width: 24,
      height: 24,
      colorFilter: ColorFilter.mode(
          color ?? context.cvColors().textThird, BlendMode.srcATop),
    );
  }
}
