import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

class MSXFavSpotListItem extends StatefulWidget {
  const MSXFavSpotListItem({
    super.key,
    required this.bean,
    required this.index,
    this.controllerTag,
  });

  final MSXSpotQuotaListModel? bean;

  final int index;
  final String? controllerTag;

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

    controller = Get.find<MSXFavSpotController>(tag: widget.controllerTag);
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
          highlightColor: context.cvColors().cellClick,
          // CryptoCell：高 60、左右 16；logo 24 与文案间距 8，涨跌幅前间距 16
          child: Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              color: onLongPressedIndex == widget.index
                  ? context.cvColors().cellClick
                  : Colors.transparent,
              child: Row(
                children: [
                  MSXQuotaCoinIcon(
                    logo: widget.bean?.logo,
                    symbol: widget.bean?.baseCurrency,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _getNameAndPrice(),
                        _getVolAndConvertPriceWidget(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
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
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: kJCScreenUtil.screenWidth - 220,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  widget.bean?.baseCurrencyDisplayName ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.cvColors().textFirst.s15W500,
                ),
              ),
              const SizedBox(width: 2),
              Text(
                '/${widget.bean?.quoteCurrency?.toUpperCase() ?? ''}',
                style: context.cvColors().textSecond.s13W400,
              ),
            ],
          ),
        ),
        Expanded(
          child: AutoSizeText(
            widget.bean?.close ?? '--',
            maxLines: 1,
            textAlign: TextAlign.end,
            style: context.cvColors().textFirst.s15W500,
          ),
        ),
      ],
    );
  }

  /// 名称下方展示标的币种，右侧仍是折合价。
  Widget _getVolAndConvertPriceWidget() {
    final base = widget.bean?.baseCurrency?.trim() ?? '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            base.isEmpty ? '--' : base.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textSecond.s12W400,
          ),
        ),
        Text(
          widget.bean?.convert == null
              ? '--'
              : '${controller.convertCoinUnit}${widget.bean?.convert}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.cvColors().textSecond.s12W400,
        )
      ],
    );
  }

  /// 涨跌幅
  Widget _getChangeWidget() {
    return Align(
        alignment: Alignment.centerRight,
        child: MSXPercentChangeTag(
          change: widget.bean?.cr,
          isOnline: widget.bean?.isOnLine,
          width: 76,
          height: 28,
          borderRadius: 6,
        ));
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
            top: getBoundsFromGlobalPosition(context).top)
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
    final double statusBarHeight =
        window.viewPadding.top / window.devicePixelRatio;
    final RenderBox box = context.findRenderObject() as RenderBox;
    final Offset topLeft =
        box.localToGlobal(Offset.zero).translate(0, -statusBarHeight);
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
