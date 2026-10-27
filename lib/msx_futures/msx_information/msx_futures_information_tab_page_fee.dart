import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_futures_data.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_fee_model.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';

class MSXFuturesInformationTabPageFee extends StatefulWidget {
  final bool showSelect;
  final String symbol;
  final String futuresTypeApi;

  const MSXFuturesInformationTabPageFee({super.key,
    required this.showSelect,
    required this.symbol,
    required this.futuresTypeApi});

  @override
  State<MSXFuturesInformationTabPageFee> createState() =>
      MSX_FuturesInformationTabPageFeeState();
}

class MSX_FuturesInformationTabPageFeeState
    extends State<MSXFuturesInformationTabPageFee> {
  late List _list = [];
  late MSXFuturesSymbolModel? symbolInfo;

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
        _getData();
      });
    } catch (e) {
      logger.e(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MSXKeepAliveWrapper(child: Column(
      children: [
        [
          Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 10.0, 0, 0),
              child: Text(context
                  .l10n()
                  .time,
                  style: context
                      .h3()
                      .copyWith(color: context
                      .cvColors()
                      .textDisable))),
          Padding(
              padding: const EdgeInsets.fromLTRB(0.0, 10.0, 16.0, 0),
              child: Text(context
                  .l10n()
                  .flutter_charging_interval,
                  style: context
                      .h3()
                      .copyWith(color: context
                      .cvColors()
                      .textDisable))),
        ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween),
        [
          Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 0.0, 0.0, 0),
              child: Text("/${context
                  .l10n()
                  .flutter_futures}",
                  style: context
                      .h3()
                      .copyWith(color: context
                      .cvColors()
                      .textDisable))),
          Padding(
              padding: const EdgeInsets.fromLTRB(0.0, 0.0, 16.0, 0),
              child: Text("/${context
                  .l10n()
                  .flutter_funding_rates}",
                  style: context
                      .h3()
                      .copyWith(color: context
                      .cvColors()
                      .textDisable))),
        ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween),
        Expanded(
          child: _isWaitingLoad
              ? _shimmerWidget()
              : SmartRefresher(
              enablePullUp: true,
              enablePullDown: true,
              onRefresh: _onRefresh,
              onLoading: _onLoading,
              controller: _refreshController,
              child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: _list.isEmpty ? 1 : _list.length,
                  itemBuilder: _itemBuilder)),
        )
      ],
    ),);
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_list.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    Widget? item = MSXFuturesInformationTabPageFeeItem(
      time: _list[index].time,
      hour: _list[index].hour,
      swap: _list[index].swap,
      rate: _list[index].rate,
    );
    return InkWell(
      child: item,
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXFuturesInformationTabPageFeeShimmerWidget());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn());
  }

  /// 数据请求
  void _getData({bool isRefresh = true}) {
    var id = isRefresh ? null : (_list.last as MSXFuturesFeeBean).id;
    MSXFuturesInformationRepository()
        .getFundingRatesList(
        futuresTypeApi: widget.futuresTypeApi,
        symbol: widget.symbol,
        id: id)
        .then((value) {
      _isWaitingLoad = false;
      //处理数据
      var valueList = [];
      var valueBean = value?.items ?? [];
      if (valueBean.isNotEmpty) {
        for (var item in valueBean) {
          late String? time = "";
          time = DateFormat('yyyy-MM-dd  HH:mm:ss').format(
              DateTime.fromMillisecondsSinceEpoch(
                  item?.createdTime?.toInt() ?? 0));
          late String? hour =
              "${(item?.collectionInternal ?? 0) / 3600} ${context
              .l10n()
              .flutter_hour}";

          late String? rate = "";
          if (item?.fundingRate != null && item?.fundingRate
              .toString()
              .isNotNullOrBlank == true) {
            var rateNum = (item?.fundingRate.toString().toDouble() ?? 0) * 100;
            rate = "${rateNum.toStringAsFixed(4)} %";
          } else {
            rate = "0.0000 %";
          }
          late String? swap = "";
          if (symbolInfo != null) {
            swap =
                MSXFuturesDataUtil().getSymbolName(
                    symbol: symbolInfo, context: context);
          }
          MSXFuturesFeeBean bean = MSXFuturesFeeBean(id: item?.id ?? "",
              time: time,
              hour: hour,
              rate: rate,
              swap: swap ?? "");
          valueList.add(bean);
        }
      }

      if (value?.hasPrev == false) {
        _refreshController.refreshCompleted(
            resetFooterState: value?.hasNext == true);
        setState(() {
          _list = valueList;
        });
      } else {
        setState(() {
          _list.addAll(valueList);
        });
        if (value?.hasNext == false) {
          _refreshController.loadNoData();
          _refreshController.refreshCompleted();
        } else {
          _refreshController.loadComplete();
          _refreshController.refreshCompleted();
        }
      }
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

  /// 加载更多
  void _onLoading() {
    _getData(isRefresh: false);
  }
}

class MSXFuturesInformationTabPageFeeItem extends StatelessWidget {
  const MSXFuturesInformationTabPageFeeItem({
    super.key,
    this.time,
    this.hour,
    this.swap,
    this.rate,
  });

  final String? time;
  final String? hour;
  final String? swap;
  final String? rate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 16,
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Text(time ?? "",
                style: context
                    .h3()
                    .copyWith(color: context
                    .cvColors()
                    .textDisable)),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(hour ?? "",
                style: context
                    .h3()
                    .copyWith(color: context
                    .cvColors()
                    .textDisable)),
          )
        ]),
        const SizedBox(
          height: 9,
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Text(swap ?? "",
                style: context
                    .h3()
                    .copyWith(color: context
                    .cvColors()
                    .textFirst)),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(rate ?? "",
                style: context
                    .h3()
                    .copyWith(color: context
                    .cvColors()
                    .textFirst)),
          )
        ]),
        const SizedBox(
          height: 16,
        ),
        Container(
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        width: 1,
                        color: context
                            .cvColors()
                            .inputBackground,
                        style: BorderStyle.solid)))
        )
      ],
    );
  }
}

class MSXFuturesInformationTabPageFeeShimmerWidget extends StatelessWidget {
  const MSXFuturesInformationTabPageFeeShimmerWidget({super.key});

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
