import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_copy_trade_utils.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_quota_futures/msx_controller/msx_futures_type_select_controller.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota/msx_widgets/msx_quota_shimmer_widget.dart';
import 'package:msx/msx_quota/msx_widgets/msx_spot_quota_list_header.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_quota_futures/msx_final_data.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

class MSXFuturesQuotaList extends StatefulWidget {
  const MSXFuturesQuotaList(
      {super.key,
      required this.index,
      required this.tabType,
      required this.marketType,
      required this.futuresTypeSelectController,
      required this.currentContractType});

  ///0:自选，1:u本位合约，2:币本位合约
  final int tabType;
  //
  final int index;
  //
  final int currentContractType;

  /// 市场类型
  final MSXKlineMarketType marketType;
  //
  final MSXFuturesTypeSelectController futuresTypeSelectController;

  @override
  State<StatefulWidget> createState() {
    return MSXFuturesQuotaListState();
  }
}

class MSXFuturesQuotaListState extends State<MSXFuturesQuotaList> implements MSXTickersListener {
  late MSXFuturesQuotaRepo _futuresQuotaRepository;
  late MSXQuotaRepo _quotaRepository;
  late MSXTickersRepo _tickersRepository;
  late MSXTickersRepo _tickersCoinRepository;

  late RefreshController _refreshController;

  ///数据源
  List<MSXFuturesQuotaListBean> originData = [];
  //页面列表数据
  List<MSXFuturesQuotaListBean> listData = [];
  //
  List<GlobalKey>? _key;
  //排序方式
  late MSXQuotaSortTypeEnum _sortType;
  //当前折合币种单位
  String? convertCoinUnit;
  //
  List<MSXPlateConfig> plateTabList = [];
  //当前选中的tab
  int tabIndex = 0;
  //当前的合约类型：0:全部，1:永续，2:交割
  int _currentContractType = 0;
  //
  bool? isOptionalEmpty;
  //
  List<String> addToOptionalSymbolList = [];
  //
  bool isWaiting = true;
  // 是否正在刷新
  bool _isRefreshing = false;
  //
  int? _onLongPressedIndex;

  @override
  void initState() {
    super.initState();
    _initData();
    _addListen();
    _getPlateList();
    // _refreshData();
    // _startWsFollow();
  }

  void _initData() {
    _currentContractType = MSXFinalData.currentIndex;
    _futuresQuotaRepository = MSXFuturesQuotaRepo();
    _quotaRepository = MSXQuotaRepo();
    _tickersRepository = MSXFuturesTickersRepo(delegate: this, type: widget.marketType);
    _tickersCoinRepository = MSXFuturesTickersRepo(delegate: this, type: widget.marketType);
    _refreshController = RefreshController();
    _sortType = MSXQuotaSortTypeEnum.none;
  }

  void _addListen() {
    eventBus.on<MSXQuotaEvent>().listen((event) {
      _refreshData(forceRefresh: true);
    });

    widget.futuresTypeSelectController.addListener(() {
      widget.futuresTypeSelectController.popupItem?.let((self) {
        changeFuturesType(self);
        _refreshData(forceRefresh: true);
      });
    });
  }

  List<Widget> _getPlateWidget() {
    List<Widget> list = [];
    plateTabList.forEachIndexed((index, element) {
      if (index == 0) {
        list.add(_tabView(index: index, tabName: context.l10n().all));
      } else {
        list.add(_tabView(index: index, tabName: element.plate, plateId: element.id?.toInt()));
      }
    });
    return list;
  }

  void _getPlateList() {
    if (widget.tabType == 0) {
      return;
    }
    plateTabList.clear();
    _futuresQuotaRepository
        .obtainPlateList(typeApi: widget.marketType.futuresMarketKey())
        .then((value) {
      plateTabList.insert(0, MSXPlateConfig(plate: context.l10n().all));
      value?.let((self) => plateTabList.addAll(value));
      setState(() {});
    }).onError((error, stackTrace) {});
  }

