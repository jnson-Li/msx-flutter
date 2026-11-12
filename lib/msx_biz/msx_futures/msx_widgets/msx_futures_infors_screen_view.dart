import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_information_contract_type.dart';
import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_dropdown_button.dart';

import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';

class MSXJCFuturesInforsScreenView extends ConsumerStatefulWidget {
  const MSXJCFuturesInforsScreenView(
      {super.key,
      required this.coinType,
      required this.symbol,
      this.priceType,
      this.height = 46,
      this.coinTypeOnChanged,
      this.symbolOnChanged,
      this.priceTypeOnChanged,
      this.showKline = false,
      this.initialMargin = false});

  final double height;
  // 指数价格、标记价格
  final MSXJCCoinSelectedPrice? priceType;
  //
  final String symbol;
  //
  final ValueChanged<MSXKlineMarketType>? coinTypeOnChanged;
  //
  final ValueChanged<MSXFuturesSymbolModel>? symbolOnChanged;
  //
  final ValueChanged<MSXJCCoinSelectedPrice>? priceTypeOnChanged;
  //
  final MSXKlineMarketType coinType;
  //
  final bool showKline;
  // 是否显示初始保证金
  final bool initialMargin;

  @override
  ConsumerState<MSXJCFuturesInforsScreenView> createState() =>
      MSX_JCFuturesInforsScreenViewState();
}

