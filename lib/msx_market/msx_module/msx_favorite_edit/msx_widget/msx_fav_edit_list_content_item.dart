import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_controller/msx_fav_edit_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';

class MSXFavEditListContentItem extends StatefulWidget {
  const MSXFavEditListContentItem({
    super.key,
    this.bean,
    required this.bizType,
    this.rwaMarket,
  });

  /// 设计稿自选编辑 cell 高度
  static const double itemHeight = MSXUIConstants.px_60;

  final MSXBizType bizType;
  final MSXRwaOptionalMarket? rwaMarket;
  final MSXSpotSymbolStar? bean;

  @override
  State<MSXFavEditListContentItem> createState() =>
      MSX_FavEditListContentItemState();
}

class MSX_FavEditListContentItemState extends State<MSXFavEditListContentItem> {
  /// 控制器
  late MSXFavEditListController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavEditListController>(
      tag: MSXFavEditListController.tagOf(
        bizType: widget.bizType,
        rwaMarket: widget.rwaMarket,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 自选编辑 cell：高 60、左右 16；左侧 16 方框 + 12 + BTC 15/500 /USDT 13/400；右侧 134 置顶/拖动 20
    return Container(
      key: ValueKey(widget.bean?.symbol),
      height: MSXFavEditListContentItem.itemHeight,
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () {
                controller.changeSingle(
                  bean: widget.bean,
                  value: widget.bean?.isSelect != true,
                );
              },
              child: Row(
                children: [
                  AbsorbPointer(
                    child: MSXCheckbox(
                      value: widget.bean?.isSelect == true,
                      size: MSXUIConstants.px_16,
                      noWithText: true,
                    ),
                  ),
                  const SizedBox(width: MSXUIConstants.px_12),
                  Expanded(child: _obtainNameWidget(context)),
                ],
              ),
            ),
          ),
          SizedBox(
            width: MSXFavEditListHeader.actionColumnWidth,
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () {
                        controller.singleTop(bean: widget.bean);
                      },
                      child: SvgPicture.asset(
                        ImagesIconAsset.assetSvgArrowLineUp,
                        width: MSXUIConstants.px_20,
                        height: MSXUIConstants.px_20,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcATop,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: SvgPicture.asset(
                      ImagesIconAsset.assetSvgMenu,
                      width: MSXUIConstants.px_20,
                      height: MSXUIConstants.px_20,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcATop,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _obtainNameWidget(BuildContext context) {
    if (widget.bizType == MSXBizType.spot) {
      return _obtainSpotPairName(context);
    }
    if (widget.bizType == MSXBizType.onChain) {
      return Text(
        widget.bean?.symbolDisplayName?.replaceAll('_', '') ?? '--',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.cvColors().textFirst.s15W500,
      );
    }
    return MSXPerpetualTagWidget(
      leftTitle: widget.bean?.symbolDisplayName?.replaceAll('_', '') ?? '--',
      leftTextStyle: context.cvColors().textFirst.s15W500,
      shouldAddSizedBox: true,
      rightTitle: _obtainTypeName(context, widget.bean),
    );
  }

  /// 现货展示 BTC + /USDT，与行情 CryptoCell 标题一致
  Widget _obtainSpotPairName(BuildContext context) {
    final raw = widget.bean?.symbolDisplayName ?? widget.bean?.symbol ?? '';
    final baseName = _splitBaseName(raw);
    final quoteName = _splitQuoteName(raw);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          child: Text(
            baseName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textFirst.s15W500,
          ),
        ),
        if (quoteName != null) ...[
          const SizedBox(width: 2),
          Text(
            '/$quoteName',
            style: context.cvColors().textSecond.s13W400,
          ),
        ],
      ],
    );
  }

  String _splitBaseName(String raw) {
    if (raw.isEmpty) {
      return '--';
    }
    if (raw.contains('_')) {
      return raw.substring(0, raw.indexOf('_'));
    }
    if (raw.contains('/')) {
      return raw.substring(0, raw.indexOf('/'));
    }
    return raw;
  }

  String? _splitQuoteName(String raw) {
    if (raw.contains('_')) {
      return raw.substring(raw.indexOf('_') + 1);
    }
    if (raw.contains('/')) {
      return raw.substring(raw.indexOf('/') + 1);
    }
    return null;
  }

  String _obtainTypeName(BuildContext context, MSXSpotSymbolStar? bean) {
    String name = context.l10n().market_future_swap_short; //永续
    if (bean?.contractType != 'PERPETUAL') {
      var names = MSXAppInfoManager().languageIsSimpleChinese() ||
              MSXAppInfoManager().languageIsTwChinese()
          ? bean?.cnName
          : bean?.enName;
      var namesSplit = names?.split(" ");
      name = "${namesSplit?[1]} ${namesSplit?[2].substring(2, 6)}";
    }
    return name;
  }
}
