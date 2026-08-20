import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_currency_select_popup.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_finance_order_child_page.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_order_item_widget.dart';

class MSXLaunchpadOrderListPage extends StatefulWidget {
  const MSXLaunchpadOrderListPage({super.key, this.type});

  final MSXLaunchpadProductType? type;

  @override
  State<MSXLaunchpadOrderListPage> createState() => MSX_LaunchpadOrderListPageState();
}

class MSX_LaunchpadOrderListPageState extends State<MSXLaunchpadOrderListPage>
    with LifecycleAware, LifecycleMixin {
  final _refreshController = RefreshController(initialRefresh: false);

  List<MSXIeoRecordItemModel>? _data;

  // 币种
  String? _currency;

  // 类型
  MSXLaunchpadProductType? _type;

  // 日期
  late DateTime _startTime, _endTime;

  int _pageIndex = 1;

  // 筛选标题
  List<String> _filterTitles = [];

  @override
  void initState() {
    super.initState();
    final last30 = getSubtractDay(30);
    _startTime = last30.first;
    _endTime = last30.second;
    _type = widget.type;
    _refreshController.loadNoData();
    _onRefresh();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_filterTitles.isEmpty) {
      _filterTitles = [
        context.l10n().wallets_coin,
        context.l10n().type,
        context.l10n().last_month,
      ];
    }

    final data = _data;
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().launchpad_order),
      body: Column(
        children: [
          MSXFilterView(
            itemsText: _filterTitles,
            itemTaped: (index) {
              switch (index) {
                case 0: // 币种
                  _showCurrencyFilterSheet();
                  break;
                case 1: // 类型
                  _showTypeFilterSheet();
                  break;
                case 2: // 日期
                  _showDateFilterSheet();
                  break;
                default:
                  break;
              }
            },
          ),
          Expanded(
            child: SmartRefresher(
              controller: _refreshController,
              enablePullUp: true,
              onRefresh: _onRefresh,
              onLoading: _onLoading,
              child: ListView.builder(
                  itemCount: data != null
                      ? data.isEmpty
                          ? 1
                          : data.length
                      : 5,
                  itemBuilder: _itemBuilder),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    final data = _data;
    if (data == null) {
      return const MSXLaunchpadOrderItemShimmerWidget();
    } else if (data.isEmpty) {
      return const MSXEmptyDataWidget();
    } else {
      final model = data[index];
      return MSXLaunchpadOrderItemWidget(
        model: MSXLaunchpadOrderItemWidgetModel.fromModel(model),
      );
    }
  }

  /// 刷新
  void _onRefresh() {
    _pageIndex = 1;
    _getData();
  }

  /// 加载更多
  void _onLoading() {
    _pageIndex++;
    _getData(isRefresh: false);
  }

  /// 数据请求
  void _getData({bool isRefresh = true}) {
    MSXStarterRepository()
        .getIeoRecordList(
      currencyId: tryParseToInt(_currency),
      startTime: _startTime.millisecondsSinceEpoch,
      endTime: _endTime.millisecondsSinceEpoch,
      pageIndex: _pageIndex,
      pageSize: 10,
      productType: _type?.value,
    )
        .then((value) {
      if (value?.hasPrev == false) {
        _refreshController.refreshCompleted(
            resetFooterState: value?.hasNext == true);
        setState(() {
          _data = value?.items;
        });
      } else {
        if (value?.hasNext == false) {
          _refreshController.loadNoData();
        } else {
          _refreshController.loadComplete();
        }
        setState(() {
          _data?.addAll(value?.items ?? []);
        });
      }
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
      setState(() {
        _data ??= [];
      });
    });
  }

  /// 币种筛选
  void _showCurrencyFilterSheet() {
    var coins = MSXCurrencyConfigRepository()
            .getAllCurrencyConfig()
            ?.filter((element) => element.id != null)
            .map((e) => Pair(e.displayName ?? "", e.id?.toString()))
            .toList() ??
        [];
    coins.insert(0, Pair(context.l10n().all_coin, null));
    final content = MSXCurrencyListViewWithSearchView(
      currencyList: coins,
      defaultSelectedCurrencyId: _currency,
      onItemTaped: (item) {
        context.popHybrid();
        _currency = item.second;
        _onRefresh();
        setState(() {
          _filterTitles[0] =
              item.second == null ? context.l10n().wallets_coin : item.first;
        });
      },
    );
    showJCModalBottomSheet(
        context, '', content, MediaQuery.of(context).size.height / 3 * 2);
  }

  // 类型筛选
  void _showTypeFilterSheet() {
    List<String> itemStrings = [];
    List<MSXLaunchpadProductType> filterOrderItemTypes = [
      MSXLaunchpadProductType.discount,
      MSXLaunchpadProductType.airDrop,
      MSXLaunchpadProductType.overFund,
    ];
    itemStrings = filterOrderItemTypes.map((e) => e.name(context)).toList();
    itemStrings.insert(0, context.l10n().all_type);
    showActionChooseBottomSheet(
      context,
      actions: itemStrings,
      defaultSelectedItem: _type?.name(context) ?? context.l10n().all_type,
      itemClicked: (index) {
        switch (index) {
          case 1:
            _type = MSXLaunchpadProductType.discount;
            break;
          case 2:
            _type = MSXLaunchpadProductType.airDrop;
            break;
          case 3:
            _type = MSXLaunchpadProductType.overFund;
            break;
          default:
            _type = null;
            break;
        }
        _onRefresh();
        setState(() {
          _filterTitles[1] = itemStrings[index];
        });
      },
    );
  }

  // 日期筛选
  void _showDateFilterSheet() {
    final content = MSXDateTimeFilterView(
      defaultDateRange: Pair(_startTime, _endTime),
      padding: EdgeInsets.zero,
      onDatePicked: (t) {
        context.popHybrid();
        _startTime = t.startDate;
        _endTime = t.endDate;
        _onRefresh();

        var dateFilterText = '';
        if (t.isLast7) {
          dateFilterText = context.l10n().last_seven_day;
        } else if (t.isLast30) {
          dateFilterText = context.l10n().last_month;
        } else if (t.isLast90) {
          dateFilterText = context.l10n().last_three_month;
        } else {
          final dft = DateFormat('MM-dd');
          dateFilterText =
              '${dft.format(t.startDate)};${dft.format(t.endDate)}';
        }
        setState(() {
          _filterTitles[2] = dateFilterText;
        });
      },
    );
    showJCModalBottomSheet2(context,
        title: context.l10n().date_filter, contentWidget: content);
  }
}
