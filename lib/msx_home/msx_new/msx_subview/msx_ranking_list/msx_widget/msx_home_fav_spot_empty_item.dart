import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

class MSXHomeFavSpotEmptyItem extends StatefulWidget {
  const MSXHomeFavSpotEmptyItem({super.key, this.bean,});

  final MSXSpotQuotaListModel? bean;
  @override
  State<MSXHomeFavSpotEmptyItem> createState() => MSX_HomeFavSpotEmptyItemState();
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
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border: BoxBorder.all(color: context.cvColors().borderStrong, width: 0.5),
        ),
        alignment: Alignment.centerLeft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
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
                  const SizedBox(height: 2),
                  Text(
                    widget.bean?.cr ?? '--',
                    style: widget.bean?.cr?.contains('-') == true
                        ? context.cvColors().negative.s12W500
                        : context.cvColors().positive.s12W500,
                  ),
                ],
              ),
            ),
            SvgPicture.asset(
              selected
                  ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                  : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcATop,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
