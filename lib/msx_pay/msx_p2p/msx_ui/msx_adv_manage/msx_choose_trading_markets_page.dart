import 'package:dartx/dartx.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/generated/jc_assets.dart';

import '../../../../msx_common/msx_textfield_widget.dart';

class MSXChooseTradingMarketsPage extends StatefulWidget {
  const MSXChooseTradingMarketsPage({
    super.key,
  });

  @override
  State<MSXChooseTradingMarketsPage> createState() =>
      MSXChooseTradingMarketsPageState();
}

class MSXChooseTradingMarketsPageState extends State<MSXChooseTradingMarketsPage> {
  List<MSXP2pMarketConfigModel> dataList = [];
  List<MSXP2pMarketConfigModel> searchList = [];
  List<MSXP2pMarketConfigModel> showList = [];
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  String searchText = '';

  @override
  void initState() {
    super.initState();
    _getAllP2PMarkets();
    _refreshController.loadNoData();
  }

  void _getAllP2PMarkets() async {
    //获取所有OTC市场,有下拉刷新，从接口取最新数据
    MSXP2pMarketConfigRepository().getP2pMarketConfigFromApi().then((configValue) {
      //获取用户国家法币列表
      MSXP2pRepository().getUserCurrencyList().then((userCurrencyValue) {
        var matchingItems = configValue.where((item1) {
          return (userCurrencyValue?.any((item2) =>
                      item2.enName?.toLowerCase() ==
                      item1.currency?.toLowerCase()) ??
                  false) &&
              (item1.merchantEnabled == true);
        }).toList();

        setState(() {
          dataList = matchingItems;
          showList = dataList;
        });
        if (showList.isEmpty) {
          _refreshController.loadNoData();
          _refreshController.refreshCompleted();
        } else {
          _refreshController.loadComplete();
          _refreshController.refreshCompleted();
        }
      });
    });
  }

  /// 搜索更新
  void _updateSearchText(String text) {
    setState(() {
      searchText = text;
    });
    if (text.isNullOrBlank) {
      setState(() {
        showList = dataList;
      });
      return;
    }
    searchList = dataList.filter((element) {
      return element.market?.toLowerCase().contains(text.toLowerCase()) ??
          false;
    }).toList();
    setState(() {
      showList = searchList;
    });
    if (showList.isEmpty) {
      _refreshController.loadNoData();
      _refreshController.refreshCompleted();
    } else {
      _refreshController.loadComplete();
      _refreshController.refreshCompleted();
    }
  }

  void _onRefresh() {
    searchText.isNullOrBlank == true
        ? _getAllP2PMarkets()
        : _updateSearchText(searchText);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().otc_select_market),
        body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const SizedBox(height: 5),
                MSXTextFieldWidget(
                  height: 40,
                  borderRadius: BorderRadius.circular(5),
                  hintText: context.l10n().jc_search,
                  prefixIcon: Container(
                    margin: const EdgeInsets.only(right: 8),
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsIconSearch),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textThird,
                        BlendMode.srcATop,
                      ),
                    ),
                  ),
                  onChanged: _updateSearchText,
                ),
                Expanded(
                  child: SmartRefresher(
                    controller: _refreshController,
                    enablePullUp: false,
                    enablePullDown: true,
                    onRefresh: _onRefresh,
                    child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: showList.length,
                            itemBuilder: _itemBuilder),
                  ),
                ),
              ],
            )));
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (showList.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    return InkWell(
      onTap: (){
        context.popHybrid(showList[index]);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 15),
          Text(showList[index].market?.toUpperCase().replaceAll("_", "/") ?? "",
              style: context.h2()),
          const SizedBox(height: 15),
          Container(
            height: 1,
            color: context
                .cvColors()
                .inputBackground, // Replace with your desired color
          )
        ],
      ),
    );
  }
}
