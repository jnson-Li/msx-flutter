import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_index.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFuturesInformationTabPageIndex extends StatefulWidget {
  final bool showSelect;
  final String symbol;
  final String futuresTypeApi;
  final String interval;

  const MSXFuturesInformationTabPageIndex({super.key,
    required this.showSelect,
    required this.symbol,
    required this.futuresTypeApi,
    required this.interval});

  @override
  State<MSXFuturesInformationTabPageIndex> createState() =>
      MSX_FuturesInformationTabPageIndexState();
}

class MSX_FuturesInformationTabPageIndexState extends State<MSXFuturesInformationTabPageIndex> {
  late final List _list = [];
  late MSXFuturesSymbolModel? symbolInfo;
  late int mTypePrice = 0; //0 指数价格  1标记价格
  late String mTypePriceContent = "";

  /// 等待加载数据
  bool _isWaitingLoad = true;

  final RefreshController _refreshController =
  RefreshController(initialRefresh: false);

  @override
  void initState() {
    super.initState();
    _getSymbolInfo();
    _refreshController.loadNoData();
  }

  // 信息页独立解析市场配置；切换币对/市场或销毁后不应用旧结果。
  void _getSymbolInfo() async {
    final requestedSymbol = widget.symbol;
    final requestedApi = widget.futuresTypeApi;
    try {
      var bean = await MSXFuturesMarketDataRepository.instance.resolve(MSXFuturesMarketDataRepository.marketForApi(widget.futuresTypeApi), widget.symbol);
    if (!mounted || requestedSymbol != widget.symbol || requestedApi != widget.futuresTypeApi) return;
      setState(() {
        symbolInfo = bean;
        updateText(context
            .l10n()
            .flutter_index_price, 0);
      });
    } catch (e) {
      logger.e(e);
    }
  }

  void updateText(String newText, int type) {
    setState(() {
      mTypePriceContent = newText;
      mTypePrice = type;
    });
    _list.clear;
    _getData();
  }

  void changeListData() {}

  void _showBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(15.0),
              topRight: Radius.circular(15.0),
            ),
            color: context
                .cvColors()
                .bgFirst,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            InkWell(
              onTap: () {
                updateText(context
                    .l10n()
                    .flutter_index_price, 0);
                Navigator.pop(context, 'closed');
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(16.0, 18.0, 0, 18.0),
                        child: Text(context
                            .l10n()
                            .flutter_index_price,
                            style: context.h2().copyWith(
                                color: context
                                    .cvColors()
                                    .textFirst,
                                fontWeight: MSXFontWeightXT.regular))),
                  ),
                  Visibility(
                    visible: mTypePrice == 0,
                    child: IconButton(
                      icon: Image.asset(
                          context.asset(MsximageAsset.assetWebpMsxIconsCoinSelIv),
                          width: 16,
                          height: 14),
                      onPressed: () {},
                    ),
                  )
                ],
              ),
            ),
            InkWell(
              onTap: () {
                updateText(context
                    .l10n()
                    .flutter_futures_mark_price, 1);
                Navigator.pop(context, 'closed');
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(16.0, 18.0, 0, 18.0),
                        child: Text(context
                            .l10n()
                            .flutter_futures_mark_price,
                            style: context.h2().copyWith(
                                color: context
                                    .cvColors()
                                    .textFirst,
                                fontWeight: MSXFontWeightXT.regular))),
                  ),
                  Visibility(
                    visible: mTypePrice == 1,
                    child: IconButton(
                      icon: Image.asset(
                          context.asset(MsximageAsset.assetWebpMsxIconsCoinSelIv),
                          width: 16,
                          height: 14),
                      onPressed: () {},
                    ),
                  )
                ],
              ),
            ),
            Container(
              height: 5,
              decoration: const BoxDecoration(
                color: Colors.black12,
              ),
            ),
            InkWell(
              onTap: () {
                Navigator.pop(context, 'closed');
              },
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(0.0, 18.0, 0, 18.0),
                  child: Text(context
                      .l10n()
                      .cancel,
                      style: context
                          .h2()
                          .copyWith(color: context
                          .cvColors()
                          .textFirst, fontWeight: MSXFontWeightXT.regular))),
            ),
          ]),
        );
      },
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        [
          Expanded(
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 10.0, 0, 0),
                  child: Text(context
                      .l10n()
                      .time,
                      style: context
                          .h3()
                          .copyWith(color: context
                          .cvColors()
                          .textDisable)))),
          InkWell(
            onTap: () {
              _showBottomSheet(context);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(0.0, 0.0, 0.0, 0),
                  child: Text(mTypePriceContent,
                      style: context
                          .h3()
                          .copyWith(color: context
                          .cvColors()
                          .textDisable)),
                ),
                Padding(
                    padding: const EdgeInsets.fromLTRB(5.0, 0.0, 16.0, 0),
                    child: Image.asset(
                        context.asset(
                            MsximageAsset.assetWebpMsxIconsFuturesInfoArrowDropDown),
                        width: 8,
                        height: 6))
              ],
            ),
          )
        ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceAround),
        Expanded(
          child: _isWaitingLoad
              ? _shimmerWidget()
              : SmartRefresher(
              enablePullUp: false,
              enablePullDown: true,
              onRefresh: _onRefresh,
              controller: _refreshController,
              child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: _list.isEmpty ? 1 : _list.length,
                  itemBuilder: _itemBuilder)),
        )
      ],
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_list.isEmpty) {
      return const MSXEmptyDataWidget();
    }

    Widget? item = MSXFuturesInformationTabPageIndexItem(
        date: _list[index].date,
        time: _list[index].time,
        amount: _list[index].amount,
        unit: _list[index].unit);
    return InkWell(
      child: item,
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXFuturesInformationTabPageIndexShimmerWidget());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn());
  }

  String getOriginKLineKey() {
    return symbolInfo != null
        ? (mTypePrice == 0
        ? "${symbolInfo?.baseCoin}_index"
        : "${(symbolInfo?.underlyingType == MSXUnderlyingType.U_BASED.name)
        ? symbolInfo?.symbol.replaceAll("_usdt", "_mark")
        : symbolInfo?.symbol}")
        : "";
  }

  /// 数据请求
  void _getData() {
    MSXFuturesInformationRepository()
        .getIndexList(
        futuresTypeApi: widget.futuresTypeApi,
        symbol: getOriginKLineKey(),
        interval: widget.interval)
        .then((value) {
      _isWaitingLoad = false;
      //处理数据
      var valueList = [];
      var valueBean = value;
      if (valueBean != null && valueBean.isNotEmpty) {
        for (var item in valueBean) {
          String date = "";
          date = DateFormat('yyyy-MM-dd').format(
              DateTime.fromMillisecondsSinceEpoch(item?.t?.toInt() ?? 0));
          String time = "";
          time = DateFormat('HH:mm:ss').format(
              DateTime.fromMillisecondsSinceEpoch(item?.t?.toInt() ?? 0));
          String amount = item?.c ?? "";
          String unit = symbolInfo?.quoteCoin.toUpperCase() ?? "";
          MSXFuturesIndex bean =
          MSXFuturesIndex(date: date, time: time, amount: amount, unit: unit);
          valueList.add(bean);
        }
      }

      setState(() {
        _list.clear();
        _list.addAll(valueList);
        if (_list.isEmpty) {
          _refreshController.loadNoData();
        } else {
          _refreshController.loadComplete();
        }
        _refreshController.refreshCompleted();
      });
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
      _refreshController.loadComplete();
      _refreshController.refreshCompleted();
      setState(() {
        _isWaitingLoad = false;
      });
    });
  }

  /// 刷新
  void _onRefresh() {
    _getData();
  }
}

