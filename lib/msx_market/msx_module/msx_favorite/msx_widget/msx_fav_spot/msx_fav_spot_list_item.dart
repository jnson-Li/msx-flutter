import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';

class MSXFavSpotListItem extends StatefulWidget {
  const MSXFavSpotListItem({
    super.key,
    required this.bean,
    required this.index,
  });

  final MSXSpotQuotaListModel? bean;

  final int index;

  @override
  State<MSXFavSpotListItem> createState() => MSX_FavSpotListItemState();
}

class MSX_FavSpotListItemState extends State<MSXFavSpotListItem> {
  int? onLongPressedIndex;

  /// 列表页面控制器
  late MSXFavSpotController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavSpotController>();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: longPress,
      child: Material(
        color: context.cvColors().bgFirst,
        child: InkWell(
          onTap: onTap,
          splashColor: Colors.transparent,
          highlightColor: context.cvColors().bgSecond,
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              color: onLongPressedIndex == widget.index
                  ? context.cvColors().bgSecond
                  : Colors.transparent,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _getNameAndPrice(),
                        _getVolAndConvertPriceWidget(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 25),
                  _getChangeWidget(),
                ],
              )),
        ),
      ),
    );
  }

  /// 交易对名称 & 价格
  Widget _getNameAndPrice() {
    return Row(
      children: [
        Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: kJCScreenUtil.screenWidth - 220,
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: widget.bean?.baseCurrencyDisplayName ?? '',
                      style: context.cvColors().textFirst.s16W500,
                    ),
                    TextSpan(
                      text:
                          ' / ${widget.bean?.quoteCurrency?.toUpperCase() ?? ''}',
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: AutoSizeText(
            widget.bean?.close ?? '--',
            maxLines: 1,
            textAlign: TextAlign.end,
            style: context.cvColors().textFirst.s16W500,
          ),
        ),
      ],
    );
  }

  /// 交易量 & 折合价格
  Widget _getVolAndConvertPriceWidget() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            '${widget.bean?.vol?.toAbbreviationString(context) ?? '--'} ${widget.bean?.quoteCurrency?.toUpperCase()}',
            style: context.cvColors().textThird.s12W400,
          ),
        ),
        Text(
          widget.bean?.convert == null
              ? '--'
              : '${controller.convertCoinUnit}${widget.bean?.convert}',
          style: context.cvColors().textThird.s12W400,
        )
      ],
    );
  }

  /// 涨跌幅
  Widget _getChangeWidget() {
    return Align(
      alignment: Alignment.centerRight,
      child: MSXPercentChangeTag(change: widget.bean?.cr,isOnline: widget.bean?.isOnLine)
    );
  }

  //处理添加自选，置顶，删除自选，编辑自选的点击事件
  void dealItemClick(int itemId, {required String symbol, int mType = 0}) {
    switch (itemId) {
      case 0:
        controller.deleteFavorite(context: context, symbol: symbol);
        break;
      case 1:
        controller.singleTop(symbol: symbol);
        break;
      case 2:
        controller.deleteFavorite(context: context, symbol: symbol);
        break;
      case 3:
        controller.gotoFavoriteEdit(context: context);
        break;
    }
  }

  /// 长按弹出菜单
  void longPress(detail) {
    setState(() {
      onLongPressedIndex = widget.index;
    });
    showSpotItemSelectedDialog(
            context: context,
            isOptionalPage: true,
            isAddOptional: widget.bean?.isOptional != true,
            symbol: widget.bean?.symbol,
            top: getBoundsFromGlobalPosition(context).top - 40)
        .then((value) {
      if (value != null) {
        var valueAs = value['item'] as List<dynamic>;
        dealItemClick(
          valueAs[1],
          symbol: valueAs[0],
          mType: valueAs[2] == true ? 0 : 1,
        );
      }
      setState(() {
        onLongPressedIndex = null;
      });
    });
  }

  /// 长按获取位置
  Rect getBoundsFromGlobalPosition(BuildContext context) {
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final double statusBarHeight = window.viewPadding.top / window.devicePixelRatio;
    final RenderBox box = context.findRenderObject() as RenderBox;
    final Offset topLeft = box.localToGlobal(Offset.zero).translate(0, -statusBarHeight);
    final Size size = box.size;
    return topLeft & size;
  }


  /// 点击事件
  void onTap() {
    setState(() {
      onLongPressedIndex = null;
    });
    //跳转到k线页面
    widget.bean?.symbol?.let(
      (self) => context.push(
        MSXRouterManifest.kLineMainPage(
          type: MSXKlineMarketType.spot,
          symbol: self,
          initPrice: widget.bean?.close ?? '--',
        ),
      ),
    );
  }
}
