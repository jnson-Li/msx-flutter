import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_controller/msx_fav_edit_list_controller.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_checkbox_with_text.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';

class MSXFavEditListContentItem extends StatefulWidget {
  const MSXFavEditListContentItem({super.key, this.bean, required this.bizType});

  final MSXBizType bizType;
  final MSXSpotSymbolStar? bean;

  @override
  State<MSXFavEditListContentItem> createState() => MSX_FavEditListContentItemState();
}

class MSX_FavEditListContentItemState extends State<MSXFavEditListContentItem> {
  /// 控制器
  late MSXFavEditListController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavEditListController>(tag: widget.bizType.value);
  }

  @override
  Widget build(BuildContext context) {
    Widget nameWidget;
    if (widget.bizType == MSXBizType.spot) {
      nameWidget = EasyRichText(
        widget.bean?.symbolDisplayName?.replaceAll('_', ' / ') ?? '--',
        defaultStyle: context.cvColors().textFirst.s16W500.copyWith(
          height: 1,
        ),
        patternList: [
          EasyRichTextPattern(
            targetString: widget.bean?.symbolDisplayName?.split('_')[0],
            style: context.cvColors().textFirst.s16W500.copyWith(
              height: 1,
            ),
          )
        ],
      );
    } else if (widget.bizType == MSXBizType.onChain) {
      nameWidget = Text(
        widget.bean?.symbolDisplayName?.replaceAll('_', '') ?? '--',
        style: context.cvColors().textFirst.s16W500,
        strutStyle: const StrutStyle(
          forceStrutHeight: true,
        ),
      );
    } else {
      nameWidget = MSXPerpetualTagWidget(
        leftTitle: widget.bean?.symbolDisplayName?.replaceAll('_', '') ?? '--',
        shouldAddSizedBox: true,
        rightTitle: _obtainTypeName(context, widget.bean),
      );
    }

    return Container(
      key: ValueKey(widget.bean?.symbol),
      color: context.cvColors().bgFirst,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 2,
            child: Container(
              height: MSXUIConstants.px_48,
              padding: const EdgeInsets.only(left: MSXUIConstants.px_16),
              alignment: Alignment.centerLeft,
              child: MSXCheckboxWithText(
                isChecked: widget.bean?.isSelect == true,
                cbAfter: nameWidget,
                onChange: (value) {
                  controller.changeSingle(bean: widget.bean, value: value);
                },
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () {
                  controller.singleTop(bean: widget.bean);
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(5, 5, 0, 5),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxQuotaSetTopIcon, noDark: true),
                    width: 21,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textThird,
                      BlendMode.srcATop,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: MSXUIConstants.px_16),
            child: Align(
              alignment: Alignment.centerRight,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxQuotaDragIcon, noDark: true),
                width: 21,
                height: 20,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textThird,
                  BlendMode.srcATop,
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
