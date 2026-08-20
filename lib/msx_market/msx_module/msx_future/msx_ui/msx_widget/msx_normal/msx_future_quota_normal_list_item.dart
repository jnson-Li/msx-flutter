import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_list_item.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';

class MSXFutureQuotaNormalItem extends StatefulWidget {
  const MSXFutureQuotaNormalItem({
    super.key,
    required this.bean,
    required this.index,
    required this.controller,
  });

  final MSXFuturesQuotaListBean bean;
  final int index;
  final MSXFutureQuotaListController controller;

  @override
  State<MSXFutureQuotaNormalItem> createState() => MSX_JuFutureQuotaNormalItemState();
}

class MSX_JuFutureQuotaNormalItemState extends State<MSXFutureQuotaNormalItem> {
  int? _onLongPressedIndex;

  late MSXFutureQuotaListController controller;

  @override
  void initState() {
    super.initState();

    controller = widget.controller;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: Material(
        color: context.cvColors().bgFirst,
        child: InkWell(
          onTap: onTap,
          splashColor: Colors.transparent,
          highlightColor: context.cvColors().bgSecond,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            color: _onLongPressedIndex == widget.index
                ? context.cvColors().bgSecond
                : Colors.transparent,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _createNameAndPrice(),
                      _createVolAndConvert(),
                    ],
                  ),
                ),
                const SizedBox(width: 25),
                _createChange(),
              ],
            ),
          ),
        ),
      ),
    );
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

  /// 获取市场的类型名称
  String _getTypeName(MSXFuturesQuotaListBean? bean) {
    String name = context.l10n().market_future_swap_short; //永续
    if (bean?.contractType != 'PERPETUAL') {
      var names =
          MSXAppInfoManager().languageIsSimpleChinese() || MSXAppInfoManager().languageIsTwChinese()
              ? bean?.cnName
              : bean?.enName;
      var namesSplit = names?.split(" ");
      if (namesSplit != null && namesSplit.length > 2 && (namesSplit[2].length) >= 6) {
        name = "${namesSplit[1]} ${namesSplit[2].substring(2, 6)}";
      } else {
        name = names ?? '';
      }
    }
    return name;
  }

  /// 获取市场名显示
  String _getSymbolShow(MSXFuturesQuotaListBean? bean) {
    String? name = '';
    if (bean?.contractType == 'PERPETUAL') {
      name = bean?.symbol;
    } else if (bean?.contractType == 'PREDICT') {
      name = MSXAppInfoManager().languageIsSimpleChinese() || MSXAppInfoManager().languageIsTwChinese()
          ? bean?.cnName
          : bean?.enName;
    } else {
      name = bean?.pair;
    }
    return name?.replaceAll("_", "").toUpperCase() ?? "--";
  }

  /// 添加或删除
  void dealItemClick(int itemId,
      {required String symbol,
      int mType = 0,
      String? contractType,
      String? cnName,
      String? enName}) {
    if (itemId == 0) {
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
            enName: enName);
      }
    }
  }

  /// 涨跌幅
  Widget _createChange() {
    return Align(
      alignment: Alignment.centerRight,
      child: MSXPercentChangeTag(change:widget.bean.cr)
    );
  }

  /// 交易量 & 折合
  Widget _createVolAndConvert() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Offstage(
          offstage: widget.bean.isOptional != true,
          child: Container(
            padding: const EdgeInsets.only(right: 2),
            child: SvgPicture.asset(
              MsximageAsset.assetSvgMsxQuotaFavStarFill,
              width: 12,
              height: 12,
            ),
          ),
        ),
        Expanded(
          child: Text(
            '${widget.bean.vol?.toAbbreviationString(context) ?? '--'} ${widget.bean.quoteCurrency?.toUpperCase()}',
            style: context.cvColors().textThird.s12W400,
          ),
        ),
        Text(
          widget.bean.convert == null
              ? '--'
              : '${controller.convertCoinUnit}${widget.bean.convert}',
          style: context.cvColors().textThird.s12W400,
        )
      ],
    );
  }

  // Widget _buildStateTime(BuildContext context) {
  //   return Text(
  //     DateFormat('yyyy/MM/dd HH:mm').format(
  //       DateTime.fromMillisecondsSinceEpoch(widget.bean.onboardDate?.toInt() ?? 0),
  //     ),
  //     style: context.cvColors().textSecond.s12W400,
  //   );
  // }

  /// 名称 & 价格
  Widget _createNameAndPrice() {
    return Row(
      children: [
        MSXPerpetualTagWidget(
          leftTitle: _getSymbolShow(widget.bean),
          shouldAddSizedBox: true,
          rightTitle: _getTypeName(widget.bean),
          type: getDrawerIconType(widget.bean),
        ),
        Expanded(
          child: AutoSizeText(
            widget.bean.close ?? '--',
            maxLines: 1,
            textAlign: TextAlign.end,
            style: context.cvColors().textFirst.s16W500,
          ),
        ),
      ],
    );
  }

  /// 长按
  void onLongPress() {
    setState(() {
      _onLongPressedIndex = widget.index;
    });
    showSpotItemSelectedDialog(
            context: context,
            isOptionalPage: false,
            isAddOptional: widget.bean.isOptional != true,
            symbol: widget.bean.symbol,
            top: getBoundsFromGlobalPosition(context).top - 40)
        .then((value) {
      if (value != null) {
        var valueAs = value['item'] as List<dynamic>;
        dealItemClick(
          valueAs[1],
          symbol: valueAs[0],
          mType: valueAs[2] == true ? 0 : 1,
          contractType: widget.bean.contractType,
          cnName: widget.bean.cnName,
          enName: widget.bean.enName,
        );
      }
      setState(() {
        _onLongPressedIndex = null;
      });
    });
  }

  /// 点击
  void onTap() {
    setState(() {
      _onLongPressedIndex = null;
    });
    widget.bean.symbol?.let(
      (self) => context.push(
        MSXRouterManifest.kLineMainPage(
          type: widget.bean.isUcontract == true ? MSXKlineMarketType.uType : MSXKlineMarketType.cType,
          symbol: self,
        ),
      ),
    );
  }
}
