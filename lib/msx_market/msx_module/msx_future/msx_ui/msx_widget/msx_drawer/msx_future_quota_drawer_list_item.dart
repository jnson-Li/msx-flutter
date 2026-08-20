import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_list_item.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';

class MSXFutureQuotaDrawerItem extends StatefulWidget {
  const MSXFutureQuotaDrawerItem({
    super.key,
    required this.bean,
    required this.index,
    required this.controller,
  });

  final MSXFuturesQuotaListBean bean;
  final int index;
  final MSXFutureQuotaListController controller;

  @override
  State<MSXFutureQuotaDrawerItem> createState() => MSX_JuFutureQuotaDrawerItemState();
}

class MSX_JuFutureQuotaDrawerItemState extends State<MSXFutureQuotaDrawerItem> {
  late MSXFutureQuotaListController controller;

  @override
  void initState() {
    super.initState();

    controller = widget.controller;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cvColors().bgFirst,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Container(
          padding: const EdgeInsets.only(right: 16),
          alignment: Alignment.center,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _favoriteWidget(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _createNameAndPrice(),
                    _createVolAndChange(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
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
  void dealItemClick({
    required String symbol,
    int mType = 0,
    String? contractType,
    String? cnName,
    String? enName,
  }) {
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

  /// 交易量 & 涨跌幅
  Widget _createVolAndChange() {
    Color changeTextColor = widget.bean.cr?.contains('-') == true
        ? context.cvColors().negative
        : context.cvColors().positive;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            '${widget.bean.vol?.toAbbreviationString(context) ?? '--'} ${widget.bean.quoteCurrency?.toUpperCase()}',
            style: context.cvColors().textThird.s12W400,
          ),
        ),
        AutoSizeText(
          maxLines: 1,
          minFontSize: 1,
          widget.bean.cr ?? '--',
          style: changeTextColor.s12W400,
        ),
      ],
    );
  }

  /// 收藏操作按钮
  Widget _favoriteWidget() {
    bool isFavorite = widget.bean.isOptional == true;
    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: () {
        dealItemClick(
          symbol: widget.bean.symbol ?? '',
          mType: widget.bean.isOptional == true ? 1 : 0,
          contractType: widget.bean.contractType,
          cnName: widget.bean.cnName,
          enName: widget.bean.enName,
        );
      },
      child: Container(
        width: 28,
        alignment: Alignment.centerLeft,
        margin: const EdgeInsets.only(left: 16),
        child: SvgPicture.asset(
          context.assetNoDark(MsximageAsset.assetSvgMsxKStar),
          width: 16,
          height: 16,
          colorFilter: ColorFilter.mode(
            isFavorite ? context.cvColors().main : context.cvColors().textDisable,
            BlendMode.srcATop,
          ),
        ),
      ),
    );
  }

  /// 名称 & 价格 & Hot/New
  Widget _createNameAndPrice() {
    return Row(
      children: [
        MSXPerpetualTagWidget(
          leftTitle: _getSymbolShow(widget.bean),
          shouldAddSizedBox: true,
          spacing: 4,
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

  /// 切换市场的点击事件
  void onTap() {
    MSXFuturesSymbolModel? symbolModel = MSXFuturesMarketConfigRepository().getFuturesMarketConfig(
      symbol: widget.bean.symbol ?? '',
      isUFutures: true,
    );
    context.popHybrid(symbolModel);
  }
}
