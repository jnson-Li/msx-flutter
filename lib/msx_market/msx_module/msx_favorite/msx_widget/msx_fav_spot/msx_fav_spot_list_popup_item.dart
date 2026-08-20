import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_static_data.dart';

import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';

class MSXFavSpotListPopupItem extends StatefulWidget {
  const MSXFavSpotListPopupItem({
    super.key,
    required this.bean,
    this.clickSymbolCallback,
  });

  final MSXSpotQuotaListModel? bean;
  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;

  @override
  State<MSXFavSpotListPopupItem> createState() => MSX_FavSpotListPopupItemState();
}

class MSX_FavSpotListPopupItemState extends State<MSXFavSpotListPopupItem> {
  /// 列表页面控制器
  late MSXFavSpotController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavSpotController>();
  }

  @override
  Widget build(BuildContext context) {
    var etfConfig = MSXEtfMarketConfigRepository()
        .getEtfMarketConfig(symbol: widget.bean?.symbol ?? '');
    return Material(
      color: context.cvColors().bgFirst,
      child: InkWell(
        splashColor: context.cvColors().splashColor,
        highlightColor: context.cvColors().highlightColor,
        onTap: () {
          ///切换市场的点击事件
          var map = MSXSymbolCallbackModel().get(
              bizType: MSXBizType.spot,
              isEtf: etfConfig != null,
              symbol: widget.bean?.symbol ?? '');
          if (etfConfig != null) {
            MSXSpotTradePrefs.setSpotTradeSymbol(widget.bean?.symbol ?? '',
                bizType:MSXBizType.spot, isEtf: true);
          }
          widget.clickSymbolCallback?.call(map);
        },
        child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.px_20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: kJCScreenUtil.screenWidth - 220),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                                text: widget.bean?.baseCurrencyDisplayName ?? '',
                                style: context.font16().copyWith(
                                  // height: 1,
                                    fontWeight: MSXFontWeightXT.medium,
                                    color: context
                                        .cvColors()
                                        .textFirst)),
                            TextSpan(
                                text:
                                ' / ${widget.bean?.quoteCurrency?.toUpperCase() ?? ''}',
                                style: context.font14().copyWith(
                                  // height: 1,
                                    color: context
                                        .cvColors()
                                        .textSecond)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(
                      width: 4,
                    ),
                  ],
                ),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AutoSizeText(
                          MSXSpotTradeStaticData().showIndent
                              ? widget.bean?.closeIntentString ?? '--'
                              : widget.bean?.close ?? '--',
                          maxLines: 1,
                          textAlign: TextAlign.end,
                          style: context
                              .font16()
                              .copyWith(fontWeight: MSXFontWeightXT.medium),
                        ),
                        const SizedBox(
                          height: MSXUIConstants.px_2,
                        ),
                        AutoSizeText(
                          widget.bean?.cr ?? '--',
                          maxLines: 1,
                          textAlign: TextAlign.end,
                          style: context.h5().copyWith(
                              color: widget.bean?.cr?.contains('-') == true
                                  ? context.cvColors().negative
                                  : context.cvColors().positive),
                        )
                      ],
                    ),
                    const SizedBox(
                      width: 20,
                    ),
                    InkWell(
                      onTap: () {
                        String symbol = widget.bean?.symbol ?? '';
                        controller.deleteFavorite(context: context, symbol: symbol, isPopup: true);
                      },
                      child: SvgPicture.asset(
                        MsximageAsset.assetSvgMsxFuturesFavorites,
                        fit: BoxFit.fill,
                        width: 20,
                        height: 20,
                        colorFilter: ColorFilter.mode(
                            widget.bean?.isOptional == true
                                ? context.cvColors().orange
                                : context.cvColors().buttonDisabledColor,
                            BlendMode.srcATop),
                      ),
                    ),
                  ],
                )
              ],
            )),
      ),
    );
  }
}
