import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_quota/msx_widgets/msx_spot_quota.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_futures_symbol_selector.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_singleton.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

import 'package:msx/msx_spot_trade/msx_controller/msx_keywords_search_controller.dart';
import 'package:msx/msx_home_futures/msx_futures_drawer_list_widget.dart';
import 'package:msx/msx_home_futures/msx_futures_drawer_quota_widget.dart';
import 'package:msx/msx_home_futures/msx_futures_drawer_search_page.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesDrawerWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesDrawerWidget({
    super.key,
    this.coinType,
    this.clickSymbolCallback,
    this.fromGrid = false,
    this.fromPageName,
    this.showHeader = true,
  });

  ///
  final MSXKlineMarketType? coinType;

  ///
  final ValueChanged<MSXFuturesSymbolModel>? clickSymbolCallback;

  // 是否来自网格
  final bool fromGrid;

  final String? fromPageName;

  /// 弹窗复用外层标题和搜索框时隐藏本组件自带的头部。
  final bool showHeader;

  @override
  ConsumerState<MSXJCFuturesDrawerWidget> createState() =>
      MSXJCFuturesDrawerWidgetState();
}

class MSXJCFuturesDrawerWidgetState
    extends ConsumerState<MSXJCFuturesDrawerWidget>
    with SingleTickerProviderStateMixin {
  /// 搜索框
  final TextEditingController _controller = TextEditingController();

  //
  final FocusNode _searchFocusNode = FocusNode();

  /// 搜索通知
  final MSXKeywordsSearchController keywordsSearchController =
      MSXKeywordsSearchController();

  /// 获取永续和交割的
  final _futuresCoreRepository = MSXFuturesCoreRepository();

  ///
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }

  ///
  MSXKlineMarketType get _coinType {
    return widget.coinType ?? kJCFuturesSingleton.currentCoinType;
  }

  /// 所有的符号表
  List<MSXFuturesSymbolModel> allSymbolList = [];

  /// 永续的数据源
  List<MSXFuturesSymbolModel> perpetualSymbolList = [];

  /// 交割的数据源
  List<MSXFuturesSymbolModel> deliverySymbolList = [];

  /// 自选的数据源
  List<String> optionalSymbols = [];

  /// 自选列表
  List<MSXFuturesSymbolModel> optionalSymbolList = [];

  /// 搜索框是否是空的
  bool inputEmpty = true;

  // 是否打开搜索
  late bool _isOpenSearch = false;

  // 键盘是否打开
  late bool _visible = false;

  // 键盘监听
  final _keyboardVisibilityController = KeyboardVisibilityController();

  @override
  void initState() {
    super.initState();
    _initUI();
    _loadData();
  }

  @override
  void dispose() {
    _controller.dispose;
    _searchFocusNode.dispose;
    super.dispose();
  }

  void _initUI() {
    _controller.addListener(() {
      keywordsSearchController.updateKeywords(_controller.text);
      inputEmpty = _controller.text.isEmpty;
      _updateOpenSearchState();
    });
    _keyboardVisibilityController.onChange.listen((bool visible) {
      _visible = visible;
      _updateOpenSearchState();
    });
  }

  void _updateOpenSearchState() {
    setState(() {
      if (_visible == false && inputEmpty == false) {
        _isOpenSearch = true;
      } else {
        _isOpenSearch = _visible;
      }
    });
  }

  void _addListen() {
    ref.listen(
        futuresStateProvider(type: _coinType).select((v) => v.optionalList),
        (previous, next) {
      _loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (allSymbolList.isEmpty) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().no_data,
        top: kJCScreenUtil.screenWidth,
        drawablePadding: 10,
      );
    }
    _addListen();

    /// 头部标题
    String title = "";
    if (_coinType == MSXKlineMarketType.uType) {
      title = context.l10n().futures_contract_u_f;
    } else if (_coinType == MSXKlineMarketType.cType) {
      title = context.l10n().futures_contract_c_f;
    } else if (_coinType == MSXKlineMarketType.simUType) {
      title = context.l10n().jc_u_test;
    } else if (_coinType == MSXKlineMarketType.simCType) {
      title = context.l10n().jc_b_test;
    } else if (_coinType == MSXKlineMarketType.rwaFutures) {
      title = context.l10n().home_rwa_futures;
    }

    ///
    List<MSXQuotaItemModel> tabList = [
      MSXQuotaItemModel(name: context.l10n().futures_favorites),
      MSXQuotaItemModel(name: context.l10n().futures_perpetual),
    ];
    // if (widget.fromGrid != true) {
    //   tabList.add(QuotaItemBean(name: context.l10n().futures_delivery));
    // }

    ///
    return Container(
      color: context.cvColors().bgFirst,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader)
            Container(
                margin: const EdgeInsets.fromLTRB(20, 60, 20, 0),
                child: Text(
                  title,
                  style: context.font18().copyWith(fontWeight: FontWeight.w500),
                )),

          if (widget.showHeader) _getInputWidget(),

          /// 列表
          Expanded(
            child: _isOpenSearch
                ? MSXJCFuturesDrawerSearchPage(
                    coinType: _coinType,
                    perpetualSymbolList: perpetualSymbolList,
                    deliverySymbolList: deliverySymbolList,
                    keywordsSearchController: keywordsSearchController,
                    clickSymbolCallback: widget.clickSymbolCallback,
                    fromPageName: widget.fromPageName,
                  )
                : MSXSpotQuota(
                    tabs: tabList,
                    initIndex: kJCFuturesSingleton.openDrawerIndex,
                    index: 0,
                    isPopup: true,
                    pages: List.generate(
                        tabList.length,
                        (index) => (index != 1 || _coinType.isDemoFutures())
                            ? MSXJCFuturesDrawerListWidget(
                                // 自选和交割
                                coinType: _coinType,
                                symbolList: _getSymbolList(index),
                                index: index,
                                clickSymbolCallback: widget.clickSymbolCallback,
                              )
                            : MSXJCFuturesDrawerQuotaWidget(
                                // 永续的
                                coinType: _coinType,
                                symbolList: perpetualSymbolList,
                                canScroll: false,
                                clickSymbolCallback: widget.clickSymbolCallback,
                              )),
                    indexChangeBlock: (index) {
                      if (kJCFuturesSingleton.openDrawerIndex != index) {
                        kJCFuturesSingleton.openDrawerIndex = index;
                      }
                    },
                  ),
          )
        ],
      ),
    );
  }

  List<MSXFuturesSymbolModel> _getSymbolList(index) {
    if (index == 0) {
      /// 自选
      return optionalSymbolList;
    } else if (index == 1) {
      /// 永续模拟盘
      return perpetualSymbolList;
    } else if (index == 2) {
      // 交割的数据源
      return deliverySymbolList;
    }
    return [];
  }

  /// ---------- 控件相关 ----------
  /// 输入框相关
  Widget _getInputWidget() {
    return Container(
      width: double.infinity,
      height: 36,
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 6),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: double.infinity,
              decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(18)),
              child: Row(
                children: [
                  const SizedBox(
                    width: 12,
                  ),
                  SvgPicture.asset(
                    width: 16,
                    height: 16,
                    context.asset(MsximageAsset.assetSvgMsxQuotaSearchIcon,
                        noDark: true),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor, BlendMode.srcIn),
                  ),
                  const SizedBox(
                    width: 12,
                  ),
                  Expanded(
                      child: Container(
                    height: double.infinity,
                    alignment: Alignment.center,
                    child: TextField(
                        controller: _controller,
                        focusNode: _searchFocusNode,
                        style: context.font16().copyWith(),
                        decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            // hintText: context.l10n().input_coin_symbol,
                            hintText: context.l10n().jc_search,
                            hintStyle: context.font16().copyWith(
                                  color: context.cvColors().textDisable,
                                ),
                            counterText: "")),
                  )),
                  Offstage(
                    offstage: inputEmpty,
                    child: InkWell(
                      onTap: () {
                        _controller.text = "";
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: SvgPicture.asset(
                            context.asset(
                                MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
                            width: 20,
                            height: 20,
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcATop)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _isOpenSearch == true
              ? InkWell(
                  onTap: () {
                    setState(() {
                      _controller.text = "";
                      FocusManager.instance.primaryFocus?.unfocus();
                    });
                  },
                  child: Container(
                    height: double.infinity,
                    alignment: Alignment.center,
                    margin: const EdgeInsets.only(left: 10),
                    child: Text(context.l10n().cancel,
                        style: context.font16(),
                        strutStyle: const StrutStyle(
                          forceStrutHeight: true,
                        )),
                  ),
                )
              : const SizedBox(),
        ],
      ),
    );
  }

  bool _areArraysEqual(List<dynamic> array1, List<dynamic> array2) {
    if (array1.length != array2.length) {
      return false;
    }

    // 将两个数组排序，以便逐个比较对应位置的元素
    array1.sort();
    array2.sort();

    // 逐个比较对应位置的元素是否相等
    for (int i = 0; i < array1.length; i++) {
      if (array1[i] != array2[i]) {
        return false;
      }
    }

    return true;
  }

  /// ---------- 网络请求相关 ----------

  /// 开始加载所有的数据
  Future<void> _loadData() async {
    List<Future> futures = [
      _allSymbolList(),
    ];

    await Future.wait(futures);

    /// RWA 不属于传统永续/交割合约类型，但抽屉只有永续列表 Tab，需将有效 RWA 币对放入该列表。
    for (MSXFuturesSymbolModel model in allSymbolList) {
      if (isFuturesDrawerPrimarySymbol(_coinType, model)) {
        // 永续
        perpetualSymbolList.add(model);
      } else if (model.isDelivery && model.isDisplay == true) {
        // 交割
        deliverySymbolList.add(model);
      }
    }

    /// 获取收藏列表
    optionalSymbols.clear();
    optionalSymbolList.clear();
    optionalSymbols = ref.read(futuresStateProvider(type: _coinType)
        .select((value) => value.optionalList));

    /// 获取自选的数据
    if (optionalSymbols.isNotEmpty) {
      // for(FutureInfoItem model in allSymbolList){
      //   if (optionalSymbols.contains(model.symbol)) {
      //     optionalSymbolList.add(model);
      //   }
      // }
      for (var symbol in optionalSymbols) {
        final target =
            allSymbolList.firstWhereOrNull((e) => e.symbol == symbol);
        // 网格仅显示永续
        if (widget.fromGrid && target?.isPerpetual != true) {
          continue;
        }
        if (target != null) {
          optionalSymbolList.add(target);
        }
      }
    }
    setState(() {});
  }

  /// 获取市场的交易对
  Future<void> _allSymbolList({bool noCache = false}) async {
    allSymbolList.clear();
    deliverySymbolList.clear();
    perpetualSymbolList.clear();
    List<MSXFuturesSymbolModel>? result;
    if (_coinType.isDemoFutures()) {
      /// 模拟盘
      List<MSXFuturesSymbolModel> thisResult = [];
      List<MSXFuturesSymbolModel> list = await _apiServer.allSymbolList();
      for (MSXFuturesSymbolModel model in list) {
        thisResult.add(model);
      }
      result = thisResult;
    } else {
      if (_coinType == MSXKlineMarketType.rwaFutures) {
        result = await MSXRwaFuturesHttpMarketSource().fetchSymbols();
      } else if (_coinType == MSXKlineMarketType.uType) {
        // U本位
        result = await _futuresCoreRepository.getFuturesUMarketConfigList(
            noCache: noCache);
      } else if (_coinType == MSXKlineMarketType.cType) {
        // B本位
        result = await _futuresCoreRepository.getFuturesBMarketConfigList(
            noCache: noCache);
      }
    }
    if (result != null) {
      allSymbolList = result;
    }
  }
}