class MSX_JCFuturesInforsScreenViewState
    extends ConsumerState<MSXJCFuturesInforsScreenView> {
  late MSXKlineMarketType _coinType = widget.coinType;
  //
  List<String> get _coinTypeTitles {
    return [
      context.l10n().futures_contract_u_f,
      context.l10n().futures_contract_c_f
    ];
  }

  // 合约市场配置
  late List<MSXFuturesSymbolModel> _allSymbolList = [];
  //
  late MSXJCCoinSelectedPrice? _priceType = widget.priceType;
  //
  late String _symbol = widget.symbol;
  // 接口

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    final allSymbolList =
        ref.read(futuresStateProvider(type: _coinType)).allSymbolList;
    setState(() {
      _allSymbolList = allSymbolList;
    });
  }

  @override
  Widget build(BuildContext context) {
    late String symbolTitle = "--";
    if (_allSymbolList.isNotEmpty) {
      final infoItem =
          _allSymbolList.lastWhere((element) => element.symbol == _symbol);
      symbolTitle = infoItem.historyShowName(context);
    } else {
      _refreshAllSymbolList();
    }
    final selectedIndex = futuresInfoContractTypeIndex(_coinType);
    final buttonWidgets = Container(
      padding: const EdgeInsets.only(left: 20, right: 20),
      height: widget.height,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        border: Border(
          top: _borderSide(context),
        ),
      ),
      child: Row(
        children: [
          if (shouldShowFuturesInfoContractTypeSelector(_coinType)) ...[
            MSXJCDropdownButton(
              title: _coinTypeTitles[selectedIndex],
              onTap: () {
                _contractChooseDialog(context);
              },
            ),
            const SizedBox(width: 20),
          ] else ...[
            Text(
              _coinTypeTitles[selectedIndex],
              style: context.font14().copyWith(
                    color: context.cvColors().textSecond,
                    fontWeight: MSXFontWeightXT.w500,
                  ),
            ),
            const SizedBox(width: 20),
          ],
          MSXJCDropdownButton(
            title: symbolTitle,
            onTap: () {
              _allSymbolsChooseDialog();
            },
          ),
          const SizedBox(
            width: 20,
          ),
          _priceType != null
              ? MSXJCDropdownButton(
                  title: _priceType?.title(context) ?? "",
                  onTap: () {
                    _priceTypeOnTap();
                  },
                )
              : const SizedBox(),
          const Expanded(child: SizedBox()),
          widget.initialMargin
              ? Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: () {
                      showCommonTipsBottomSheetDialog(
                        context,
                        title: context.l10n().hint,
                        content: context.l10n().futures_risk_limits_top_tips,
                        useInverseButtonStyle: true,
                      );
                    },
                    child: Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.centerRight,
                      child: const Image(
                          image: AssetImage(MsximageAsset.assetPngMsxIconsRiskBalance)),
                    ),
                  ),
                )
              : const SizedBox(),
        ],
      ),
    );
    if (widget.showKline) {
      return Column(
        children: [
          _topSymbolWidget(context),
          buttonWidgets,
        ],
      );
    }
    return buttonWidgets;
  }

  Widget _topSymbolWidget(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 12),
      decoration: BoxDecoration(
        color: context.cvColors().divideSecondLine,
        border: Border(
          top: _borderSide(context),
        ),
      ),
      child: Row(
        children: [
          Text(
            "BTC_USDT INDEX PRICE",
            style: valueTextStyle(context),
          ),
          const Expanded(child: SizedBox()),
          InkWell(
            onTap: () {
              // 跳转到k线页面
              // context.push(
              //     MSXRouterManifest.kLineMainPage(type: _coinType, symbol: symbol)
              // );
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(7, 7, 7, 7),
              child: getSvgPicture(
                context: context,
                imagePath: "assets/futures/msx_futures_spot_kline_icon.svg",
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  BorderSide _borderSide(BuildContext context) {
    return BorderSide(
      width: 1,
      color: context.cvColors().divideSecondLine,
      style: BorderStyle.solid,
    );
  }

  // 类型弹窗只提供 U 本位选项；从旧币本位数据进入时仍如实显示原市场，
  // 只有用户主动选择 U 本位才切换，取消或重复选择不会清空当前配置。
  Future<void> _contractChooseDialog(BuildContext context) async {
    final types = futuresInfoSelectableContractTypes(_coinType);
    if (types.isEmpty) return;
    final value = await showItemChooseDialog(context,
        list: [for (final type in types)
          _coinTypeTitles[futuresInfoContractTypeIndex(type)]],
        selectedIndex: types.indexOf(_coinType),
        maxShowCount: 5);
    if (!mounted || value == null) return;
    final index = value["index"];
    if (index is! int || index < 0 || index >= types.length) return;
    final coinType = types[index];
    if (coinType == _coinType) return;
    setState(() {
      _allSymbolList = [];
      _coinType = coinType;
    });
    widget.coinTypeOnChanged?.call(coinType);
  }

  // 全部合约 - 选择合约市场
  void _allSymbolsChooseDialog() {
    final List<String> titles = [];
    late String symbolTitle;
    for (var element in _allSymbolList) {
      // 永续 element.isPerpetual
      final title = element.historyShowName(context);
      titles.add(
        title,
      );
      if (element.symbol == _symbol) {
        symbolTitle = title;
      }
    }
    showItemChooseDialog(context,
            list: titles, selectedText: symbolTitle, enabledSearch: true)
        .then((value) {
      setState(() {
        int index = value["index"];
        final item = _allSymbolList[index];
        if (_symbol != item.symbol) {
          setState(() {
            _symbol = item.symbol;
          });
          widget.symbolOnChanged?.call(item);
        }
      });
    });
  }

  void _priceTypeOnTap() {
    final List<String> titles = [
      MSXJCCoinSelectedPrice.INDEX.title(context),
      MSXJCCoinSelectedPrice.MARK.title(context),
    ];
    final selectedText = _priceType?.title(context) ?? "";
    showItemChooseDialog(context,
            list: titles, selectedText: selectedText, maxShowCount: 5)
        .then((value) {
      setState(() {
        int index = value["index"];
        final priceType =
            index == 0 ? MSXJCCoinSelectedPrice.INDEX : MSXJCCoinSelectedPrice.MARK;
        if (priceType != _priceType) {
          setState(() {
            _priceType = priceType;
          });
          widget.priceTypeOnChanged?.call(priceType);
        }
      });
    });
  }

  // 刷新所有交易对列表
  Future<bool> _refreshAllSymbolList({bool noCache = false}) async {
    // 模拟盘数据
    if (_coinType.isDemoFutures()) {
      var list = await MSXFuturesCoreRepository().getMarketConfigList(_coinType, noCache: noCache);
      if (list.isEmpty) {
        return false;
      }
      if (!mounted) return false;
      setState(() {
        _allSymbolList = list;
        _symbol = list.first.symbol ?? "";
      });
      return true;
    } else {
      // 实盘数据
      var list = await (MSXFuturesCoreRepository().getMarketConfigList(_coinType, noCache: noCache))
          .timeout(
        const Duration(seconds: 5),
      );
      if (!mounted) return false;
      setState(() {
        _allSymbolList = list;
        _symbol = list.isEmpty ? "" : list.first.symbol;
      });
      return false;
    }
  }
}