  Widget _tabView({required int index, String? tabName, int? plateId}) {
    return InkWell(
        onTap: () {
          setState(() {
            tabIndex = index;
            listData = _getTabList(tabId: plateId);
          });
        },
        child: Container(
          height: 22,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          // margin: const EdgeInsets.only(left: 16, right: 2),
          decoration: BoxDecoration(
              color:
                  index == tabIndex ? context.cvColors().bgThird : context.cvColors().bgFirst,
              borderRadius: BorderRadius.circular(4)),
          child: Text(tabName ?? '',
              style: context.font12().copyWith(
                  color: index == tabIndex
                      ? context.cvColors().textFirst
                      : context.cvColors().textDisable,
                  fontWeight: FontWeight.w500)),
        ));
  }

  @override
  Widget build(BuildContext context) {
    return ChildPageLifecycleWrapper(
      index: widget.index,
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: Column(
        children: [
          Offstage(
            offstage: _currentContractType == 2 || widget.tabType == 0,
            child: Column(
              children: [
                const SizedBox(
                  height: 12,
                ),
                Container(
                  margin: const EdgeInsets.only(left: 20, bottom: 10),
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _getPlateWidget(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Offstage(
            offstage: listData.isEmpty || isOptionalEmpty == true,
            child: MSXSpotQuotaListHeader(
              sortTypeCallback: (value) {
                _sortType = value;
                _futuresQuotaRepository
                    .sortFuturesQuotaList(listData, _sortType, widget.tabType == 0)
                    .then((value) {
                  setState(() {
                    listData = value;
                  });
                });
              },
            ),
          ),
          Expanded(
              child: SmartRefresher(
            controller: _refreshController,
            enablePullUp: false,
            enablePullDown: true,
            onRefresh: () {
              _refreshData();
            },
            child: isWaiting
                ? const MSXQuotaShimmerWidget()
                : isOptionalEmpty == true || listData.isEmpty
                    ? widget.tabType == 0
                        ? emptyWidget(context)
                        : const MSXEmptyDataWidget(top: 0, isCenter: true)
                    : ListView.builder(
                        shrinkWrap: true, itemCount: listData.length, itemBuilder: _itemBuilder),
          ))
        ],
      ),
    );
  }

  //从一开始重新请求的数据
  void _refreshData({bool forceRefresh = false}) {
    if (_isRefreshing) {
      return;
    }
    _isRefreshing = true;
    List<Future> futures = [
      _getConvertCoinUnit(),
      _getTypeSymbolList(forceRefresh: forceRefresh),
    ];
    Future.wait(futures).then((value) => {
          _refreshController.refreshCompleted(),
          _isRefreshing = false,
          setState(() {}),
        });
  }

  ///非自选的页面，切换全部，永续，交割的通知
  void changeFuturesType(int popupItem) {
    setState(() {
      _currentContractType = popupItem;
    });
    if (popupItem == 0) {
      setState(() {
        if (plateTabList.isEmpty) {
          // 如果 plateTabList 尚未加载，默认显示全部，不做 plate 过滤
          listData = originData;
        } else {
          final safeIndex = tabIndex < plateTabList.length ? tabIndex : 0;
          listData = _getTabList(tabId: plateTabList[safeIndex].id?.toInt());
        }
      });
    } else if (popupItem == 1) {
      var list = originData.filter((element) {
        return element.contractType == 'PERPETUAL';
      }).toList();
      setState(() {
        listData = list;
      });
    } else {
      var list = originData.filter((element) {
        return element.contractType != 'PERPETUAL' && element.contractType != 'PREDICT';
      }).toList();
      setState(() {
        listData = list;
      });
    }
  }

  ///获取指定plate的列表数据
  List<MSXFuturesQuotaListBean> _getTabList({int? tabId}) {
    if (tabId == null) {
      return originData;
    }
    var list = originData.filter((element) {
      return element.plates?.contains(tabId.toString()) == true;
    }).toList();
    return list;
  }

  bool isPushed = false;
  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        isPushed = true;
        _refreshData();
        _startWsFollow();
        break;
      case LifecycleEvent.visible:
        if (isPushed) {
          isPushed = false;
          return;
        }
        _refreshController.refreshCompleted();
        _isRefreshing = false;
        _refreshData();
        _startWsFollow();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        _stopWsFollow();
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  void _startWsFollow() {
    _tickersRepository.startTickerFollow();
    if (widget.tabType == 0) {
      _tickersCoinRepository.startTickerFollow();
    }
  }

  void _stopWsFollow() {
    _tickersRepository.stopTickerFollow();
    if (widget.tabType == 0) {
      _tickersCoinRepository.stopTickerFollow();
    }
  }

  void setOptional(int itemId,
      {required String symbol,
      int mType = 0,
      String? contractType,
      String? cnName,
      String? enName}) {
    _futuresQuotaRepository
        .setOptional(symbol,
            type: mType,
            marketType: widget.marketType,
            contractType: contractType,
            cnName: cnName,
            enName: enName)
        .then((value) {
      if (mType == 0) {
        XCMToast.success(context.l10n().collect_success);
      } else {
        XCMToast.success(context.l10n().cancel_collect_success);
      }
      for (var element in listData) {
        if (element.symbol == symbol) {
          element.isOptional = mType == 0 ? true : false;
        }
      }
      setState(() {});
      _refreshData();
    }).onError((error, stackTrace) {});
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

        ///添加自选:如果用户未登录，添加到本地
        ///删除自选:如果用户未登录，删除本地
        if (MSXUserInfoManager().isLogin()) {
          doNextIfFuturesOpened(context, copyTradeType: MSXCopyTradeType.futures, doNext: () {
            setOptional(itemId,
                symbol: symbol,
                mType: mType,
                contractType: contractType,
                cnName: cnName,
                enName: enName);
          });
        } else {
          setOptional(itemId,
              symbol: symbol,
              mType: mType,
              contractType: contractType,
              cnName: cnName,
              enName: enName);
        }
        break;
      case 1:
        List<String>? postList;
        if (MSXUserInfoManager().isLogin()) {
          List<MSXFuturesQuotaListBean?> newList = [];
          var bean = listData.firstOrNullWhere((element) => element.symbol == symbol);
          newList.addAll(listData);
          newList.remove(bean);
          newList.insert(0, bean);
          postList = newList.map((e) => e?.symbol ?? '').toList();
        }

        ///置顶
        _futuresQuotaRepository
            .setSingleDataTopping(symbol, futuresLastList: postList, contractType: contractType)
            .then((value) {
          if (_sortType == MSXQuotaSortTypeEnum.none) {
            var bean = listData.firstOrNullWhere((element) => element.symbol == symbol);
            if (bean != null) {
              listData.remove(bean);
              listData.insert(0, bean);
            }
            setState(() {});
          }
        }).onError((error, stackTrace) => null);
        break;
      case 2:

        ///删除自选，如果用户未登录，删除本地的记录
        _futuresQuotaRepository
            .setOptional(symbol,
                type: 1,
                marketType: widget.marketType,
                contractType: contractType,
                cnName: cnName,
                enName: enName)
            .then((value) {
          XCMToast.success(context.l10n().cancel_collect_success);
          listData.removeWhere((element) => element.symbol == symbol);
          setState(() {});
          _refreshData();
        }).onError((error, stackTrace) {});
        break;
      case 3:

        ///编辑自选，跳转到编辑页面
        context.push(MSXRouterManifest.editOptionalPage(index: 1));
        break;
    }
  }

  Widget emptyWidget(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(
                  top: MSXUIConstants.px_10, left: MSXUIConstants.px_20, right: MSXUIConstants.px_20),
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  //设置列数
                  crossAxisCount: 2,
                  childAspectRatio: 1.745,
                  //设置横向间距
                  crossAxisSpacing: MSXUIConstants.px_12,
                  //设置主轴间距
                  mainAxisSpacing: MSXUIConstants.px_12),
              itemCount: listData.length,
              itemBuilder: _optionalEmptyItemBuilder),
          InkWell(
            onTap: () {
              /// 批量添加自选
              if (addToOptionalSymbolList.isNotEmpty) {
                if (MSXUserInfoManager().isLogin()) {
                  doNextIfFuturesOpened(context, copyTradeType: MSXCopyTradeType.futures, doNext: () {
                    addToFuturesOptional();
                  });
                } else {
                  addToFuturesOptional();
                }
              }
            },
            child: Container(
              width: double.infinity,
              height: MSXUIConstants.px_48,
              alignment: Alignment.center,
              margin: const EdgeInsets.symmetric(
                  horizontal: MSXUIConstants.px_24, vertical: MSXUIConstants.px_40),
              decoration: BoxDecoration(
                  color: addToOptionalSymbolList.isEmpty
                      ? context.cvColors().buttonDisabledColor
                      : context.cvColors().main,
                  borderRadius: BorderRadius.circular(MSXUIConstants.px_24)),
              child: Text(
                context.l10n().add_to_custom,
                style: context.font16().copyWith(
                    fontWeight: MSXFontWeightXT.medium,
                    color: addToOptionalSymbolList.isEmpty
                        ? context.cvColors().textWhite
                        : context.cvColors().textWhite),
              ),
            ),
          )
        ],
      ),
    );
  }

  void addToFuturesOptional() {
    _quotaRepository.add2FuturesOptional(addToOptionalSymbolList).then((value) {
      _refreshData(forceRefresh: true);
    });
  }

  Widget _optionalEmptyItemBuilder(BuildContext context, int index) {
    MSXFuturesQuotaListBean? bean = listData[index];
    var selected =
        addToOptionalSymbolList.firstWhereOrNull((element) => element == bean.symbol) != null;
    return InkWell(
      onTap: () {
        setState(() {
          if (selected) {
            addToOptionalSymbolList.remove(bean.symbol);
          } else {
            bean.symbol?.let((self) => addToOptionalSymbolList.add(self));
          }
        });
      },
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_12, vertical: MSXUIConstants.px_8),
        decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: const BorderRadius.all(Radius.circular(8))),
        alignment: Alignment.centerLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  _getSymbolShow(bean),
                  style: context.font16().copyWith(height: 1, fontWeight: MSXFontWeightXT.medium),
                ),
                const SizedBox(
                  width: 4,
                ),
                Text(
                  _getTypeName(bean),
                  style:
                      context.font12().copyWith(height: 1, color: context.cvColors().textSecond),
                )
              ],
            ),
            const SizedBox(
              height: 4,
            ),
            AutoSizeText(
              bean.close ?? '--',
              maxLines: 1,
              style: context.font16().copyWith(height: 1, fontWeight: MSXFontWeightXT.medium),
            ),
            const SizedBox(
              height: 12,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(bean.cr ?? '--',
                    style: context.font16().copyWith(
                        height: 1,
                        fontWeight: MSXFontWeightXT.medium,
                        color: bean.cr?.contains('-') == true
                            ? context.cvColors().negative
                            : context.cvColors().positive)),
                SvgPicture.asset(
                  selected ? MsximageAsset.assetSvgMsxQuotaSelectIcon : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
                  colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    MSXFuturesQuotaListBean? bean = listData[index];
    return GestureDetector(
      key: _key?[index],
      onLongPress: () {
        setState(() {
          _onLongPressedIndex = index;
        });
        final window = WidgetsBinding.instance.platformDispatcher.views.first;
        final statusBarHeight =
            window.viewPadding.top / window.devicePixelRatio;
        showSpotItemSelectedDialog(
                context: context,
                isOptionalPage: widget.tabType == 0,
                isAddOptional: bean.isOptional != true,
                symbol: bean.symbol,
                top: (_key?[index].globalPaintBounds?.top ?? statusBarHeight) -
                    statusBarHeight)
            .then((value) {
          if (value != null) {
            var valueAs = value['item'] as List<dynamic>;
            dealItemClick(valueAs[1],
                symbol: valueAs[0],
                mType: valueAs[2] == true ? 0 : 1,
                contractType: bean.contractType,
                cnName: bean.cnName,
                enName: bean.enName);
          }
          setState(() {
            _onLongPressedIndex = null;
          });
        });
      },
      child: Material(
        color: context.cvColors().bgFirst,
        child: InkWell(
          onTap: () {
            setState(() {
              _onLongPressedIndex = null;
            });
            //跳转到k线页面
            bean.symbol?.let((self) => context.push(MSXRouterManifest.kLineMainPage(
                type: bean.isUcontract == true ? MSXKlineMarketType.uType : MSXKlineMarketType.cType,
                symbol: self)));
          },
          splashColor: context.cvColors().splashColor,
          highlightColor: context.cvColors().highlightColor,
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: _onLongPressedIndex == index
                  ? context.cvColors().backgroundButton
                  : Colors.transparent,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Row(
                              children: [
                                Text(
                                  _getSymbolShow(bean),
                                  style: context
                                      .font16()
                                      .copyWith(height: 1, fontWeight: MSXFontWeightXT.medium),
                                ),
                                const SizedBox(
                                  width: 4,
                                ),
                                Text(
                                  _getTypeName(bean),
                                  style: context
                                      .font12()
                                      .copyWith(height: 1, color: context.cvColors().textSecond),
                                )
                              ],
                            ),
                            // SizedBox(
                            //   height: MSXUIConstants.px_2,
                            // ),
                            Expanded(
                              child: AutoSizeText(
                                bean.close ?? '--',
                                maxLines: 1,
                                textAlign: TextAlign.end,
                                style: context
                                    .font16()
                                    .copyWith(height: 1, fontWeight: MSXFontWeightXT.medium),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(
                          height: 6,
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Offstage(
                              offstage: bean.isOptional != true,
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
                                '${bean.vol?.toAbbreviationString(context) ?? '--'} ${bean.quoteCurrency?.toUpperCase()}',
                                style: context
                                    .font12()
                                    .copyWith(height: 1, color: context.cvColors().textSecond),
                              ),
                            ),
                            Text(
                              bean.convert == null ? '--' : '$convertCoinUnit${bean.convert}',
                              style: context
                                  .font12()
                                  .copyWith(height: 1, color: context.cvColors().textSecond),
                            )
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 30,
                  ),
                  Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: 80,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: bean.cr?.contains('-') == true
                                ? context.cvColors().negative
                                : context.cvColors().positive,
                            borderRadius: const BorderRadius.all(Radius.circular(6))),
                        child: Text(bean.cr ?? '--',
                            style: context.font14().copyWith(
                                fontWeight: MSXFontWeightXT.medium, color: context.cvColors().white)),
                      ))
                ],
              )),
        ),
      ),
    );
  }

  //获取市场的类型名称
  String _getTypeName(MSXFuturesQuotaListBean? bean) {
    String name = context.l10n().flutter_futures_contract_swap; //永续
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

  //获取市场名显示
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

  @override
  void didReceiveFuturesTickersData(List<MSXTickerModel> data, MSXKlineMarketType type) {
    _futuresQuotaRepository.dealWsTickersDatas(data, listData).then((value) {
      value?.let((self) {
        if (self.isEmpty) {
          return;
        }

        ///排序
        _futuresQuotaRepository
            .sortFuturesQuotaList(value, _sortType, widget.tabType == 0, sortDefault: false)
            .then((value) {
          setState(() {
            listData = value;
          });
        });
      });
    }).onError((error, stackTrace) {});
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    //此为合约页面，不需要实现
  }

  Future<void> _getTypeSymbolList({bool forceRefresh = false}) async {
    final value = await _futuresQuotaRepository.obtainTypeSymbolList(
      quotaBean: MSXQuotaItemModel(id: MSXQuotaItemIdEnum.all.value),
      uFutures: widget.marketType == MSXKlineMarketType.uType,
      isOptional: widget.tabType == 0,
      currentIndex: _currentContractType,
    );

    _key = List.generate(value.second.length, (index) => GlobalKey());
    if (listData.isEmpty ||
        (value.first != isOptionalEmpty && widget.tabType == 0) ||
        (value.second.length != listData.length && widget.tabType == 0) ||
        forceRefresh) {
      originData = value.second;
      isOptionalEmpty = value.first;

      listData = value.second;
      if (isOptionalEmpty == true) {
        var addToOptionalList = listData.map((e) => e.symbol ?? '');
        addToOptionalSymbolList.clear();
        addToOptionalSymbolList.addAll(addToOptionalList);
      }
      isWaiting = false;
    }
    //后获取ticker，是否在收藏列表中
    final value2 = await _futuresQuotaRepository.obtainTabSymbolTickers(
        tabList: value.second,
        typeApi: widget.marketType.futuresMarketKey(),
        isOptional: widget.tabType == 0);

    originData = value2;
    if (widget.tabType == 0) {
      listData = value2;
    } else {
      changeFuturesType(_currentContractType);
    }
  }

  Future<void> _getConvertCoinUnit() async {
    _quotaRepository.obtainConvertCoinUnit().then((value) {
      setState(() {
        convertCoinUnit = value;
      });
    }).onError((error, stackTrace) {});
  }
}
