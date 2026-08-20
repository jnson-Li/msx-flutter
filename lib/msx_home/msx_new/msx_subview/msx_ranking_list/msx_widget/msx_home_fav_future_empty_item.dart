import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_future_list_controller.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

class MSXHomeFavFutureEmptyItem extends StatefulWidget {
  const MSXHomeFavFutureEmptyItem({
    super.key,
    this.bean,
  });

  final MSXFuturesQuotaListBean? bean;

  @override
  State<MSXHomeFavFutureEmptyItem> createState() => MSX_HomeFavFutureEmptyItemState();
}

class MSX_HomeFavFutureEmptyItemState extends State<MSXHomeFavFutureEmptyItem> {
  /// 列表页面控制器
  late MSXMarketRankingListController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXMarketRankingListController>();
  }

  @override
  Widget build(BuildContext context) {
    var selected = controller.addFutureToOptionalSymbolList
            .firstWhereOrNull((element) => element == widget.bean?.symbol) !=
        null;
    return InkWell(
      onTap: () {
        setState(() {
          if (selected) {
            controller.addFutureToOptionalSymbolList
                .remove(widget.bean?.symbol);
          } else {
            widget.bean?.symbol?.let((self) {
              controller.addFutureToOptionalSymbolList.add(self);
            });
          }
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: MSXUIConstants.px_12,
        ),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border:
              BoxBorder.all(color: context.cvColors().borderStrong, width: 0.5),
        ),
        height: 64,
        alignment: Alignment.centerLeft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        _getSymbolShow(widget.bean),
                        style: context.cvColors().textFirst.s16W500,
                      ),
                      // const SizedBox(width: 4),
                      // Text(
                      //   _getTypeName(widget.bean),
                      //   style: context.cvColors().textSecond.s10W400,
                      // ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.bean?.cr ?? '--',
                        style: widget.bean?.cr?.contains('-') == true
                            ? context.cvColors().negative.s12W500
                            : context.cvColors().positive.s12W500,
                      ),
                    ],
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

  /// 获取市场名显示
  String _getSymbolShow(MSXFuturesQuotaListBean? bean) {
    String? name = '';
    if (bean?.contractType == 'PERPETUAL') {
      name = bean?.symbol;
    } else if (bean?.contractType == 'PREDICT') {
      name = MSXAppInfoManager().languageIsSimpleChinese() ||
              MSXAppInfoManager().languageIsTwChinese()
          ? bean?.cnName
          : bean?.enName;
    } else {
      name = bean?.pair;
    }
    return name?.replaceAll("_", "").toUpperCase() ?? "--";
  }
}
