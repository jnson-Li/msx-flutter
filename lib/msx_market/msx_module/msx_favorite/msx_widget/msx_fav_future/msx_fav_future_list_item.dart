import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_future_list_controller.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

class MSXFavFutureListItem extends StatefulWidget {
  const MSXFavFutureListItem({
    super.key,
    required this.bean,
    required this.index,
  });

  final MSXFuturesQuotaListBean? bean;

  final int index;

  @override
  State<MSXFavFutureListItem> createState() => MSX_FavFutureListItemState();
}

class MSX_FavFutureListItemState extends State<MSXFavFutureListItem> {
  int? onLongPressedIndex;

  /// 列表页面控制器
  late MSXFavFutureController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavFutureController>();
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
            ),
          ),
        ),
      ),
    );
  }

  /// 交易对名称 & 价格
  Widget _getNameAndPrice() {
    return Row(
      children: [
        MSXPerpetualTagWidget(
          leftTitle: _getSymbolShow(widget.bean),
          leftTextStyle: context.cvColors().textFirst.s15W500,
          shouldAddSizedBox: true,
          rightTitle: _getTypeName(widget.bean),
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
        width: 76,
        height: 28,
        borderRadius: 6,
      )
      // Container(
      //   width: 74,
      //   height: 28,
      //   alignment: Alignment.center,
      //   decoration: BoxDecoration(
      //     color: widget.bean?.cr?.contains('-') == true
      //         ? context.cvColors().negative
      //         : context.cvColors().positive,
      //     borderRadius: const BorderRadius.all(
      //       Radius.circular(MSXUIConstants.px_4),
      //     ),
      //   ),
      //   child: AutoSizeText(
      //     widget.bean?.cr ?? '--',
      //     maxLines: 1,
      //     minFontSize: 1,
      //     style: context.cvColors().textWhite.s14W500,
      //   ),
      // ),
    );
  }

  /// 获取市场的类型名称
  String _getTypeName(MSXFuturesQuotaListBean? bean) {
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

  // 处理添加自选，置顶，删除自选，编辑自选的点击事件
  void dealItemClick(int itemId,
      {required String symbol,
      int mType = 0,
      String? contractType,
      String? cnName,
      String? enName}) {
    switch (itemId) {
      case 0:
        if (mType == 0) {
          controller.addFavorite(
            context: context,
            symbol: symbol,
            contractType: contractType,
            cnName: cnName,
            enName: enName,
          );
        } else {
          controller.deleteFavorite(
            context: context,
            symbol: symbol,
            contractType: contractType,
            cnName: cnName,
            enName: enName,
            toggleOnly: true,
          );
        }
        break;
      case 1:
        controller.singleTop(
          symbol: symbol,
          contractType: contractType,
        );
        break;
      case 2:
        controller.deleteFavorite(
          context: context,
          symbol: symbol,
          contractType: contractType,
          cnName: cnName,
          enName: enName,
        );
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
          contractType: widget.bean?.contractType,
          cnName: widget.bean?.cnName,
          enName: widget.bean?.enName,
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
          type: widget.bean?.isUcontract == true
              ? MSXKlineMarketType.uType
              : MSXKlineMarketType.cType,
          symbol: self,
        ),
      ),
    );
  }
}
