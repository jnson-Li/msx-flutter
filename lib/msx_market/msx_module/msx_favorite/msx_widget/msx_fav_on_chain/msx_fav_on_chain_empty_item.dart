import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_quota_constants.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';

class MSXFavOnChainEmptyItem extends StatefulWidget {
  const MSXFavOnChainEmptyItem({super.key, required this.bean});

  final MSXOnChainMarketModel bean;

  @override
  State<MSXFavOnChainEmptyItem> createState() => MSX_FavSpotEmptyItemState();
}

class MSX_FavSpotEmptyItemState extends State<MSXFavOnChainEmptyItem> {
  /// 列表页面控制器
  late MSXFavOnChainController controller;

  @override
  void initState() {
    super.initState();

    controller = favOnChainController;
  }

  @override
  Widget build(BuildContext context) {
    var selected = controller.addToOptionalSymbolList.firstWhereOrNull(
          (element) {
            final eAddress = element.symbol.contractAddress;
            final address = widget.bean.symbol.contractAddress;
            return eAddress == address;
          },
        ) !=
        null;
    return InkWell(
      onTap: () {
        setState(() {
          if (selected) {
            controller.addToOptionalSymbolList.remove(widget.bean);
          } else {
            controller.addToOptionalSymbolList.add(widget.bean);
          }
          controller.updateMultiAddButtonStatus();
        });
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
        child: Obx(() {
          MSXOnChainTickerModel? ticker = widget.bean.ticker.value;
          return Row(
            children: [
              _buildIcon(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      widget.bean.symbol.symbol ?? '',
                      style: context.cvColors().textFirst.s16W500,
                    ),
                    _buildChange(ticker),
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
                      context.assetNoDark(
                          MsximageAsset.assetSvgMsxIconsCommonCircleUnselected),
                      colorFilter: ColorFilter.mode(
                        selected
                            ? context.cvColors().textFirst
                            : context.cvColors().textThird,
                        BlendMode.srcATop,
                      ),
                    ),
            ],
          );
        }),
      ),
    );
  }

  /// 图标
  Widget _buildIcon() {
    return MSXOnChainSymbolAvatarWidget(
      name: widget.bean.symbol.symbol ?? '',
      chainName: widget.bean.symbol.chain ?? '',
      symbolImage: widget.bean.symbol.image,
      chainImage: widget.bean.symbol.chainImage,
      height: 28,
      width: 28,
      chainWidth: 12,
      chainHeight: 12,
    );
  }

  /// 涨跌幅
  Widget _buildChange(MSXOnChainTickerModel? ticker) {
    double? priceChange = ticker?.priceChange ?? widget.bean.symbol.priceChange;
    String priceChangeString;
    if (priceChange == null) {
      priceChangeString = '--';
    } else if (priceChange >= 0) {
      if (priceChange > MSXQuotaConstants.onChainMaxPriceChange) {
        priceChangeString = '>${MSXQuotaConstants.onChainMaxDisplayPC}%';
      } else {
        priceChangeString = '+${priceChange.toDecimalString(scale: 2)}%';
      }
    } else {
      priceChangeString = '${priceChange.toDecimalString(scale: 2)}%';
    }

    return AutoSizeText(
      priceChangeString,
      maxLines: 1,
      minFontSize: 8,
      overflow: TextOverflow.ellipsis,
      style: priceChangeString.contains('-') == true
          ? context.cvColors().negative.s12W500
          : context.cvColors().positive.s12W500,
    );
  }
}
