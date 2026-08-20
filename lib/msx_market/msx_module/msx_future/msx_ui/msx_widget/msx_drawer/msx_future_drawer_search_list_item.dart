import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_common_tag.dart';

class MSXFutureDrawerSearchListItem extends StatefulWidget {
  const MSXFutureDrawerSearchListItem({
    super.key,
    required this.infoItem,
    required this.coinType,
    required this.controller,
  });

  /// item展示数据
  final MSXFuturesQuotaListBean infoItem;

  /// 市场类型
  final MSXKlineMarketType coinType;

  /// controller
  final MSXFutureDrawerSearchController controller;

  @override
  State<MSXFutureDrawerSearchListItem> createState() => MSX_JuFutureDrawerSearchListItemState();
}

class MSX_JuFutureDrawerSearchListItemState extends State<MSXFutureDrawerSearchListItem> {
  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cvColors().bgFirst,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _createNameAndPrice(),
              _createVolAndChange(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _createNameAndPrice() {
    // 名称
    final symbolName = _getSymbolShow(widget.infoItem);
    List<Widget> rowChildren = [
      Container(
        constraints: const BoxConstraints(maxWidth: 120.0),
        child: Text(
          symbolName,
          maxLines: 1,
          textAlign: TextAlign.start,
          style: context.cvColors().textFirst.s16W500,
          overflow: TextOverflow.ellipsis,
          strutStyle: const StrutStyle(
            forceStrutHeight: true,
          ),
        ),
      ),
      const SizedBox(width: 4),
      Container(
        height: 16,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: const BorderRadius.all(Radius.circular(3)),
        ),
        child: Text(
          _getTypeName(widget.infoItem),
          textAlign: TextAlign.center,
          style: context.cvColors().textFirst.s10W400.copyWith(height: 1),
        ),
      ),
    ];
    // 图标
    MSXJCDrawerIconType iconType = getDrawerIconType(widget.infoItem);
    if (iconType == MSXJCDrawerIconType.hotIcon) {
      rowChildren.add(getImgWidget(context, isHot: true));
    } else if (iconType == MSXJCDrawerIconType.newIcon) {
      rowChildren.add(getImgWidget(context, isHot: false));
    } else if (iconType == MSXJCDrawerIconType.allIcon) {
      rowChildren.add(getImgWidget(context, isHot: true));
      rowChildren.add(getImgWidget(context, isHot: false));
    }
    // 结算标记
    int time = (widget.infoItem.deliveryDate) ~/ 1000;
    int timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    int diffTime = time - timestamp;
    bool isInSettlement = widget.infoItem.isDelivery && diffTime < 0;
    if (isInSettlement) {
      rowChildren.add(_inSettlementWidget());
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          alignment: Alignment.centerLeft,
          child: Row(children: rowChildren),
        ),
        Expanded(
          child: AutoSizeText(
            widget.infoItem.close ?? '--',
            maxLines: 1,
            textAlign: TextAlign.end,
            style: context.cvColors().textFirst.s16W500,
          ),
        ),
      ],
    );
  }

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

  Widget _createVolAndChange() {
    Color changeTextColor = widget.infoItem.cr?.contains('-') == true
        ? context.cvColors().negative
        : context.cvColors().positive;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            '${widget.infoItem.vol?.toAbbreviationString(context) ?? '--'} ${widget.infoItem.quoteCurrency?.toUpperCase()}',
            style: context.cvColors().textThird.s12W400,
          ),
        ),
        AutoSizeText(
          maxLines: 1,
          minFontSize: 1,
          widget.infoItem.cr ?? '--',
          style: changeTextColor.s12W400,
        ),
      ],
    );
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

  Widget _inSettlementWidget() {
    return Container(
      margin: const EdgeInsets.only(left: 2),
      padding: const EdgeInsets.only(top: 4, bottom: 4, left: 5, right: 5),
      decoration: BoxDecoration(
        color: context.cvColors().mainA10,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        context.l10n().futures_settlement,
        style: context.font8().copyWith(
              color: context.cvColors().main,
            ),
      ),
    );
  }

  /// 点击事件，返回选中的交易对
  void onTap() {
    MSXEventsTrackUtil.track(MSXSearchEvent.transactionPairsClick.name, properties: {
      'page_name': widget.controller.fromPageName,
      'is_self_choose': widget.infoItem.isOptional,
      'tradepair_name': widget.infoItem.symbol,
      'is_search_click': true,
      'search_keyword': widget.controller.keyword.value,
    });
    MSXFuturesSymbolModel? symbolModel = MSXFuturesMarketConfigRepository().getFuturesMarketConfig(
      symbol: widget.infoItem.symbol ?? '',
      isUFutures: true,
    );
    if (symbolModel != null && symbolModel.symbol.isNotEmpty) {
      widget.controller.insertHistoryData(symbolModel);
    }
    context.popHybrid(symbolModel);
  }
}

/// 获取图标类型
/// 跟产品确认，如果有多个标签只识别第一个
MSXJCDrawerIconType getDrawerIconType(MSXFuturesQuotaListBean model) {
  late List<String?>? labels = model.labels;
  if (labels.isEmpty) {
    return MSXJCDrawerIconType.none;
  }
  if (labels[0] == 'HOT' || labels[0] == 'hot') {
    return MSXJCDrawerIconType.hotIcon;
  }
  if (labels[0] == 'NEW' || labels[0] == 'new') {
    return MSXJCDrawerIconType.newIcon;
  }
  return MSXJCDrawerIconType.none;
}

/// 获取热搜、新币图标
Widget getImgWidget(BuildContext context, {required bool isHot}) {
  String assetPath = MsximageAsset.assetSvgMsxFuturesJcFuturesDrawerHotIcon;
  if (isHot) {
    return Container(
      margin: const EdgeInsets.only(left: 4),
      child: SvgPicture.asset(
        context.assetNoDark(assetPath),
        width: 16,
        height: 16,
      ),
    );
  }

  return Padding(
      padding: EdgeInsets.only(left: 4),
      child: MSXCommonTag(text: "New")
  );
}
