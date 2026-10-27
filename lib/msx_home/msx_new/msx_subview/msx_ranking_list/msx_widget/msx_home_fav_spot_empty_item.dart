import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_spot/msx_fav_spot_empty_item.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

class MSXHomeFavSpotEmptyItem extends StatefulWidget {
  const MSXHomeFavSpotEmptyItem({
    super.key,
    this.bean,
    this.rwa = false,
  });

  final MSXSpotQuotaListModel? bean;

  /// 为 true 时勾选 RWA 现货推荐，避免写进币币自选。
  final bool rwa;

  @override
  State<MSXHomeFavSpotEmptyItem> createState() =>
      MSX_HomeFavSpotEmptyItemState();
}

class MSX_HomeFavSpotEmptyItemState extends State<MSXHomeFavSpotEmptyItem> {
  /// 列表页面控制器
  late MSXMarketRankingListController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXMarketRankingListController>();
  }

  @override
  Widget build(BuildContext context) {
    final selectedSymbols = widget.rwa
        ? controller.addRwaSpotToOptionalSymbolList
        : controller.addToOptionalSymbolList;
    var selected = selectedSymbols
            .firstWhereOrNull((element) => element == widget.bean?.symbol) !=
        null;
    return InkWell(
      onTap: () {
        setState(() {
          if (selected) {
            selectedSymbols.remove(widget.bean?.symbol);
          } else {
            widget.bean?.symbol?.let(
              (self) => selectedSymbols.add(self),
            );
          }
        });
      },
      // 首页自选空态卡片：与行情自选现货一致，高 86、内边距 16
      child: Container(
        padding: const EdgeInsets.all(MSXUIConstants.px_16),
        decoration: BoxDecoration(
          color: context.cvColors().layerCard,
          borderRadius: const BorderRadius.all(
            Radius.circular(MSXUIConstants.px_8),
          ),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 20,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  MSXQuotaCoinIcon(
                    logo: widget.bean?.logo,
                    symbol: widget.bean?.baseCurrency,
                    size: MSXUIConstants.px_16,
                  ),
                  const SizedBox(width: 4),
                  Expanded(child: _buildPairName(context)),
                  _buildCheckIcon(context, selected),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _priceText(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.cvColors().textFirst.s12W400,
                  ),
                ),
                Text(
                  widget.bean?.cr ?? '--',
                  style: widget.bean?.cr?.contains('-') == true
                      ? context.cvColors().negative.s12W400
                      : context.cvColors().positive.s12W400,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 沿用原有 BTC / USDT 展示，不改写接口下发的币种名
  Widget _buildPairName(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            widget.bean?.baseCurrencyDisplayName ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textFirst.s14W600.copyWith(height: 1),
            strutStyle: const StrutStyle(
              fontSize: 14,
              height: 1,
              forceStrutHeight: true,
            ),
          ),
        ),
        Text(
          ' / ${widget.bean?.quoteCurrency?.toUpperCase() ?? ''}',
          style: context.cvColors().textSecond.s12W400.copyWith(height: 1),
          strutStyle: const StrutStyle(
            fontSize: 14,
            height: 1,
            forceStrutHeight: true,
          ),
        ),
      ],
    );
  }

  Widget _buildCheckIcon(BuildContext context, bool selected) {
    return SizedBox(
      width: 20,
      height: 20,
      child: selected
          ? SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxQuotaFavEmptyItemCheck),
              width: 20,
              height: 20,
              fit: BoxFit.contain,
            )
          : SvgPicture.asset(
              context.assetNoDark(
                  MsximageAsset.assetSvgMsxIconsCommonCircleUnselected),
              width: 20,
              height: 20,
              fit: BoxFit.contain,
              colorFilter: ColorFilter.mode(
                context.cvColors().textThird,
                BlendMode.srcATop,
              ),
            ),
    );
  }

  String _priceText() {
    return msxFavoriteEmptyLastPrice(widget.bean?.close);
  }
}
