import 'package:msx/msx_biz/msx_finance/msx_finance_provider.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_empty_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_extension/msx_shark_fin_product_extension.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_coin_item_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_coin_item_widget_new.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_search_filter_tool.dart';

class MSXFinanceCoinListWidget extends ConsumerStatefulWidget {
  const MSXFinanceCoinListWidget({
    super.key,
    this.isLoading,
    this.expandedChild,
    required this.listData,
    required this.onTapIndex,
  });
  // 选中item展开的widget
  final bool? isLoading;
  final Widget? expandedChild;
  final List<MSXFinanceProductGroup> listData;
  final Function(int) onTapIndex;
  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FinanceCoinListWidgetState();
}

class MSX_FinanceCoinListWidgetState extends ConsumerState<MSXFinanceCoinListWidget> {
  int? _isSelectedIndex;

  List<MSXCurrencyConfig?> _coinConfigList = [];
  final double _itemHeight = 56;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    _coinConfigList = ref.watch(coinConfigListProvider);
    if (widget.isLoading == true) {
      return _loadingList();
    }
    if (MSXFinanceSearchFilterTool.isEmptyGroup(groupList: widget.listData)) {
      return _emptyWidget();
    }
    return widget.listData.isEmpty ? _emptyWidget() : _body();
  }

  Widget _emptyWidget() {
    return SliverToBoxAdapter(
      child: MSXFinanceEmptyWidget(
        prompt: context.l10n().finance_no_find_product,
      ),
    );
  }

  // 加载中列表
  Widget _loadingList() {
    final count = (MSXJCScreenUtil.get().screenHeight -
            MSXJCScreenUtil.get().appBarHeight -
            54) /
        _itemHeight;
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) {
          // 构建ListView中的每个子项
          return MSXFinanceCoinItemShimmer(height: _itemHeight);
        },
        childCount: count.toInt(),
      ),
    );
  }

  Widget _body() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) {
          if (index == widget.listData.length) {
            return Container(
              padding: const EdgeInsets.fromLTRB(0, 26, 0, 26),
              alignment: Alignment.center,
              child: Text(
                context.l10n().showed_all_coin,
                style: context
                    .h3()
                    .copyWith(color: context.cvColors().textDisable),
              ),
            );
          }
          // 构建ListView中的每个子项
          return _itemWidget(index);
        },
        childCount: widget.listData.length + 1,
      ),
    );
    // return ListView.builder(
    //   itemCount: widget.listData.length,
    //   //列表项构造器
    //   itemBuilder: (BuildContext context, int index) {
    //     return _itemWidget(index);
    //   },
    // );
  }

  Widget _itemWidget(int index) {
    final subList = widget.expandedChild ?? Container();

    final group = widget.listData[index];
    MSXFinanceProductGroup m = group;
    if (m.isNoProduct) {
      return Container();
    }
    // 币种
    final coin = m.groupTag;
    // 获取第一个产品
    // MSXFinancialProduct? product;
    // for (var element in m.productCollections) {
    //   if (product != null) break;
    //   for (var e in element.financialProducts) {
    //     if (product != null) break;
    //     product = e;
    //   }
    // }

    // 所有参考年化
    List<MSXApyList> apyList = [];
    for (var element in m.productCollections) {
      for (var item in element.financialProducts) {
        item.apyList?.forEach((e) {
          apyList.add(e);
        });
        if (item.type == MSXJCFinanceProductType.SHARK_FIN && item.maxApy > 0) {
          final apy = MSXApyList(level: 0, annualized: item.maxApy);
          apyList.add(apy);
        }
      }
    }
    apyList
        .sort((a, b) => a.annualized.decimal.compareTo(b.annualized.decimal));
    final maxYearRate = (apyList.lastOrNull?.annualized ?? 0).decimal.scaleString(digits: 2);
    String yearRateText = "$maxYearRate%";
    if (apyList.length > 1) {
      final minYearRate = (apyList.firstOrNull?.annualized ?? 0).decimal.scaleString(digits: 2);
      yearRateText = "$minYearRate%-$maxYearRate%";
    }
    if (yearRateText == '0.00%') {
      yearRateText = "";
    }

    final currency = coin.toLowerCase();
    final logoUrl = _coinConfigList
        .firstWhereOrNull((element) => element?.currency == currency)
        ?.logo;

    return Column(
      children: [
        // MSXFinanceCoinItemWidget(
          MSXFinanceCoinItemWidgetNew(
          height: _itemHeight,
          index: index,
          iconPath: logoUrl,
          title: coin.toUpperCase(),
          value: yearRateText,
          isSelected: _isSelectedIndex == index,
          showArrow: widget.expandedChild != null,
          onTap: (p0) {
            final newIndex = p0 == _isSelectedIndex ? null : p0;
            setState(() {
              _isSelectedIndex = newIndex;
            });
            widget.onTapIndex(p0);
          },
        ),
        _isSelectedIndex == index ? subList : Container(),
      ],
    );
  }
}
