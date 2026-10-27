import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_tools/msx_futures_cache_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_home_futures/msx_futures_drawer_list_widget.dart';

class MSXJCFuturesDrawerQuotaWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesDrawerQuotaWidget({
    super.key,
    required this.symbolList,
    required this.coinType,
    this.canScroll = true,
    this.clickSymbolCallback,
  });

  ///
  final List<MSXFuturesSymbolModel> symbolList;

  ///是否可左右滚动
  final bool canScroll;

  ///
  final ValueChanged<MSXFuturesSymbolModel>? clickSymbolCallback;

  //
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXJCFuturesDrawerQuotaWidgetState();
}

class MSXJCFuturesDrawerQuotaWidgetState
    extends ConsumerState<MSXJCFuturesDrawerQuotaWidget>
    with TickerProviderStateMixin {
  ///
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  ///
  TabController? _tabController;

  /// 标题
  List<Widget> _tabBarPages = [];

  ///
  final List<MSXQuotaItemModel> _tabBeanList = [];

  /// 存放symbolList里面的plateId的
  final List<String> _plateIdList = [];

  /// 存放显示的plateId的
  final List<MSXPlateConfig> _plateIds = [];

  /// 请求下来的原始数据
  List<MSXPlateConfig> _plateList = [];
  //
  final _cacheManager = MSXJCFuturesCacheManager();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 0, vsync: this);
    _initData();
    _requestPlateList();
  }

  void _initData() {
    _plateIdList.clear();
    for (var element in widget.symbolList) {
      for (var plateId in element.plates) {
        if (!_plateIdList.contains(plateId.toString())) {
          _plateIdList.add(plateId.toString());
        }
      }
    }
    _plateIds.clear();
    for (var plateId in _plateList) {
      if (_plateIdList.contains(plateId.id)) {
        _plateIds.add(plateId);
      }
    }
    int newLength = _plateIds.length + 1;
    _tabController = TabController(length: newLength, vsync: this);
    if (_tabController!.index >= newLength) {
      _tabController!.animateTo(0);
    }
    // 从缓存里面拿
    _cacheManager.getPlateList(isUBased: _coinType.isUBased).then((value) {
      _plateList = value ?? [];
      _updateTabBarPages();
    });
  }

  @override
  void dispose() {
    super.dispose();
    _tabController?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _tabBeanList.clear();
    _tabBeanList
        .add(MSXQuotaItemModel(name: context.l10n().futures_drawer_all, id: "-1"));
    for (var element in _plateIds) {
      if (element.plate != null) {
        _tabBeanList.add(MSXQuotaItemModel(name: element.plate, id: element.id));
      }
    }
    return _getRoundRectangle(context);
  }

  /// 列表
  Widget _getRoundRectangle(BuildContext context) {
    return DefaultTabController(
        length: _tabBeanList.length,
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 7, left: 20, bottom: 7),
              width: MediaQuery.of(context).size.width,
              child: TabBar(
                dividerHeight: 0,
                tabAlignment: TabAlignment.start,
                padding: const EdgeInsets.only(right: 16),
                controller: _tabController,
                isScrollable: true,
                labelColor: context.cvColors().textFirst,
                unselectedLabelColor: context.cvColors().textDisable,
                labelPadding: const EdgeInsets.fromLTRB(0, 0, 6, 0),
                labelStyle: context.font11().copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: context.cvColors().bgSecond,
                ),
                unselectedLabelStyle: context.font11().copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                tabs: _tabBeanList
                    .map((item) => Tab(
                          height: 22,
                          child: Padding(
                            /// left, top, right, and bottom.
                            padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
                            child: Text(
                              item.name ?? '',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
            const MSXCommonDividerLine(),
            //
            Expanded(
                child: PageViewLifecycleWrapper(
              child: TabBarView(
                physics: widget.canScroll
                    ? null
                    : const NeverScrollableScrollPhysics(),
                controller: _tabController,
                children: _tabBarPages,
              ),
            )),
          ],
        ));
  }

  /// ---------- 数据相关 ----------
  void _requestPlateList() {
    MSXFuturesRepository(type: _coinType).plateList().then((value) {
      if (value != null) {
        // 保存缓存
        _cacheManager.savePlateList(isUBased: _coinType.isUBased, list: value);
        _plateList = value;
        _updateTabBarPages();
      }
    });
  }

  void _updateTabBarPages() {
    _plateIds.clear();
    for (var plateId in _plateList) {
      if (_plateIdList.contains(plateId.id)) {
        _plateIds.add(plateId);
      }
    }
    int newLength = _plateIds.length + 1;
    _tabController = TabController(length: newLength, vsync: this);
    if (_tabController!.index >= newLength) {
      _tabController!.animateTo(0);
    }
    _tabBeanList.clear();
    _tabBeanList
        .add(MSXQuotaItemModel(name: context.l10n().futures_drawer_all, id: "-1"));
    for (var element in _plateIds) {
      if (element.plate != null) {
        _tabBeanList.add(MSXQuotaItemModel(name: element.plate, id: element.id));
      }
    }
    final thisPages = List.generate(
        _tabBeanList.length,
        (index) => MSXJCFuturesDrawerListWidget(
              coinType: _coinType,
              symbolList: getSymbolListWithPlateId(index),
              index: index,
              clickSymbolCallback: widget.clickSymbolCallback,
            ));
    setState(() {
      _tabBarPages = thisPages;
    });
  }

  ///
  List<MSXFuturesSymbolModel> getSymbolListWithPlateId(index) {
    MSXQuotaItemModel itemBean = _tabBeanList[index];
    String plateId = itemBean.id ?? "0";
    if (plateId.toInt() <= 0) {
      return widget.symbolList;
    }

    List<MSXFuturesSymbolModel> plateSymbolList = [];
    if (widget.symbolList.isEmpty) {
      return plateSymbolList;
    }

    for (MSXFuturesSymbolModel model in widget.symbolList) {
      if (model.plates.contains(plateId.toInt())) {
        plateSymbolList.add(model);
      }
    }

    return plateSymbolList;
  }
}
