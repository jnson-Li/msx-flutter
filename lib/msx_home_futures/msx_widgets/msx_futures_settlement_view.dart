
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

enum MSXJCFuturesSettlementType {
  /// 结算中
  settlement,
  /// 暂停交易
  suspendTrading
}

class MSXJCFuturesSettlementView extends ConsumerStatefulWidget {
  const MSXJCFuturesSettlementView({
    super.key,
    this.settlementType = MSXJCFuturesSettlementType.settlement,
  });

  final MSXJCFuturesSettlementType settlementType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesSettlementViewState();
  }
}

class MSXJCFuturesSettlementViewState extends ConsumerState<MSXJCFuturesSettlementView> {

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    String bgImagePath = isDark ? MsximageAsset.assetWebpMsxSpotDepthBgDark : MsximageAsset.assetWebpMsxSpotDepthBg;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage(bgImagePath),
          fit: BoxFit.fill,
        ),
      ),
      child: _centerContainer(),
    );
  }

  /// 中间的图标和文字
  Widget _centerContainer() {
    var isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    String imageNamePath = isDark ? "assets/spot_trade/pause_trade_img_dark.svg" : "assets/spot_trade/pause_trade_img.svg";
    String textValue = context.l10n().pause_trade;
    double imageWidth = 95;
    double imageHeight = 103;
    if(widget.settlementType == MSXJCFuturesSettlementType.settlement) {
      /// 结算中
      imageNamePath = isDark ? "assets/futures/futures_settlement_dark.svg" : "assets/futures/futures_settlement.svg";
      textValue = "${context.l10n().futures_settlement}...";
      imageWidth = 105;
      imageHeight = 97;
    }
    return SizedBox(
      width: 106,
      height: imageHeight + 20,
      child: Column(
        children: [
          Container(
            width: imageWidth,
            alignment: Alignment.center,
            child: !imageNamePath.endsWith("svg") ? Image(
              image: AssetImage(context.asset(imageNamePath)),
            ) : SvgPicture.asset(
                imageNamePath,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textDisable,
                    BlendMode.srcATop
                )
            ),
          ),
          Container(
            alignment: Alignment.center,
            child: Text(textValue, style: context.h3().copyWith(
              color: context.cvColors().blackWhiteA40,
              height: 1,
            ),),
          ),
        ],
      ),
    );
  }

}
