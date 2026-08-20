import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_controller/msx_spot_on_chain_trade_controller.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';

///现货交易页面顶部的市场，导航按钮的显示组件
class MSXOnChainHeadMarketWidget extends StatefulWidget {
  const MSXOnChainHeadMarketWidget(
      {super.key,
      this.chainDetailModel,
      required this.openSpotDrawer,
      required this.callback});

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;

  // //当前市场
  final MSXOnChainTokenDetailModel? chainDetailModel;

  final VoidCallback callback;

  @override
  State<StatefulWidget> createState() {
    return MSXOnChainHeadMarketWidgetState();
  }
}

class MSXOnChainHeadMarketWidgetState
    extends State<MSXOnChainHeadMarketWidget> {
  late MSXOnChainTradeController tradeController;

  @override
  void initState() {
    tradeController = Get.find();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return _getHeadMarketWidget(context);
  }

  Widget _getHeadMarketWidget(BuildContext context) {
    // bool urlIsEmpty = widget.tradeRiskWaringItem?.link.isNullOrEmpty == true;

    return Padding(
      padding: const EdgeInsets.only(top: 0, bottom: MSXUIConstants.px_10),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(
                width: MSXUIConstants.px_20,
              ),
              //左侧市场名称以其图表
              InkWell(
                onTap: () {
                  MSXOnChainTracker.trackButtonClick(
                    'OnChain交易页左上角币对选择按钮点击',
                    screenName: '交易页面',
                  );
                  widget.openSpotDrawer.call(const Pair(MSXBizType.onChain, 1));
                  //Scaffold.of(context).openDrawer();
                },
                child: Row(
                  children: [
                    // SvgPicture.asset(
                    //   context.asset(
                    //     MsximageAsset.assetSvgMsxSpotSpotrTradeMenuIcon,
                    //     noDark: true,
                    //   ),
                    //   width: MSXUIConstants.px_20,
                    //   height: MSXUIConstants.px_20,
                    //   colorFilter: ColorFilter.mode(
                    //     context.cvColors().iconFillColor,
                    //     BlendMode.srcATop,
                    //   ),
                    // ),
                    // const SizedBox(
                    //   width: MSXUIConstants.px_8,
                    // ),
                    MSXOnChainSymbolAvatarWidget(
                      name: widget.chainDetailModel?.symbol ?? '',
                      chainName: widget.chainDetailModel?.chain ?? '',
                      symbolImage: widget.chainDetailModel?.image,
                      chainImage: widget.chainDetailModel?.chainImage,
                      height: 22,
                      width: 22,
                      chainWidth: 12,
                      chainHeight: 12,
                    ),
                    Container(
                      padding: const EdgeInsets.only(left: 6),
                      child: AutoSizeText(
                        widget.chainDetailModel?.symbol ?? '',
                        style: context.cvColors().textFirst.s18W600,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(
                      width: MSXUIConstants.px_4,
                    ),
                    context.walletDropDownImage(height: 16,width: 16)
                  ],
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () {
                  //跳转到k线页面
                  MSXOnChainTracker.trackButtonClick(
                    'OnChain交易页右上角K线按钮点击',
                    screenName: '交易页面',
                  );
                  context.push(
                    MSXRouterManifest.onChainKLineMainPage(
                      symbol: tradeController.symbol ?? '',
                      chain: tradeController.chain ?? '',
                      address: tradeController.address ?? '',
                    ),
                  );
                },
                child: Container(
                  // padding: const EdgeInsets.fromLTRB(7, 7, 7, 7),
                  child: _getSvgPicture(context.asset(
                      MsximageAsset.assetSvgMsxSpotToKlineIcon,
                      noDark: true)),
                ),
              ),
              InkWell(
                  onTap: () {
                    MSXOnChainTracker.trackButtonClick(
                      'OnChain交易页右上角更多按钮点击',
                      screenName: '交易页面',
                    );
                    widget.callback();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(
                        left: MSXUIConstants.px_10, right: MSXUIConstants.px_20),
                    child: _getSvgPicture(context
                        .asset(MsximageAsset.assetSvgMsxSpotMoreIcon, noDark: true)),
                  ))
            ],
          ),
          _buildTicker()
        ],
      ),
    );
  }

  Widget _buildTicker() {
    return Obx(() {
      tradeController.wsSlowSignal.value;

      MSXOnChainTickerModel? tickerModel = tradeController.ticker;
      double? rate = tickerModel?.priceChange ??
          tradeController.tokenDetail.value?.priceChange;
      String? rateStr;
      if (rate != null) {
        rateStr =
            '${rate < 0 ? '' : '+'}${rate.toDecimalString(minDigits: 2, scale: 2)}%';
      }
      bool flag = (rate ?? 0) < 0; //true:负数，false:正数

      Color crColor = flag
          ? context.cvColors().negative
          : context.cvColors().positive; //文字颜色
      Color bgColor = flag
          ? context.cvColors().negativeA10
          : context.cvColors().positiveA10; //背景色

      Color priceColor = context.cvColors().textFirst;
      if (tradeController.lastPrice.isNotEmpty) {
        Decimal price = tickerModel?.displayPrice?.decimal ?? Decimal.zero;
        Decimal lastPrice = tradeController.lastPrice.decimal;

        if (price > lastPrice) {
          priceColor = context.cvColors().positive;
        } else if (price < lastPrice) {
          priceColor = context.cvColors().negative;
        }
      }

      return Row(
        children: [
          // FittedBox(
          //   fit: BoxFit.scaleDown,
          //   child: Text(
          //     tickerModel?.price?.toIndentString() ?? '--',
          //     style: context.font14().copyWith(
          //         fontWeight: MSXUIConstants.fontWeight500,
          //         color: priceColor),
          //   ),
          // ),
          // SizedBox(width: 4,),
          //涨跌幅
          Container(
            margin: const EdgeInsets.only(left: 20, top: 2),
            // padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
            // decoration: BoxDecoration(
            //     color: bgColor,
            //     borderRadius: BorderRadius.circular(MSXUIConstants.px_2)),
            child: Text(
              rateStr ?? '--', // ws不停的变动的
              style: context
                  .font12()
                  .copyWith(color: crColor, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    });
  }

  SvgPicture _getSvgPicture(imagePath) {
    return SvgPicture.asset(
      imagePath,
      width: 24,
      height: 24,
      colorFilter:
          ColorFilter.mode(context.cvColors().textThird, BlendMode.srcATop),
    );
  }
}
