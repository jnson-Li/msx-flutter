import 'package:auto_size_text/auto_size_text.dart';
import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_map_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_widget/msx_upcoming_countdown_widget.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_apis/firebase/firebase_analytics.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/generated/jc_assets.dart';

typedef SymbolCallback = void Function(
    String symbol, bool isFutures, String price);

class MSXHomeListWidgetModel {
  /// 市场
  String? symbol;

  /// 币种图标
  String? logo;

  /// 卖方币
  String? baseCurrency;

  /// 买方币
  String? quoteCurrency;

  /// 价格
  String? price;

  /// 涨跌幅
  String? rate;

  /// 杠杆倍数
  int? leverage;

  /// 上线日期
  int? openDate;

  /// 是否即将上线
  bool? isUpcoming;

  /// 即将上线时间
  int? upcomingDate;

  /// 是否集合竞价
  bool? isListing;

  /// 集合竞价开始时间
  int? listingStartTime;

  /// 集合竞价结束时间
  int? listingEndTime;

  /// etf 倍数
  int? etfLeverage;

  /// 价格精度
  int? pricePrecision;

  /// LONG 看多 SHORT 看空
  MSXLongShortDirection? etfDirection;

  MSXHomeListWidgetModel({
    this.symbol,
    this.logo,
    this.baseCurrency,
    this.quoteCurrency,
    this.price,
    this.rate,
    this.leverage,
    this.openDate,
    this.isUpcoming,
    this.upcomingDate,
    this.isListing,
    this.listingStartTime,
    this.listingEndTime,
    this.etfLeverage,
    this.etfDirection,
    this.pricePrecision,
  });
}

enum MSXHomeListSymbolType {
  // 现货
  spot,
  // etf
  etf;

  String title(BuildContext context) {
    switch (this) {
      case MSXHomeListSymbolType.spot:
        return context.l10n().flutter_spot;
      case MSXHomeListSymbolType.etf:
        return 'ETF';
    }
  }
}

class MSXHomeListWidget extends StatefulWidget {
  const MSXHomeListWidget({
    super.key,
    this.hotSymbols,
    this.newSymbols,
    this.increaseSymbols,
    this.decreaseSymbols,
    this.contractSymbols,
    this.onSymbol,
    this.onShowMore,
    this.defaultIndex,
    this.increaseType,
    this.decreaseType,
    this.onRefresh,
  });

  /// 热门榜
  final List<MSXHomeListWidgetModel>? hotSymbols;

  /// 新币榜
  final List<MSXHomeListWidgetModel>? newSymbols;

  /// 涨幅榜
  final List<MSXHomeListWidgetModel>? increaseSymbols;

  /// 跌幅榜
  final List<MSXHomeListWidgetModel>? decreaseSymbols;

  /// 热门合约榜
  final List<MSXHomeListWidgetModel>? contractSymbols;

  final SymbolCallback? onSymbol;

  final ValueChanged<MSXTriple<int, MSXHomeListSymbolType, MSXHomeListSymbolType>>?
      onShowMore;

  /// 默认选中的下标
  final int? defaultIndex;

  /// 涨幅市场类型
  final MSXHomeListSymbolType? increaseType;

  /// 跌幅市场类型
  final MSXHomeListSymbolType? decreaseType;

  /// 刷新数据
  final VoidCallback? onRefresh;

  @override
  State<MSXHomeListWidget> createState() => MSX_HomeListWidgetState();
}

