import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

/// 自选空态卡片左下角展示最新价，没有价格时用占位符。
String msxFavoriteEmptyLastPrice(String? close) {
  if (close == null || close.isEmpty) {
    return '--';
  }
  return close;
}

class MSXFavSpotEmptyItem extends StatefulWidget {
  const MSXFavSpotEmptyItem({super.key, this.bean});

  final MSXSpotQuotaListModel? bean;

  @override
  State<MSXFavSpotEmptyItem> createState() => MSX_FavSpotEmptyItemState();
}

class MSX_FavSpotEmptyItemState extends State<MSXFavSpotEmptyItem> {
  /// 列表页面控制器
  late MSXFavSpotController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavSpotController>();
  }

  @override
  Widget build(BuildContext context) {
    var selected = controller.addToOptionalSymbolList
            .firstWhereOrNull((element) => element == widget.bean?.symbol) !=
        null;
    return InkWell(
      onTap: () {
        setState(() {
          if (selected) {
            controller.addToOptionalSymbolList.remove(widget.bean?.symbol);
          } else {
            widget.bean?.symbol?.let(
              (self) => controller.addToOptionalSymbolList.add(self),
            );
          }
        });
      },
      // 自选空态卡片：高 86、内边距 16；上行 logo+币名+勾选，下行最新价+涨跌幅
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
