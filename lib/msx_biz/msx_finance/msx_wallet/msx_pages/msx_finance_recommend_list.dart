
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_po_s_staking_cell.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_wallet/msx_widgets/msx_finance_recommend_cell.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_app_recommend_model.dart';

class MSXJCFinanceRecommendList extends StatefulWidget {
  const MSXJCFinanceRecommendList({
    super.key,
    required this.currencyId,
  });

  final int currencyId;

  @override
  State<MSXJCFinanceRecommendList> createState() => MSX_JCFinanceRecommendListState();
}

class MSX_JCFinanceRecommendListState extends State<MSXJCFinanceRecommendList> {

  //
  final _refreshController = RefreshController(initialRefresh: false);
  //
  final _searchController = TextEditingController();
  //
  final _controller = ScrollController(keepScrollOffset: false);
  //
  final _repository = MSXFinanceRepository();
  // 等待加载数据
  late bool _isWaitingLoad = true;
  // 数据源数组
  final List<MSXJCAppRecommendItem> _dataArray = [];
  // 币种的配置信息
  late List<MSXCurrencyConfig?> _coinConfig = [];

  @override
  void initState() {
    super.initState();
    _spotCoinList();
    _refreshData();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    _refreshController.dispose();
    _searchController.dispose();
    _controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().recommend,
        ),
        body: MSXKeepAliveWrapper(
          child: _isWaitingLoad ? _shimmerWidget() : Stack(
            children: [
              SmartRefresher(
                  enablePullUp: false,
                  enablePullDown: true,
                  onRefresh: () {
                    _refreshData();
                  },
                  controller: _refreshController,
                  child: ListView.builder(
                      padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
                      controller: _controller,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _dataArray.length,
                      itemBuilder: _itemBuilder
                  )
              ),
              MSXJCBackToTopWidget(controller: _controller,),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_dataArray.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    final model = _dataArray[index];
    final coinItem = _coinConfig.firstWhereOrNull((element) => element?.currency?.toLowerCase() == model.currency?.toLowerCase());
    return MSXJCFinanceRecommendCell(
      model: model,
      coinItem: coinItem,
      initiallyExpanded: model.currencyId == widget.currencyId,
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXJCPoSStakingCellShimmer());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn()
    );
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  // 推荐列表
  Future<void> _refreshData() async {
    _spotCoinList();
    _repository.getProductAppRecommendPath(currencyId: widget.currencyId).then((value) {
      if (value != null) {
        _dataArray.clear();
        if (value.recommends!.isNotEmpty) {
          _dataArray.addAll(value.recommends ?? []);
        }
        if (value.others!.isNotEmpty) {
          _dataArray.addAll(value.others ?? []);
        }
      }
      setState(() {
        _isWaitingLoad = false;
      });
      _finishLoad();
    }).onError((error, stackTrace) {
      setState(() {
        _isWaitingLoad = false;
      });
      _finishLoad();
    });
  }

  /// 获取币种的配置列表
  void _spotCoinList() {
    MSXWalletRepository().getSpotCoinList(null).then((value) {
      if (value != null && value.isNotEmpty) {
        setState(() {
          _coinConfig = value;
        });
      }
    });
  }


}