class MSXFuturesInformationTabPageIndexItem extends StatelessWidget {
  const MSXFuturesInformationTabPageIndexItem({
    super.key,
    required this.date,
    required this.time,
    required this.amount,
    required this.unit,
  });

  final String date;
  final String time;
  final String amount;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return MSXKeepAliveWrapper(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            height: 16,
          ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(date,
                  style: context
                      .h3()
                      .copyWith(color: context
                      .cvColors()
                      .textFirst)),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(amount,
                  style: context
                      .h3()
                      .copyWith(color: context
                      .cvColors()
                      .textFirst)),
            )
          ]),
          const SizedBox(
            height: 9,
          ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(time,
                  style: context
                      .h3()
                      .copyWith(color: context
                      .cvColors()
                      .textDisable)),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(unit,
                  style: context
                      .h3()
                      .copyWith(color: context
                      .cvColors()
                      .textDisable)),
            )
          ]),
          const SizedBox(
            height: 16,
          ),
        ],
      ).intoContainer(
          decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(
                      width: 1,
                      color: context
                          .cvColors()
                          .inputBackground,
                      style: BorderStyle.solid)))),
    );
  }
}

class MSXFuturesInformationTabPageIndexShimmerWidget extends StatelessWidget {
  const MSXFuturesInformationTabPageIndexShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return [
      [
        Container(width: 80, height: 12, color: context
            .cvColors()
            .white)
            .intoShimmer(context),
        const SizedBox(height: 8),
        Container(width: 120, height: 12, color: context
            .cvColors()
            .white)
            .intoShimmer(context)
      ].intoColumn(crossAxisAlignment: CrossAxisAlignment.start),
      [
        Container(width: 80, height: 12, color: context
            .cvColors()
            .white)
            .intoShimmer(context),
        const SizedBox(height: 8),
        Container(width: 120, height: 12, color: context
            .cvColors()
            .white)
            .intoShimmer(context)
      ].intoColumn(crossAxisAlignment: CrossAxisAlignment.end),
    ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween).intoContainer(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    width: 1,
                    color: context
                        .cvColors()
                        .inputBackground,
                    style: BorderStyle.solid))));
  }
}
