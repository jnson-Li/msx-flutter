import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_checkbox_with_text.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_mock.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';

///编辑自选的列表页面
class MSXEditOptionalListWidget extends StatefulWidget {
  const MSXEditOptionalListWidget({
    super.key,
    required this.bizType,
    required this.lastSymbolCallback,
    this.rwaMarket,
  });

  final ValueChanged<List<MSXSpotSymbolStar?>> lastSymbolCallback;

  final MSXBizType bizType;

  /// 有值时读写 RWA 本地自选，不再请求现货或合约自选接口。
  final MSXRwaOptionalMarket? rwaMarket;

  @override
  State<MSXEditOptionalListWidget> createState() => MSXEditOptionalListWidgetState();
}

class MSXEditOptionalListWidgetState extends State<MSXEditOptionalListWidget> {
  late MSXQuotaRepo _quotaRepository;
  late MSXFuturesQuotaRepo _futuresQuotaRepository;

  List<MSXSpotSymbolStar?> symbolList = [];

  //是否全部选中
  bool isAllSelect = false;

  //至少有一个选中
  bool atLeastOneSelect = false;

  //判断是否全部选中
  bool get _isAllSelect {
    return symbolList.all((element) => element?.isSelect == true);
  }

  //判断至少有一个选中了
  bool get _atLeastOneSelect {
    return symbolList.any((element) => element?.isSelect == true);
  }

  @override
  void initState() {
    super.initState();
    _quotaRepository = MSXQuotaRepo();
    _futuresQuotaRepository = MSXFuturesQuotaRepo();
    _obtainSymbolList();
  }

  //获取bizType类型下的市场列表
  void _obtainSymbolList() {
    if (widget.rwaMarket != null) {
      _obtainRwaSymbolList();
      return;
    }
    if (widget.bizType == MSXBizType.spot) {
      _quotaRepository.obtainOptionalList().then((value) {
        setState(() {
          value?.let((self) => symbolList.addAll(self));
        });
      });
    } else if (widget.bizType == MSXBizType.futures) {
      _futuresQuotaRepository.getOptionalList().then((value) {
        setState(() {
          value?.let((self) => symbolList.addAll(self));
        });
      });
    } else {
      MSXOnChainQuotaApi.getOptionalQuotaLists({'chain': 'all'}).then((value) {
        symbolList = value?.map((e) => MSXSpotSymbolStar(symbol: e.symbol, symbolDisplayName: e.symbol, onChainQuotaModel: e)).toList() ?? [];
        setState(() {

        });
      });
    }
  }

  /// 按本地收藏顺序生成编辑行。现货名称用 AAPL_USDT，合约名称用 NVDA_USDT。
  Future<void> _obtainRwaSymbolList() async {
    final market = widget.rwaMarket!;
    final favoriteSymbols = market == MSXRwaOptionalMarket.spot
        ? await MSXRwaSpotStarRepository().symbols()
        : await MSXRwaFuturesStarRepository().symbols();
    final Map<String, String> displayNames = {};
    if (market == MSXRwaOptionalMarket.spot) {
      final catalog = await MSXRwaSpotQuotaRepository()
          .getSymbols(plateId: MSXRwaSpotPlateId.all);
      for (final item in catalog) {
        final symbol = item.symbol;
        if (symbol == null || symbol.isEmpty) {
          continue;
        }
        displayNames[symbol] =
            '${item.baseCurrencyDisplayName ?? ''}_${item.quoteCurrency?.toUpperCase() ?? ''}';
      }
    } else {
      final catalog = await MSXRwaFuturesQuotaRepository()
          .getSymbols(plateId: msxRwaFuturesAllPlateId);
      for (final item in catalog) {
        final symbol = item.symbol;
        if (symbol == null || symbol.isEmpty) {
          continue;
        }
        displayNames[symbol] = symbol.toUpperCase();
      }
    }
    if (!mounted) {
      return;
    }
    setState(() {
      symbolList = [
        for (final symbol in favoriteSymbols)
          if (displayNames.containsKey(symbol))
            MSXSpotSymbolStar(
              symbol: symbol,
              symbolDisplayName: displayNames[symbol],
              contractType: market == MSXRwaOptionalMarket.futures
                  ? 'PERPETUAL'
                  : null,
            ),
      ];
    });
  }