class MSX_HomeListWidgetState extends State<MSXHomeListWidget>
    with SingleTickerProviderStateMixin, LifecycleAware, LifecycleMixin {
  late TabController _tabController;

  int _tabIndex = 0;

  late MSXHomeListSymbolType _decreaseType;
  late MSXHomeListSymbolType _increaseType;

  // 曝光某个列表
  void _logViewItemList({required int index}) {
    switch (index) {
      case 0:
        FirebaseAnalyticsUtil.logViewItemList(
            currency: FireBaseEventEnum.hot.name,
            listName: FireBaseEventEnum.home_hot.name,
            items: _getFirstThreeCurrencyList(widget.hotSymbols));
        break;
      case 1:
        FirebaseAnalyticsUtil.logViewItemList(
            currency: FireBaseEventEnum.newcoins.name,
            listName: FireBaseEventEnum.home_newcoins.name,
            items: _getFirstThreeCurrencyList(widget.newSymbols));
        break;
      case 2:
        FirebaseAnalyticsUtil.logViewItemList(
            currency: FireBaseEventEnum.increaserate.name,
            listName: FireBaseEventEnum.increaserate.name,
            items: _getFirstThreeCurrencyList(widget.increaseSymbols));
        break;
      case 3:
        FirebaseAnalyticsUtil.logViewItemList(
            currency: FireBaseEventEnum.decline.name,
            listName: FireBaseEventEnum.home_decline.name,
            items: _getFirstThreeCurrencyList(widget.decreaseSymbols));
        break;
      default:
        break;
    }
  }

  List<String> _getFirstThreeCurrencyList(List<MSXHomeListWidgetModel>? list) {
    var getList = <String>[];
    if (list != null && list.isNotEmpty) {
      for (var value in list) {
        if (getList.length < 3) {
          getList.add(value.symbol ?? "");
        } else
          return getList;
      }
    }
    return getList;
  }

  // 点击币对
  void _logViewItem({required int index, required String symbol}) {
    switch (index) {
      case 0:
        // FirebaseAnalyticsUtil.logViewItem(currency: symbol, position: FireBaseEventEnum.home_hot.name);
        break;
      case 1:
        // FirebaseAnalyticsUtil.logViewItem(currency: symbol, position: FireBaseEventEnum.home_newcoins.name);
        break;
      case 2:
        // FirebaseAnalyticsUtil.logViewItem(currency: symbol, position: FireBaseEventEnum.increaserate.name);
        break;
      case 3:
        // FirebaseAnalyticsUtil.logViewItem(currency: symbol, position: FireBaseEventEnum.home_decline.name);
        break;
      default:
        break;
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        if (_tabIndex == 1) {
          _getSystemTime();
        }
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
  void initState() {
    super.initState();
    if (widget.defaultIndex != null && widget.defaultIndex! < 5) {
      _tabIndex = widget.defaultIndex!;
    }
    _increaseType = widget.increaseType ?? MSXHomeListSymbolType.spot;
    _decreaseType = widget.decreaseType ?? MSXHomeListSymbolType.spot;

    ///合约暂时去掉
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index == 1) {
        /// 更新系统时间
        _getSystemTime();
      }
    });
    _tabController.index = _tabIndex;
    _logViewItemList(index: _tabIndex);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }



  @override
  Widget build(BuildContext context) {
    List<MSXHomeListWidgetModel>? symbols;
    switch (_tabIndex) {
      case 0:
        symbols = widget.hotSymbols;
        break;
      case 1:
        symbols = widget.newSymbols;
        break;
      case 2:
        symbols = _getSymbolTypeSymbols(
            type: _increaseType, list: widget.increaseSymbols);
        break;
      case 3:
        symbols = _getSymbolTypeSymbols(
            type: _decreaseType, list: widget.decreaseSymbols);
        break;
      case 4:
        symbols = widget.contractSymbols;
        break;
      default:
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          dividerHeight: 0,
          tabAlignment: TabAlignment.start,
          controller: _tabController,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          isScrollable: true,
          indicator: MSXJCCustomIndicator(),
          indicatorWeight: 0,
          // indicatorColor: context.cvColors().main,
          labelPadding: const EdgeInsets.fromLTRB(0, 0, 16, 0),
          unselectedLabelColor: context.cvColors().textSecond,
          labelStyle:
              context.font14().copyWith(fontWeight: MSXFontWeightXT.medium, height: 1),
          unselectedLabelStyle:
              context.font14().copyWith(fontWeight: MSXFontWeightXT.medium, height: 1),
          onTap: (value) {
            setState(() {
              _tabIndex = value;
            });
            _logViewItemList(index: _tabIndex);
          },
          tabs: [
            Tab(
              text: context.l10n().home_hot_coin_list,
              height: 36,
            ),
            Tab(
              text: context.l10n().home_new_coin_list,
              height: 36,
            ),
            Tab(
              text: context.l10n().home_increase_list,
              height: 36,
            ),
            Tab(
              text: context.l10n().home_decrease_list,
              height: 36,
            ),
            Tab(
              text: context.l10n().home_hot_futures_list,
              height: 36,
            ),
          ],
        ),
        SizedBox(height: MSXUIConstants.px_1),
        MSXCommonDividerLine(),
        SizedBox(height: MSXUIConstants.px_8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: _symbolWidgets(context, symbols: symbols,
                onSymbol: (symbol, isFutures, price) {
              widget.onSymbol?.call(symbol, isFutures, price);
              _logViewItem(index: _tabIndex, symbol: symbol);
            }),
          ),
        ),
        Offstage(
          offstage: widget.onShowMore == null,
          child: InkWell(
            onTap: () {
              widget.onShowMore
                  ?.call(MSXTriple(_tabIndex, _increaseType, _decreaseType));
            },
            child: Container(
              padding: EdgeInsets.only(top: 10, bottom: 20),
              alignment: Alignment.center,
              child: Text(
                textAlign: TextAlign.center,
                context.l10n().see_more,
                style: context.font14().copyWith(
                    color: context.cvColors().textSecond),
              ),
            ),
          ),
        )
      ],
    );
  }

  // 获取系统时间
  void _getSystemTime() {
    MSXSpotRepository().time().then((value) {
      eventBus.fire(MSXSystemTimeNotification(
          currentTime: value ?? DateTime.now().millisecondsSinceEpoch));
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  List<Widget> _symbolWidgets(BuildContext context,
      {List<MSXHomeListWidgetModel>? symbols, SymbolCallback? onSymbol}) {
    final titleWidget = _currentTitleWidget(context);
    if (symbols != null) {
      if (symbols.isEmpty) {
        return [titleWidget, const MSXEmptyDataWidget(bottom: 60)];
      } else {
        if (_tabIndex == 1) {
          // 集合竞价
          final listing =
              symbols.filter((element) => element.isListing == true).toList();
          List<Widget> listingWidgets = [];
          if (listing.isNotEmpty) {
            listingWidgets = [
              _titleWidget(context,
                  leftTitle: context.l10n().coming_soon,
                  centerTitle: context.l10n().online_time,
                  rightTitle: context.l10n().home_opening_countdown),
              ...listing.mapIndexed((index, element) {
                return InkWell(
                  onTap: () {
                    onSymbol?.call(element.symbol ?? '', _tabIndex == 4,
                        element.price ?? '--');
                  },
                  child: _listingItemWidget(context, model: element),
                );
              }).toList()
            ];
          }

          // 即将上线
          final upcoming =
              symbols.filter((element) => element.isUpcoming == true && element.isListing != true).toList();
          List<Widget> upcomingWidgets = [];
          if (upcoming.isNotEmpty) {
            upcomingWidgets = [
              _titleWidget(context,
                  leftTitle: context.l10n().coming_soon,
                  centerTitle: context.l10n().online_time,
                  rightTitle: context.l10n().home_opening_countdown),
              ...upcoming.mapIndexed((index, element) {
                return InkWell(
                  onTap: () {
                    onSymbol?.call(element.symbol ?? '', _tabIndex == 4,
                        element.price ?? '--');
                  },
                  child: _upcomingItemWidget(context, model: element),
                );
              }).toList()
            ];
          }

          // 最新上线
          final newest =
              symbols.filter((element) => element.isUpcoming == false && element.isListing != true).toList();
          List<Widget> newestWidgets = [];
          if (newest.isNotEmpty) {
            newestWidgets = [
              _titleWidget(context,
                  leftTitle: context.l10n().on_line_currency,
                  centerTitle: context.l10n().last_price,
                  rightTitle: context.l10n().futures_sliderSortViewChange),
              ...newest.mapIndexed((index, element) {
                return InkWell(
                  onTap: () {
                    onSymbol?.call(element.symbol ?? '', _tabIndex == 4,
                        element.price ?? '--');
                  },
                  child: _newestItemWidget(context, model: element),
                );
              }).toList()
            ];
          }
          return [
            ...listingWidgets,
            ...upcomingWidgets,
            ...newestWidgets,
          ];
        } else {
          final symbolWidgets = symbols.mapIndexed((index, element) {
            return InkWell(
              onTap: () {
                onSymbol?.call(element.symbol ?? '', _tabIndex == 4,
                    element.price ?? '--');
              },
              child: _defaultItemWidget(context, model: element),
            );
          }).toList();
          return [
            titleWidget,
            ...symbolWidgets,
          ];
        }
      }
    } else {
      return [
        titleWidget,
        ...List.generate(10, (index) {
          return _shimmerWidget(context);
        }),
      ];
    }
  }

  /// 从 [list] 获取 [type] 类型数据
  List<MSXHomeListWidgetModel>? _getSymbolTypeSymbols(
      {required MSXHomeListSymbolType type, List<MSXHomeListWidgetModel>? list}) {
    return list?.filter((e) {
      switch (type) {
        case MSXHomeListSymbolType.spot:
          return e.etfLeverage == null && e.etfDirection == null;
        case MSXHomeListSymbolType.etf:
          return e.etfLeverage != null && e.etfDirection != null;
      }
    }).toList();
  }

  /// 当前 title
  Widget _currentTitleWidget(BuildContext context) {
    switch (_tabIndex) {
      case 1:
        return _titleWidget(context,
            leftTitle: context.l10n().on_line_currency,
            centerTitle: context.l10n().last_price,
            rightTitle: context.l10n().futures_sliderSortViewChange);
      case 2:
      case 3:
        return _titleWidget(context,
            leftTitle: context.l10n().symbol,
            centerTitle: context.l10n().last_price,
            rightTitle: context.l10n().futures_sliderSortViewChange);
      case 0:
      case 4:
      default:
        return _titleWidget(context,
            leftTitle: context.l10n().symbol,
            centerTitle: context.l10n().last_price,
            rightTitle: context.l10n().futures_sliderSortViewChange);
    }
  }

  // 普通 item widget
  Widget _defaultItemWidget(BuildContext context,
      {required MSXHomeListWidgetModel model}) {
    return _listDesignWidget(
      context,
      height: 52,
      leftWidget: _symbolNameWidget(context, model: model),
      centerWidget: _priceWidget(context, text: model.price ?? '-'),
      rightWidget: _ratioWidget(context, model: model),
    );
  }

  // 最新上线 item widget
  Widget _newestItemWidget(BuildContext context,
      {required MSXHomeListWidgetModel model}) {
    return _listDesignWidget(
      context,
      height: 52,
      leftWidget: _symbolNameWidget(context, model: model, isShowLogo: false),
      centerWidget: _priceWidget(context, text: model.price ?? '-'),
      rightWidget: _ratioAndTimeWidget(context, model: model),
    );
  }

  /// 标题 widget
  Widget _titleWidget(BuildContext context,
      {required String leftTitle,
        required String centerTitle,
        required String rightTitle}) {
    return _listDesignWidget(
      context,
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      leftWidget: _titleTextWidget(context, text: leftTitle),
      centerWidget: _titleTextWidget(context, text: centerTitle),
      rightWidget: _titleTextWidget(context, text: rightTitle),
    );
  }

  // 集合竞价 item widget
  Widget _listingItemWidget(BuildContext context,
      {required MSXHomeListWidgetModel model}) {
    return _listDesignWidget(
      context,
      height: 52,
      leftWidget: _symbolNameWidget(context, model: model, isShowLogo: false),
      centerWidget: _priceWidget(context,
          text: DateFormat('MM-dd HH:mm').format(
              DateTime.fromMillisecondsSinceEpoch(
                  model.listingStartTime?.toInt() ?? 0))),
      rightWidget: MSXUpcomingCountdownWidget(
        endTime: model.listingEndTime ?? 0,
        complete: () {
          widget.onRefresh?.call();
        },
      ),
    );
  }

  // 即将上线 item widget
  Widget _upcomingItemWidget(BuildContext context,
      {required MSXHomeListWidgetModel model}) {
    return _listDesignWidget(
      context,
      height: 52,
      leftWidget: _symbolNameWidget(context, model: model, isShowLogo: false),
      centerWidget: _priceWidget(context,
          text: DateFormat('MM-dd HH:mm').format(
              DateTime.fromMillisecondsSinceEpoch(
                  model.upcomingDate?.toInt() ?? 0))),
      rightWidget: MSXUpcomingCountdownWidget(
        endTime: model.upcomingDate ?? 0,
        complete: () {
          widget.onRefresh?.call();
        },
      ),
    );
  }

  /// 可切换 title
  Widget _arrowSwitchTitleWidget(BuildContext context,
      {required String title, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: context.h4(),
          ),
          const SizedBox(width: 2),
          Image.asset(
            context.asset(MsximageAsset.assetWebpMsxIconsFuturesInfoArrowDropDown),
            width: 8,
            height: 4,
          ),
        ],
      ),
    );
  }
  /// 标题 text
  Widget _titleTextWidget(BuildContext context, {required String text}) {
    return Text(
      text,
      style: context
          .font12()
          .copyWith(color: context.cvColors().textSecond),
    );
  }
  /// 市场名
  Widget _symbolNameWidget(BuildContext context,
      {required MSXHomeListWidgetModel model, bool isShowLogo = false}) {
    final baseConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: model.baseCurrency ?? '');
    final quoteConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: model.quoteCurrency ?? '');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Visibility(
          visible: isShowLogo,
          child: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: SizedBox(
              width: 20,
              height: 20,
              child: MSXJCNetWorkImage(
                model.logo ?? '',
                placeholderWidget:
                SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
              ),
            ),
          ),
        ),
        _tabIndex == 4
            ? Text(
                model.symbol?.replaceFirst('_', '').toUpperCase() ??
                    '${model.baseCurrency?.toUpperCase()}${model.quoteCurrency?.toUpperCase()}',
                style: context.font16().medium(),
              )
            : Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: baseConfig?.displayName ??
                          model.baseCurrency?.toUpperCase(),
                      style: context
                          .font16()
                          .copyWith(fontWeight: MSXFontWeightXT.medium),
                    ),
                    TextSpan(
                      text:
                          ' / ${quoteConfig?.displayName ?? model.quoteCurrency?.toUpperCase()}',
                      style: context.font12().copyWith(
                          color: context.cvColors().textSecond),
                    ),
                  ],
                ),
              ),
        // _tagWidget(context, model: model),
      ],
    );
  }


  /// 涨跌幅
  Widget _ratioWidget(BuildContext context,
      {required MSXHomeListWidgetModel model}) {
    return Container(
      width: 80,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: (model.rate?.toDouble() ?? 0) < 0
            ? context.cvColors().negative
            : context.cvColors().positive,
      ),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: AutoSizeText(
          '${(model.rate?.toDouble() ?? 0) < 0 ? '' : '+'}${((model.rate?.toDouble() ?? 0) * 100).toDecimalString(minDigits: 2, scale: 2)}%',
          maxLines: 1,
          style: context.font14().copyWith(
                color: context.cvColors().textWhite,
                fontWeight: MSXFontWeightXT.medium,
              ),
        ),
      ),
    );
  }

  /// 最新价/上线时间
  Widget _priceWidget(BuildContext context, {required String text}) {
    return AutoSizeText(
      text,
      style: context.font14().copyWith(fontWeight: MSXFontWeightXT.medium),
      maxLines: 1,
    );
  }

  /// 涨跌幅+上线时间
  Widget _ratioAndTimeWidget(BuildContext context,
      {required MSXHomeListWidgetModel model}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          child: AutoSizeText(
            '${(model.rate?.toDouble() ?? 0) < 0 ? '' : '+'}${((model.rate?.toDouble() ?? 0) * 100).toDecimalString(minDigits: 2, scale: 2)}%',
            minFontSize: 8,
            style: context.font14().copyWith(
                  color: (model.rate?.toDouble() ?? 0) < 0
                      ? context.cvColors().negative
                      : context.cvColors().positive,
                  fontWeight: MSXFontWeightXT.medium,
                ),
          ),
        ),
        Text(
          DateFormat('yyyy-MM-dd').format(DateTime.fromMillisecondsSinceEpoch(
              model.openDate?.toInt() ?? 0)),
          style: context.font11().regular().copyWith(color: context.cvColors().textDisable),
        ),
      ],
    );
  }

  // 列表结构
  Widget _listDesignWidget(
    BuildContext context, {
    double? height,
    EdgeInsetsGeometry? padding,
    required Widget leftWidget,
    required Widget centerWidget,
    required Widget rightWidget,
  }) {
    return Container(
      height: height,
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                leftWidget,
                centerWidget,
              ],
            ),
          ),
          SizedBox(width: 20),
          Container(
            width: 80,
            alignment: Alignment.centerRight,
            child: rightWidget,
          ),
        ],
      ),
    );
  }

  Widget _shimmerWidget(BuildContext context) {
    return _listDesignWidget(
      context,
      height: 50,
      leftWidget: Text('*** / ****', style: context.h3()).intoShimmer(context),
      centerWidget: Text('**,***.**', style: context.h3()).intoShimmer(context),
      rightWidget: Container(
        width: 80,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          color: context.cvColors().positive,
        ),
      ).intoShimmer(context),
    );
  }

}
