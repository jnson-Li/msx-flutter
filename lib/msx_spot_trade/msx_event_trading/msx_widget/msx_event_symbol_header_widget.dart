import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_currency_model.dart';

///现货交易页面顶部的市场，导航按钮的显示组件
class MSXEventSymbolHeaderWidget extends StatefulWidget {
  const MSXEventSymbolHeaderWidget({
    super.key,
    this.symbolConfig,
    required this.changeSymbolCallBack,
    required this.moreCallBack,
  });

  final VoidCallback changeSymbolCallBack;

  //当前市场
  final MSXEventCurrencyModel? symbolConfig;

  final VoidCallback moreCallBack;

  @override
  State<StatefulWidget> createState() {
    return MSXEventSymbolHeaderWidgetState();
  }
}

class MSXEventSymbolHeaderWidgetState extends State<MSXEventSymbolHeaderWidget> {
  @override
  void initState() {
    super.initState();
  }

  @override
  void didUpdateWidget(covariant MSXEventSymbolHeaderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    return _getHeadMarketWidget(context);
  }

  Widget _getHeadMarketWidget(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 16,bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              //左侧市场名称以其图表
              InkWell(
                onTap: () {
                  widget.changeSymbolCallBack.call();
                },
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: kJCScreenUtil.screenWidth - 220),
                      child: AutoSizeText(
                        widget.symbolConfig?.displayName ?? '',
                        style: context.cvColors().textFirst.s18W600,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(
                      width: MSXUIConstants.px_4,
                    ),
                    SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonArrowDown),
                      width: 16,
                      height: 16,
                      colorFilter:
                          ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                    ),
                  ],
                ),
              ),
              Expanded(child: Container()),
              InkWell(
                  onTap: () {
                    widget.moreCallBack();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(left: 12, right: 16),
                    child: _getSvgPicture(
                        context.asset(MsximageAsset.assetSvgMsxSpotMoreIcon, noDark: true)),
                  ))
            ],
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
      colorFilter: ColorFilter.mode(color ?? context.cvColors().textThird, BlendMode.srcATop),
    );
  }
}