  Widget _obtainBody(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(MSXUIConstants.px_20, MSXUIConstants.px_20,
              MSXUIConstants.px_20, MSXUIConstants.px_10),
          child: Row(
            children: [
              Expanded(
                  flex: 2,
                  child: Text(
                    context.l10n().market, //市场
                    style: context.font12(),
                  )),
              Expanded(
                  flex: 1,
                  child: Container(
                    margin: const EdgeInsets.only(right: 4),
                    child: Text(
                      context.l10n().topping, //置顶
                      style: context.font12(),
                      textAlign: TextAlign.start,
                    ),
                  )),
              Text(context.l10n().drag, //拖动
                  style: context.font12(),
                  textAlign: TextAlign.end),
            ],
          ),
        ),
        Expanded(
          child: Container(
            // padding: EdgeInsets.only(
            //     left: MSXUIConstants.px_20, right: MSXUIConstants.px_20),
            child: symbolList.isNotEmpty
                ? _obtainReorder()
                : MSXEmptyDataWidget(
              prompt: context.l10n().txt_empty_data, //暂无记录
              isCenter: true,
            ),
          ),
        ),
        Container(
          padding:
          const EdgeInsets.symmetric(vertical: 25, horizontal: MSXUIConstants.px_20),
          decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(color: context.cvColors().inputBackground))),
          child: Row(
            children: [
              MSXCheckboxWithText(
                isChecked: _isAllSelect,
                cbAfter: Text(context.l10n().all_select,
                    style: context
                        .font16()
                        .copyWith(fontWeight: MSXFontWeightXT.medium)), //全选
                onChange: (value) {
                  for (var element in symbolList) {
                    element?.isSelect = value;
                  }
                  setState(() {
                    isAllSelect = value;
                    atLeastOneSelect = _atLeastOneSelect;
                  });
                },
              ),
              Expanded(child: Container()),
              InkWell(
                onTap: () {
                  _deleteData();
                },
                child: Padding(
                  padding: const EdgeInsets.all(5.0),
                  child: Row(
                    children: [
                      SvgPicture.asset(
                        _atLeastOneSelect
                            ? MsximageAsset.assetSvgMsxQuotaIconDeleteSelect
                            : MsximageAsset.assetSvgMsxQuotaIconDeleteUnselect,
                        width: MSXUIConstants.px_20,
                        height: MSXUIConstants.px_20,
                      ),
                      const SizedBox(
                          width: MSXUIConstants.px_4
                      ),
                      Text(
                        context.l10n().jc_delete, //删除
                        style: context.font16().copyWith(
                            color: _atLeastOneSelect
                                ? context.cvColors().red
                                : context.cvColors().textDisable),
                      )
                    ],
                  ),
                ),
              )
            ],
          ),
        )
      ],
    );
  }

  Widget _obtainReorder() {
    return ReorderableListView.builder(
        itemBuilder: _itemBuilderWidget,
        itemCount: symbolList.length,
        // padding: EdgeInsets.all(0),
        onReorder: (oldIndex, newIndex) {
          // 更新拖拽后的索引
          if (oldIndex < newIndex) {
            newIndex -= 1;
          }
          // 更新 list 数组
          symbolList.insert(newIndex, symbolList.removeAt(oldIndex));
          setState(() {});
          widget.lastSymbolCallback.call(symbolList);
        });
  }

  Widget _itemBuilderWidget(BuildContext context, int index) {
    MSXSpotSymbolStar? bean = symbolList[index];

    Widget nameWidget;
    if (widget.bizType == MSXBizType.spot) {
      nameWidget = EasyRichText(
        bean?.symbolDisplayName?.replaceAll('_', ' / ') ??
            '--',
        defaultStyle: context.font16().copyWith(
            color: context.cvColors().textFirst),
        patternList: [
          EasyRichTextPattern(
              targetString:
              bean?.symbolDisplayName?.split('_')[0],
              style: context.font16().copyWith(
                  fontWeight: MSXFontWeightXT.medium,
                  color: context
                      .cvColors()
                      .textFirst))
        ],
      );
    } else if (widget.bizType == MSXBizType.onChain) {
      nameWidget = Text(
        bean?.symbolDisplayName?.replaceAll('_', '') ??
            '--',
        style: context.font16().copyWith(
            fontWeight: MSXFontWeightXT.medium,
            color:
            context.cvColors().textFirst),
      );
    } else {
      nameWidget = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            bean?.symbolDisplayName?.replaceAll('_', '') ??
                '--',
            style: context.font16().copyWith(
                fontWeight: MSXFontWeightXT.medium,
                color:
                context.cvColors().textFirst),
          ),
          const SizedBox(
            width: 4,
          ),
          Text(
            _obtainTypeName(bean),
            style: context.font14().copyWith(
                color: context
                    .cvColors()
                    .textDisable),
          )
        ],
      );
    }

    return Container(
      key: ValueKey(bean?.symbol),
      color: context.cvColors().bgFirst,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 2,
            child: Container(
              height: MSXUIConstants.px_48,
              padding: const EdgeInsets.only(left: MSXUIConstants.px_20),
              alignment: Alignment.centerLeft,
              child: MSXCheckboxWithText(
                  isChecked: bean?.isSelect == true,
                  cbAfter: nameWidget,
                  onChange: (value) {
                    setState(() {
                      bean?.isSelect = value;
                      isAllSelect = _isAllSelect;
                      atLeastOneSelect = _atLeastOneSelect;
                    });
                  }),
            ),
          ),
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () {
                  symbolList.remove(bean);
                  setState(() {
                    symbolList.insert(0, bean);
                  });
                  widget.lastSymbolCallback.call(symbolList);
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(5, 5, 0, 5),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxQuotaSetTopIcon, noDark: true),
                    width: 18,
                    height: 18,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor, BlendMode.srcATop),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: MSXUIConstants.px_20),
            child: Align(
              alignment: Alignment.centerRight,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxQuotaDragIcon, noDark: true),
                width: 18,
                height: 18,
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcATop),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: _obtainBody(context));
  }

  //删除操作
  void _deleteData() {
    var list =
    symbolList.filter((element) => element?.isSelect != true).toList();
    setState(() {
      symbolList = list;
    });
    widget.lastSymbolCallback.call(symbolList);
  }

  String _obtainTypeName(MSXSpotSymbolStar? bean) {
    String name = context.l10n().flutter_futures_contract_swap; //永续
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
}
