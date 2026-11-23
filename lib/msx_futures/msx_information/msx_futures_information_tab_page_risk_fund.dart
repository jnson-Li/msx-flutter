import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_risk_fund.dart';

class MSXFuturesInformationTabPageRiskFund extends StatefulWidget {
  final bool showSelect;
  final String symbol;
  final String futuresTypeApi;
  const MSXFuturesInformationTabPageRiskFund(
      {super.key,
      required this.showSelect,
      required this.symbol,
      required this.futuresTypeApi});

  @override
  State<MSXFuturesInformationTabPageRiskFund> createState() =>
      MSX_FuturesInformationTabPageRiskFundState();
}

class MSX_FuturesInformationTabPageRiskFundState
    extends State<MSXFuturesInformationTabPageRiskFund> {
  late List _riskFundEntries = [];

  /// 等待加载数据
  bool _isWaitingLoad = true;

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  @override
  void initState() {
    super.initState();
    _loadRiskFundEntries();
    _refreshController.loadNoData();
  }

  @override
  Widget build(BuildContext context) {
    return MSXKeepAliveWrapper(
      child: Column(
        children: [
          [
            Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 10.0, 0, 0),
                child: Text(context.l10n().time,
                    style: context
                        .h3()
                        .copyWith(color: context.cvColors().textDisable))),
            Padding(
                padding: const EdgeInsets.fromLTRB(0.0, 10.0, 16.0, 0),
                child: Text(context.l10n().flutter_risk_protection_fund_balance,
                    style: context
                        .h3()
                        .copyWith(color: context.cvColors().textDisable))),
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
                        itemCount: _riskFundEntries.isEmpty ? 1 : _riskFundEntries.length,
                        itemBuilder: _itemBuilder)),
          )
        ],
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_riskFundEntries.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    Widget? item = MSXFuturesInformationTabPageRiskFundItem(
        date: _riskFundEntries[index].date,
        time: _riskFundEntries[index].time,
        amount: _riskFundEntries[index].amount,
        unit: _riskFundEntries[index].unit);
    return InkWell(
      child: item,
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXFuturesInformationTabPageRiskFundShimmerWidget());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn());
  }

  /// 数据请求
  void _loadRiskFundEntries({bool isRefresh = true}) {
    var id = isRefresh ? null : (_riskFundEntries.last as MSXRiskFundBean).id;
    MSXFuturesInformationRepository()
        .getRiskFundList(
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
          String date = "";
          date = DateFormat('yyyy-MM-dd').format(
              DateTime.fromMillisecondsSinceEpoch(
                  item?.createdTime?.toInt() ?? 0));
          String time = "";
          time = DateFormat('HH:mm:ss').format(
              DateTime.fromMillisecondsSinceEpoch(
                  item?.createdTime?.toInt() ?? 0));
          String amount = item?.amount ?? "";
          String unit = item?.coin?.toUpperCase() ?? "";
          MSXRiskFundBean bean = MSXRiskFundBean(
              id: item?.id ?? "",
              date: date,
              time: time,
              amount: amount,
              unit: unit);
          valueList.add(bean);
        }
      }
      if (value?.hasPrev == false) {
        _refreshController.refreshCompleted(
            resetFooterState: value?.hasNext == true);
        setState(() {
          _riskFundEntries = valueList;
        });
      } else {
        setState(() {
          _riskFundEntries.addAll(valueList);
        });
        if (value?.hasNext == false) {
          _refreshController.loadNoData();
        } else {
          _refreshController.loadComplete();
        }
      }
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
      setState(() {
        _isWaitingLoad = false;
      });
    });
  }

  /// 刷新
  void _onRefresh() {
    _loadRiskFundEntries();
  }

  /// 加载更多
  void _onLoading() {
    _loadRiskFundEntries(isRefresh: false);
  }
}

class MSXFuturesInformationTabPageRiskFundItem extends StatelessWidget {
  const MSXFuturesInformationTabPageRiskFundItem({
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
                      .copyWith(color: context.cvColors().textFirst)),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(amount,
                  style: context
                      .h3()
                      .copyWith(color: context.cvColors().textFirst)),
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
                      .copyWith(color: context.cvColors().textDisable)),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(unit,
                  style: context
                      .h3()
                      .copyWith(color: context.cvColors().textDisable)),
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
                      color: context.cvColors().inputBackground,
                      style: BorderStyle.solid)))),
    );
  }
}

class MSXFuturesInformationTabPageRiskFundShimmerWidget extends StatelessWidget {
  const MSXFuturesInformationTabPageRiskFundShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return [
      [
        Container(width: 80, height: 12, color: context.cvColors().white)
            .intoShimmer(context),
        const SizedBox(height: 8),
        Container(width: 120, height: 12, color: context.cvColors().white)
            .intoShimmer(context)
      ].intoColumn(crossAxisAlignment: CrossAxisAlignment.start),
      [
        Container(width: 80, height: 12, color: context.cvColors().white)
            .intoShimmer(context),
        const SizedBox(height: 8),
        Container(width: 120, height: 12, color: context.cvColors().white)
            .intoShimmer(context)
      ].intoColumn(crossAxisAlignment: CrossAxisAlignment.end),
    ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween).intoContainer(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    width: 1,
                    color: context.cvColors().inputBackground,
                    style: BorderStyle.solid))));
  }
}
