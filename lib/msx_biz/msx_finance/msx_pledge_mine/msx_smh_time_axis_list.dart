
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_smh_era_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_smh_time_axis_widget.dart';

class MSXJCSmhTimeAxisListPage extends StatefulWidget {
  const MSXJCSmhTimeAxisListPage({
    super.key,
  });

  @override
  State<MSXJCSmhTimeAxisListPage> createState() => MSX_JCSmhTimeAxisListPageState();
}

class MSX_JCSmhTimeAxisListPageState extends State<MSXJCSmhTimeAxisListPage> {

  //
  final _refreshController = RefreshController(initialRefresh: false);
  // 返回顶部
  final _scrollController = ScrollController(keepScrollOffset: false);
  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');
  //
  final List<MSXJCSMHTimeAxisModel> _timeAxisItems = [];
  //
  late MSXJCSMHEraModel? _lastEraModel;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _refreshData(isRefresh: true);
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    _refreshController.dispose();
    _scrollController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().time_axis,
      ),
      body: _getBody(),
    );
  }

  Widget _getBody() {
    return Stack(
      children: [
        SmartRefresher(
          enablePullUp: true,
          enablePullDown: true,
          onRefresh: () {
            _refreshData(isRefresh: true);
          },
          onLoading: () {
            _refreshData(isRefresh: false);
          },
          controller: _refreshController,
          child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              controller: _scrollController,
              itemCount: _timeAxisItems.length,
              itemBuilder: _itemBuilder
          ),
        ),
        MSXJCBackToTopWidget(controller: _scrollController,),
      ],
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_timeAxisItems.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    MSXJCSMHTimeAxisModel model = _timeAxisItems[index];
    return MSXJCSMHTimeAxisCell(
      model: model,
      isLast: index ==_timeAxisItems.length - 1,
      padding: 16,
    );
  }

  void _analysisEraModels({
    required List<MSXJCSMHEraModel> eraModels
  }) {
    int utcNow = DateTime.now().toUtc().millisecondsSinceEpoch;
    for (var element in eraModels) {
      if (element.index == 0) {
        _timeAxisItems.add(
          MSXJCSMHTimeAxisModel(
            firstTitle: context.l10n().era_start.format(["${element.index}"]),
            secondTitle: context.l10n().era_buy_start.format(["${element.index + 1}"]),
            time: _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(element.startTime, isUtc: true).toLocal()),
            isSelected: utcNow >= element.startTime,
          ),
        );
      } else {
        _timeAxisItems.add(
          MSXJCSMHTimeAxisModel(
            firstTitle: context.l10n().era_end.format(["${element.index - 1}"]),
            secondTitle: context.l10n().era_start.format(["${element.index}"]),
            time: _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(element.startTime, isUtc: true).toLocal()),
            isSelected: utcNow >= element.startTime,
          ),
        );
      }
      _timeAxisItems.add(
        MSXJCSMHTimeAxisModel(
          firstTitle: context.l10n().era_buy_end.format(["${element.index + 1}"]),
          secondTitle: context.l10n().era_buy_start.format(["${element.index + 2}"]),
          time: _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(element.nextBuyEndTime ?? 0, isUtc: true).toLocal()),
          isSelected: utcNow >= (element.nextBuyEndTime ?? 0),
        ),
      );
    }
    setState(() {});
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  Future<void> _refreshData({
    required bool isRefresh
  }) async {
    if (isRefresh) {
      _timeAxisItems.clear();
      _lastEraModel = null;
    }
    MSXJCPledgeMineMath.getSMHEraModels(eraModel: _lastEraModel).then((value) {
      _finishLoad();
      _analysisEraModels(eraModels: value);
      _lastEraModel = value.last;
    });
  }

}
