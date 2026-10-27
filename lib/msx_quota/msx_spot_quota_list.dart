import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota/msx_widgets/msx_quota_shimmer_widget.dart';
import 'package:msx/msx_quota/msx_widgets/msx_spot_quota_list_header.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_static_data.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

///行情列表
class MSXSpotQuotaList extends StatefulWidget {
  const MSXSpotQuotaList(
      {super.key,
      required this.index,
      required this.tabBean,
      this.bizType = MSXBizType.spot,
      this.isPopup = false,
      this.clickSymbolCallback,
      this.inputKey});

  final MSXQuotaItemModel tabBean;

  final int index;

  ///是否是弹窗
  final bool isPopup;

  final MSXBizType bizType;

  ///点击条目返回市场名称,bizType,是否是etf
  ///key:symbol,bizType,isEtf
  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;

  final String? inputKey;

  @override
  State<MSXSpotQuotaList> createState() => MSXSpotQuotaListState();
}

class MSXSpotQuotaListState extends State<MSXSpotQuotaList>
    implements MSXTickersListener {
  // 刷新控制器
  late RefreshController _refreshController;

  //
  late MSXQuotaItemModel tabBean;

  // 页面列表数据
  List<MSXSpotQuotaListModel> listData = [];

  // 页面列表数据请求
  late MSXQuotaRepo _quotaRepository;

  List<GlobalKey>? _key;

  late MSXTickersRepo _tickersRepository;

  //排序方式
  late MSXQuotaSortTypeEnum _sortType;

  //当前折合币种单位
  String? convertCoinUnit;

  //
  bool _isRefreshing = false;

  bool isWaiting = true;

  bool? isOptionalEmpty;

  List<String> addToOptionalSymbolList = [];

  int? onLongPressedIndex;

  //获取列表比对前三个数据
  List<String> _getFirstThreeSymbolList(List<MSXSpotQuotaListModel?>? list) {
    var getList = <String>[];
    if (list != null && list.isNotEmpty) {
      for (var value in list) {
        if (getList.length < 3) {
          getList.add(value?.symbol ?? "");
        } else {
          return getList;
        }
      }
    }
    return getList;
  }

  @override
  void initState() {
    super.initState();
    _addListen();
    _initData();
    // _refreshData();
    // _startWsFollow();
  }

  void _initData() {
    _tickersRepository = MSXSpotTickersRepos(delegate: this);
    _refreshController = RefreshController();
    _quotaRepository = MSXQuotaRepo();
    tabBean = widget.tabBean;
    _sortType = MSXQuotaSortTypeEnum.none;
  }

  void _addListen() {
    eventBus.on<MSXQuotaEvent>().listen((event) {
      _refreshData(forceRefresh: true);
    });
    eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == 'spotList') {
        _quotaRepository.refreshFavoriteLists(listData, tabBean).then((value) {
          setState(() {
            listData = value;
          });
        });
      }
      if (tabBean.id == MSXQuotaItemIdEnum.optional.value && widget.isPopup) {
        _refreshData(forceRefresh: true);
      }
    });
  }

  //从一开始重新请求的数据
  void _refreshData({bool forceRefresh = false}) {
    if (_isRefreshing) {
      return;
    }
    _isRefreshing = true;
    List<Future> futures = [
      _getConvertCoinUnit(),
      _getTabSymbolList(forceRefresh: forceRefresh),
    ];
    Future.wait(futures).then((value) => {
          _refreshController.refreshCompleted(),
          _isRefreshing = false,
          setState(() {}),
        });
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
  }

  void _stopWsFollow() {
    _tickersRepository.stopTickerFollow();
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
            offstage: listData.isEmpty || isOptionalEmpty == true,
            child: MSXSpotQuotaListHeader(
              isPopup: widget.isPopup,
              sortTypeCallback: (value) {
                _sortType = value;
                _quotaRepository
                    .sortSpotQuotaList(listData, _sortType,
                        widget.tabBean.id == MSXQuotaItemIdEnum.optional.value)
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
            onRefresh: () async {
              _refreshData();
              await Future.delayed(const Duration(seconds: 2));
              _refreshController.refreshCompleted();
            },
            child: isWaiting
                ? const MSXQuotaShimmerWidget()
                : isOptionalEmpty == true || listData.isEmpty
                    ? widget.tabBean.id == MSXQuotaItemIdEnum.optional.value
                        ? widget.isPopup
                            ? emptyPopupWidget(context)
                            : emptyWidget(context)
                        : const MSXEmptyDataWidget(top: 90, isCenter: false)
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: listData.length,
                        itemBuilder:
                            widget.isPopup ? _itemBuilderPopup : _itemBuilder),
          ))
        ],
      ),
    );
  }

  Widget emptyPopupWidget(BuildContext context) {
    return InkWell(
      onTap: () {
        context.push(
            MSXWalletMainRouters.homeSearchPage(fromPageName: 'markets_search'));
      },
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        // SvgPicture.asset(context.asset("assets/quota/optional_empty_icon.svg")),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
          child: Text(context.l10n().add_optional,
              style: context.font16().copyWith(color: context.cvColors().main)),
        ),
      ]),
    );
  }

  Widget emptyWidget(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(
                  top: MSXUIConstants.px_10,
                  left: MSXUIConstants.px_20,
                  right: MSXUIConstants.px_20),
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  //设置列数
                  crossAxisCount: 2,
                  childAspectRatio: 1.745,
                  //设置横向间距
                  crossAxisSpacing: MSXUIConstants.px_12,
                  //设置主轴间距
                  mainAxisSpacing: MSXUIConstants.px_12),
              itemCount: listData.isNotEmpty ? listData.length : 0,
              itemBuilder: _optionalEmptyItemBuilder),
          InkWell(
            onTap: () {
              /// 批量添加自选
              if (addToOptionalSymbolList.isNotEmpty) {
                _quotaRepository
                    .add2SpotOptional(addToOptionalSymbolList)
                    .then((value) {
                  _refreshData(forceRefresh: true);
                });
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

  Widget _optionalEmptyItemBuilder(BuildContext context, int index) {
    MSXSpotQuotaListModel? bean = listData[index];
    var selected = addToOptionalSymbolList
            .firstWhereOrNull((element) => element == bean.symbol) !=
        null;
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
        padding: const EdgeInsets.symmetric(
            horizontal: MSXUIConstants.px_12, vertical: MSXUIConstants.px_8),
        decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: const BorderRadius.all(Radius.circular(8))),
        alignment: Alignment.centerLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                      text: bean.baseCurrencyDisplayName ?? '',
                      style: context.font16().copyWith(
                          height: 1,
                          fontWeight: MSXFontWeightXT.medium,
                          color: context.cvColors().textFirst)),
                  TextSpan(
                      text: ' / ${bean.quoteCurrency?.toUpperCase() ?? ''}',
                      style: context.font14().copyWith(
                          height: 1,
                          color: context.cvColors().textSecond)),
                ],
              ),
            ),
            const SizedBox(
              height: 4,
            ),
            AutoSizeText(
              bean.close ?? '--',
              maxLines: 1,
              style: context
                  .font16()
                  .copyWith(height: 1, fontWeight: MSXFontWeightXT.medium),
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
                  selected
                      ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                      : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst,
                      BlendMode.srcATop),
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  //处理添加自选，置顶，删除自选，编辑自选的点击事件
  void dealItemClick(int itemId, {required String symbol, int mType = 0}) {
    switch (itemId) {
      case 0:

        ///添加自选:如果用户未登录，添加到本地
        ///删除自选:如果用户未登录，删除本地
        _quotaRepository.changeOptional(symbol, type: mType).then((value) {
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
        }).onError((error, stackTrace) {
          logger.e("error", error: error);
        });
        break;
      case 1:
        List<MSXSpotSymbolStar>? postList;
        if (MSXUserInfoManager().isLogin()) {
          List<MSXSpotQuotaListModel?> newList = [];
          var bean =
              listData.firstOrNullWhere((element) => element.symbol == symbol);
          newList.addAll(listData);
          newList.remove(bean);
          newList.insert(0, bean);
          postList =
              newList.map((e) => MSXSpotSymbolStar(symbol: e?.symbol)).toList();
        }

        ///置顶
        _quotaRepository
            .setSingleDataTop(symbol, spotLastList: postList)
            .then((value) {
          if (_sortType == MSXQuotaSortTypeEnum.none) {
            var bean = listData
                .firstOrNullWhere((element) => element.symbol == symbol);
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
        _quotaRepository.changeOptional(symbol, type: 1).then((value) {
          XCMToast.success(context.l10n().cancel_collect_success);
          listData.removeWhere((element) => element.symbol == symbol);
          setState(() {});
          _refreshData();
        }).onError((error, stackTrace) {
          logger.e("$error");
        });
        break;
      case 3:

        ///编辑自选，跳转到编辑页面
        context.push(MSXRouterManifest.editOptionalPage(index: 0));
        break;
    }
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    MSXSpotQuotaListModel? bean = listData[index];
    return GestureDetector(
      key: _key?[index],
      onLongPress: () {
        setState(() {
          onLongPressedIndex = index;
        });
        final window = WidgetsBinding.instance.platformDispatcher.views.first;
        final statusBarHeight =
            window.viewPadding.top / window.devicePixelRatio;
        showSpotItemSelectedDialog(
                context: context,
                isOptionalPage: widget.tabBean.id == MSXQuotaItemIdEnum.optional.value,
                isAddOptional: bean.isOptional != true,
                symbol: bean.symbol,
                top: (_key?[index].globalPaintBounds?.top ?? statusBarHeight) -
                    statusBarHeight)
            .then((value) {
          if (value != null) {
            var valueAs = value['item'] as List<dynamic>;
            dealItemClick(valueAs[1],
                symbol: valueAs[0], mType: valueAs[2] == true ? 0 : 1);
          }
          setState(() {
            onLongPressedIndex = null;
          });
        });
      },
      child: Material(
        color: context.cvColors().bgFirst,
        child: InkWell(
          onTap: () {
            setState(() {
              onLongPressedIndex = null;
            });
            //跳转到k线页面
            bean.symbol
                ?.let((self) => context.push(MSXRouterManifest.kLineMainPage(
                    type: MSXKlineMarketType.spot,
                    symbol: self,
                    initPrice: bean.close ?? '--')));
          },
          splashColor: context.cvColors().splashColor,
          highlightColor: context.cvColors().highlightColor,
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: onLongPressedIndex == index
                  ? context.cvColors().inputBackground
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
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                    maxWidth: kJCScreenUtil.screenWidth - 220),
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                          text: bean.baseCurrencyDisplayName ??
                                              '',
                                          style: context.font16().copyWith(
                                              height: 1,
                                              fontWeight: MSXFontWeightXT.medium,
                                              color: context
                                                  .cvColors()
                                                  .textFirst)),
                                      TextSpan(
                                          text:
                                              ' / ${bean.quoteCurrency?.toUpperCase() ?? ''}',
                                          style: context.font12().copyWith(
                                              height: 1,
                                              color: context
                                                  .cvColors()
                                                  .textSecond)),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(
                                width: 4,
                              ),
                              // Visibility(
                              //   visible: bean?.ratio.isNotNullOrEmpty == true ||
                              //       isNft,
                              //   child: Container(
                              //     height: 16,
                              //     padding:
                              //         const EdgeInsets.symmetric(horizontal: 4),
                              //     alignment: Alignment.center,
                              //     decoration: BoxDecoration(
                              //         color: context.cvColors().mainA10,
                              //         borderRadius: const BorderRadius.all(
                              //             Radius.circular(2))),
                              //     child: Text(
                              //         isNft ? 'Softnote' : '${bean?.ratio}X',
                              //         style: context.font12().copyWith(
                              //             color: context.cvColors().main,
                              //             fontWeight: MSXFontWeightXT.medium,
                              //             height: 1)),
                              //   ),
                              // ),
                              // Visibility(
                              //   visible: etfConfig != null,
                              //   child: Container(
                              //     height: 16,
                              //     margin: EdgeInsets.only(
                              //         left: bean?.ratio.isNotNullOrEmpty ==
                              //                     true ||
                              //                 isNft
                              //             ? 4
                              //             : 0),
                              //     padding: const EdgeInsets.symmetric(
                              //         vertical: 3, horizontal: 4),
                              //     decoration: BoxDecoration(
                              //         color: etfConfig?.direction ==
                              //                 MSXLongShortDirection.LONG
                              //             ? context.cvColors().positiveA10
                              //             : context.cvColors().negativeA10,
                              //         borderRadius: const BorderRadius.all(
                              //             Radius.circular(4))),
                              //     child: Text(
                              //         '${etfConfig?.maxLeverage ?? ''}X',
                              //         style: context.font12().copyWith(
                              //             color: etfConfig?.direction ==
                              //                     MSXLongShortDirection.LONG
                              //                 ? context.cvColors().positive
                              //                 : context.cvColors().negative,
                              //             fontWeight: MSXFontWeightXT.medium,
                              //             height: 1)),
                              //   ),
                              // ),
                            ],
                          ),
                          Expanded(
                            child: AutoSizeText(
                              bean.close ?? '--',
                              maxLines: 1,
                              textAlign: TextAlign.end,
                              style: context.font16().copyWith(
                                  height: 1, fontWeight: MSXFontWeightXT.medium),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: MSXUIConstants.px_4,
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
                                  height: 12),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${bean.vol?.toAbbreviationString(context) ?? '--'} ${bean.quoteCurrency?.toUpperCase()}',
                              style: context.font12().copyWith(
                                  height: 1,
                                  color: context
                                      .cvColors()
                                      .textSecond),
                            ),
                          ),
                          Text(
                            bean.convert == null
                                ? '--'
                                : '$convertCoinUnit${bean.convert}',
                            style: context.font12().copyWith(
                                height: 1,
                                color:
                                    context.cvColors().textSecond),
                          )
                        ],
                      ),
                    ],
                  )),
                  const SizedBox(width: 30),
                  Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: 80,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: bean.isOnLine == true
                                ? bean.cr?.contains('-') == true
                                    ? context.cvColors().negative
                                    : context.cvColors().positive
                                : context.cvColors().textDisable,
                            borderRadius: const BorderRadius.all(
                                Radius.circular(MSXUIConstants.px_6))),
                        child: Text(bean.cr ?? '--',
                            style: context.font14().copyWith(
                                fontWeight: MSXFontWeightXT.medium,
                                color: context.cvColors().white)),
                      ))
                ],
              )),
        ),
      ),
    );
  }

  Widget? _itemBuilderPopup(BuildContext context, int index) {
    MSXSpotQuotaListModel? bean = listData[index];
    var etfConfig = MSXEtfMarketConfigRepository()
        .getEtfMarketConfig(symbol: bean.symbol ?? '');
    return Material(
      color: context.cvColors().bgFirst,
      child: InkWell(
        splashColor: context.cvColors().splashColor,
        highlightColor: context.cvColors().highlightColor,
        onTap: () {
          ///切换市场的点击事件
          var map = MSXSymbolCallbackModel().get(
              bizType: widget.bizType,
              isEtf: etfConfig != null,
              symbol: bean.symbol ?? '');
          if (etfConfig != null) {
            MSXSpotTradePrefs.setSpotTradeSymbol(bean.symbol ?? '',
                bizType: widget.bizType, isEtf: true);
          }
          widget.clickSymbolCallback?.call(map);
        },
        child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.px_20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: kJCScreenUtil.screenWidth - 220),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                                text: bean.baseCurrencyDisplayName ?? '',
                                style: context.font16().copyWith(
                                    fontWeight: MSXFontWeightXT.medium,
                                    color: context
                                        .cvColors()
                                        .textFirst)),
                            TextSpan(
                                text:
                                    ' / ${bean.quoteCurrency?.toUpperCase() ?? ''}',
                                style: context.font14().copyWith(
                                    color: context
                                        .cvColors()
                                        .textSecond)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(
                      width: 4,
                    ),
                  ],
                ),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AutoSizeText(
                          MSXSpotTradeStaticData().showIndent
                              ? bean.closeIntentString ?? '--'
                              : bean.close ?? '--',
                          maxLines: 1,
                          textAlign: TextAlign.end,
                          style: context
                              .font16()
                              .copyWith(fontWeight: MSXFontWeightXT.medium),
                        ),
                        const SizedBox(
                          height: MSXUIConstants.px_2,
                        ),
                        AutoSizeText(
                          bean.cr ?? '--',
                          maxLines: 1,
                          textAlign: TextAlign.end,
                          style: context.h5().copyWith(
                              color: bean.cr?.contains('-') == true
                                  ? context.cvColors().negative
                                  : context.cvColors().positive),
                        )
                      ],
                    ),
                    const SizedBox(
                      width: 20,
                    ),
                    InkWell(
                      onTap: () {
                        ///添加自选:如果用户未登录，添加到本地
                        ///删除自选:如果用户未登录，删除本地
                        _quotaRepository
                            .changeOptional(bean.symbol ?? '',
                                type: tabBean.id == MSXQuotaItemIdEnum.optional.value
                                    ? 1
                                    : bean.isOptional == true
                                        ? 1
                                        : 0)
                            .then((value) {
                          if (tabBean.id == MSXQuotaItemIdEnum.optional.value) {
                            XCMToast.success(context.l10n().cancel_collect_success);
                          } else {
                            if (bean.isOptional == true) {
                              XCMToast.success(
                                  context.l10n().cancel_collect_success);
                            } else {
                              XCMToast.success(context.l10n().collect_success);
                            }
                          }

                          if (tabBean.id == MSXQuotaItemIdEnum.optional.value) {
                            listData
                                .firstOrNullWhere((element) =>
                                    element.symbol == bean.symbol)
                                ?.let((self) {
                              setState(() {
                                listData.remove(self);
                              });
                            });
                          } else {
                            for (var element in listData) {
                              if (element.symbol == bean.symbol) {
                                element.isOptional =
                                    !(bean.isOptional ?? false);
                              }
                            }
                          }
                          eventBus.fire(MSXCollectEvent(page: 'spotList'));
                          eventBus.fire(MSXCollectEvent(page: 'drawer'));
                        }).onError((error, stackTrace) {
                          logger.e("error", error: error);
                        });
                      },
                      child: SvgPicture.asset(
                        MsximageAsset.assetSvgMsxFuturesFavorites,
                        fit: BoxFit.fill,
                        width: 20,
                        height: 20,
                        colorFilter: ColorFilter.mode(
                            bean.isOptional == true ||
                                    tabBean.id == MSXQuotaItemIdEnum.optional.value
                                ? context.cvColors().orange
                                : context.cvColors().buttonDisabledColor,
                            BlendMode.srcATop),
                      ),
                    ),
                  ],
                )
              ],
            )),
      ),
    );
  }

  @override
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {
    //合约回调，不用实现，
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    if (listData.isEmpty) {
      return;
    }
    _quotaRepository.dealWsTickersDatas(data, listData).then((value) {
      value?.let((self) {
        ///排序
        _quotaRepository
            .sortSpotQuotaList(value, _sortType,
                widget.tabBean.id == MSXQuotaItemIdEnum.optional.value,
                sortDefault: false)
            .then((value) {
          if (mounted) {
            setState(() {
              listData = value;
            });
          }
        });
      });
    }).onError((error, stackTrace) {});
  }

  Future<void> _getTabSymbolList({bool forceRefresh = false}) async {
    final value = await _quotaRepository.obtainTabSymbolList(
        quotaBean: tabBean, bizType: widget.bizType, isPopup: widget.isPopup);
    _key = List.generate(value.second.length, (index) => GlobalKey());
    if (listData.isEmpty ||
        value.second.length != listData.length ||
        (value.first != isOptionalEmpty &&
            tabBean.id == MSXQuotaItemIdEnum.optional.value) ||
        forceRefresh) {
      isOptionalEmpty = value.first;
      listData = value.second;
      //初始化埋点
      // FirebaseAnalyticsUtil.logViewItemList(list: FireBaseEventEnum.market_spot.name, position: FireBaseEventEnum.spot_usd.name);

      // _logFirebaseEvent(widget.tabBean,listData);
      if (widget.tabBean.id == MSXQuotaItemIdEnum.usds.value ||
          widget.tabBean.id == MSXQuotaItemIdEnum.btc.value ||
          widget.tabBean.id == MSXQuotaItemIdEnum.optional.value) {
        FirebaseAnalyticsUtil.logViewItemList(
            currency: "USD",
            listName: FireBaseEventEnum.market_spot.name,
            items: _getFirstThreeSymbolList(listData));

        if (widget.tabBean.id == MSXQuotaItemIdEnum.usds.value) {
          FirebaseAnalyticsUtil.logViewItemList(
              currency: "USD",
              listName: FireBaseEventEnum.spot_usd.name,
              items: _getFirstThreeSymbolList(listData));
        } else if (widget.tabBean.id == MSXQuotaItemIdEnum.btc.value) {
          FirebaseAnalyticsUtil.logViewItemList(
              currency: "USD",
              listName: FireBaseEventEnum.spot_btc.name,
              items: _getFirstThreeSymbolList(listData));
        }
      } else {
        FirebaseAnalyticsUtil.logViewItemList(
            currency: "USD",
            listName: FireBaseEventEnum.market_zones.name,
            items: _getFirstThreeSymbolList(listData));
      }

      if (isOptionalEmpty == true) {
        var addToOptionalList = listData.map((e) => e.symbol ?? '');
        addToOptionalSymbolList.clear();
        addToOptionalSymbolList.addAll(addToOptionalList);
      }
      isWaiting = false;
    }
    final value2 = await _quotaRepository.getTabSymbolTickers(
        tabList: listData, isToConverIn: !widget.isPopup);
    final value3 = await _quotaRepository.sortSpotQuotaList(
        value2, _sortType, widget.tabBean.id == MSXQuotaItemIdEnum.optional.value);
    if (mounted) {
      listData = value3;
    }
  }

  Future<void> _getConvertCoinUnit() async {
    _quotaRepository.obtainConvertCoinUnit().then((value) {
      if (mounted) {
        setState(() {
          convertCoinUnit = value;
        });
      }
    }).onError((error, stackTrace) {});
  }
}
