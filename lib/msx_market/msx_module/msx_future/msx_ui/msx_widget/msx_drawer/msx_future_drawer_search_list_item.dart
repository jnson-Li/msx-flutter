import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_futures_pair_selection.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_icon.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';

export 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_icon.dart';

/// 合约弹层搜索行高度，与板块列表弹层行高一致，避免搜索行被拉高后露出另一层底色。
const double msxFuturePopupRowHeight = 56;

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
  State<MSXFutureDrawerSearchListItem> createState() =>
      MSX_JuFutureDrawerSearchListItemState();
}

class MSX_JuFutureDrawerSearchListItemState
    extends State<MSXFutureDrawerSearchListItem> {
  @override
  Widget build(BuildContext context) {
    final info = widget.infoItem;
    final base = info.baseCurrency?.trim() ?? '';
    final inSettlement = _isInSettlement(info);
    // 搜索结果对齐弹层 CryptoCell：透明底、左侧收藏星、永续标签，右侧价格列宽 98。
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Container(
          height: msxFuturePopupRowHeight,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Row(
            children: [
              _favoriteButton(context),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: MSXPerpetualTagWidget(
                            leftTitle: _getSymbolShow(info),
                            leftTextStyle: context.cvColors().textFirst.s15W500,
                            shouldAddSizedBox: true,
                            spacing: 4,
                            rightTitle: _getTypeName(info),
                            type: getDrawerIconType(info),
                          ),
                        ),
                        if (inSettlement) _inSettlementWidget(),
                      ],
                    ),
                    Text(
                      base.isEmpty ? '--' : base.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.cvColors().textSecond.s12W400,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 98,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AutoSizeText(
                      info.close ?? '--',
                      maxLines: 1,
                      textAlign: TextAlign.end,
                      style: context.cvColors().textFirst.s15W500,
                    ),
                    AutoSizeText(
                      msxPercentChangeDisplayText(info.cr),
                      maxLines: 1,
                      minFontSize: 1,
                      textAlign: TextAlign.end,
                      style: msxPopupChangeTextColor(context, info.cr).s12W400,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 收藏星：16，与名称间距 12。已收藏实心，未收藏描边。
  Widget _favoriteButton(BuildContext context) {
    final isFavorite = widget.infoItem.isOptional == true;
    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: () {
        widget.controller.toggleFavorite(
          context: context,
          bean: widget.infoItem,
        );
      },
      child: isFavorite
          ? SvgPicture.asset(
              MsximageAsset.assetSvgMsxQuotaFavStarFill,
              width: 16,
              height: 16,
            )
          : SvgPicture.asset(
              MsximageAsset.assetSvgMsxQuotaFavStar,
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().textDisable,
                BlendMode.srcATop,
              ),
            ),
    );
  }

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

  /// 获取市场的类型名称
  String _getTypeName(MSXFuturesQuotaListBean? bean) {
    String name = context.l10n().market_future_swap_short; //永续
    if (bean?.contractType != 'PERPETUAL') {
      var names = MSXAppInfoManager().languageIsSimpleChinese() ||
              MSXAppInfoManager().languageIsTwChinese()
          ? bean?.cnName
          : bean?.enName;
      var namesSplit = names?.split(" ");
      if (namesSplit != null &&
          namesSplit.length > 2 &&
          (namesSplit[2].length) >= 6) {
        name = "${namesSplit[1]} ${namesSplit[2].substring(2, 6)}";
      } else {
        name = names ?? '';
      }
    }
    return name;
  }

  bool _isInSettlement(MSXFuturesQuotaListBean info) {
    int time = info.deliveryDate ~/ 1000;
    int timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    int diffTime = time - timestamp;
    return info.isDelivery && diffTime < 0;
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
    MSXEventsTrackUtil.track(MSXSearchEvent.transactionPairsClick.name,
        properties: {
          'page_name': widget.controller.fromPageName,
          'is_self_choose': widget.infoItem.isOptional,
          'tradepair_name': widget.infoItem.symbol,
          'is_search_click': true,
          'search_keyword': widget.controller.keyword.value,
        });
    MSXFuturesSymbolModel? symbolModel =
        MSXFuturesMarketConfigRepository().getFuturesMarketConfig(
      symbol: widget.infoItem.symbol ?? '',
      isUFutures: true,
    );
    if (symbolModel != null && symbolModel.symbol.isNotEmpty) {
      widget.controller.insertHistoryData(symbolModel);
    }
    if (symbolModel != null) {
      context.popHybrid(MSXFuturesPairSelection(
        marketType: MSXKlineMarketType.uType,
        symbolModel: symbolModel,
      ));
    }
  }
}
