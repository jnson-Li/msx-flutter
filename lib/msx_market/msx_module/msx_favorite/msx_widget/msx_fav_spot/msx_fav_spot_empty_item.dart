import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';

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
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.px_12,
        ),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
        ),
        alignment: Alignment.center,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: widget.bean?.baseCurrencyDisplayName ?? '',
                          style: context.cvColors().textFirst.s16W500,
                        ),
                        TextSpan(
                          text:
                              ' / ${widget.bean?.quoteCurrency?.toUpperCase() ?? ''}',
                          style: context.cvColors().textSecond.s12W400,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    widget.bean?.cr ?? '--',
                    style: widget.bean?.cr?.contains('-') == true
                        ? context.cvColors().negative.s12W500
                        : context.cvColors().positive.s12W500,
                  ),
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
                    context
                        .assetNoDark(MsximageAsset.assetSvgMsxIconsCommonCircleUnselected),
                    colorFilter: ColorFilter.mode(
                      selected
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird,
                      BlendMode.srcATop,
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
