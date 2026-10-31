import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXJCFuturesDrawerListCell extends ConsumerStatefulWidget {
  const MSXJCFuturesDrawerListCell({
    super.key,
    this.inputKey,
    required this.infoItem,
    required this.coinType,
    required this.onTap,
  });

  final MSXFuturesSymbolModel infoItem;

  //
  final String? inputKey;

  //
  final GestureTapCallback? onTap;

  //
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesDrawerListCellState();
  }
}

class MSX_JCFuturesDrawerListCellState extends ConsumerState<MSXJCFuturesDrawerListCell> {
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  MSXFuturesSymbolModel get _symbolM {
    return MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: _infoItem.symbol);
  }

  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }

  MSXFuturesSymbolModel get _infoItem {
    return widget.infoItem;
  }

  String? get _inputKey {
    return widget.inputKey;
  }

  MSXFuturesQuotaRepo get _quotaServer {
    return MSXFuturesQuotaRepo();
  }

  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    ///
    final symbol = _infoItem.symbol;

    ///
    final symbolName = _coinType.getSliderViewShowName(symbol,
        futuresConfig: MSXFuturesSymbolModel.fromNativeModel(_infoItem));

    ///
    final typeName =
        _coinType.getPerpetualName(context, symbol, MSXFuturesSymbolModel.fromNativeModel(_infoItem));
    String priceText = "--";
    var indexText = "0.00 %";

    // 当前交易币对与盘口同源刷新；其他币对沿用全市场 ticker 兜底规则。
    final latestPrice = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(symbol)));
    final tickersMap = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.allCoinTickersMap));
    final ticker = tickersMap[_infoItem.symbol];
    if (ticker != null) {
      var rValue = ticker.r.isNotNullOrEmpty ? ticker.r.toDouble() : 0;
      if (rValue >= 0) {
        indexText = "+${(rValue * 100.0).toDecimalString(minDigits: 2, scale: 2)}%";
      } else {
        indexText = "${(rValue * 100.0).toDecimalString(minDigits: 2, scale: 2)}%";
      }
    } else {
      indexText = "0.00%";
    }
    // 成交先于 ticker 就绪时也显示已知最新价，涨跌幅仍等待 ticker。
    if (latestPrice.isNotEmpty) {
      priceText = latestPrice.toDecimalString(scale: _infoItem.pricePrecision) ?? '--';
    }
    //
    MSXJCDrawerIconType iconType = getDrawerIconType(_infoItem);
    List<Widget> rowChildren = [_symbolNameText(symbolName: symbolName, inputKey: _inputKey)];
    if (iconType == MSXJCDrawerIconType.hotIcon) {
      rowChildren.add(_getImgWidget(isHot: true));
    } else if (iconType == MSXJCDrawerIconType.newIcon) {
      rowChildren.add(_getImgWidget(isHot: false));
    } else if (iconType == MSXJCDrawerIconType.allIcon) {
      rowChildren.add(_getImgWidget(isHot: true));
      rowChildren.add(_getImgWidget(isHot: false));
    }

    int time = (_infoItem.deliveryDate) ~/ 1000;
    int timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    int diffTime = time - timestamp;
    bool isInSettlement = _infoItem.isDelivery && diffTime < 0;
    if (isInSettlement) {
      rowChildren.add(_inSettlementWidget());
    }

    /// 容器的高度
    double containerHeight = 18;
    final optionalSymbols =
        ref.read(futuresStateProvider(type: _coinType).select((value) => value.optionalList));
    final isFavorite = optionalSymbols.contains(_infoItem.symbol);

    return Material(
      color: context.cvColors().bgFirst,
      child: InkWell(
        splashColor: context.cvColors().splashColor,
        highlightColor: context.cvColors().highlightColor,
        onTap: widget.onTap,
        child: Container(
            padding: const EdgeInsets.only(top: 7, bottom: 7, left: 20, right: 20),
            height: 7 * 2 + containerHeight * 2,
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: containerHeight,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: rowChildren,
                      ),
                    ),
                    Container(
                      height: containerHeight,
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        typeName,
                        maxLines: 1,
                        textAlign: TextAlign.start,
                        style: context.font12().copyWith(
                              color: context.cvColors().textSecond,
                            ),
                      ),
                    ),
                  ],
                ),
                const Expanded(
                  child: SizedBox(),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      height: containerHeight,
                      alignment: Alignment.centerRight,
                      child: Text(
                        priceText,
                        maxLines: 1,
                        textAlign: TextAlign.end,
                        style: _titleStyle,
                      ),
                    ),
                    Container(
                      height: containerHeight,
                      alignment: Alignment.bottomRight,
                      child: Text(
                        indexText,
                        maxLines: 1,
                        textAlign: TextAlign.end,
                        style: context.font12().copyWith(
                              color: _getValueTextColor(ticker),
                            ),
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () {
                    if (isFavorite) {
                      _removeFavorite();
                    } else {
                      _addFavorite();
                    }
                  },
                  child: Container(
                      width: 16 + 26,
                      height: containerHeight * 2,
                      alignment: Alignment.centerRight,
                      child: SvgPicture.asset(MsximageAsset.assetSvgMsxFuturesFavorites,
                          fit: BoxFit.fill,
                          width: 20,
                          height: 20,
                          colorFilter: ColorFilter.mode(
                              isFavorite
                                  ? context.cvColors().orange
                                  : context.cvColors().buttonDisabledColor,
                              BlendMode.srcATop))),
                ),
              ],
            )),
      ),
    );
  }

  Widget _symbolNameText({
    required String symbolName,
    required String? inputKey,
  }) {
    const maxWidth = 120.0;
    if (inputKey.isNullOrEmpty) {
      return Container(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: Text(
          symbolName,
          maxLines: 1,
          textAlign: TextAlign.start,
          style: _titleStyle,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }
    Iterable<RegExpMatch> matches = RegExp('(${inputKey?.toUpperCase()})').allMatches(symbolName);
    List<String> result = [];
    int start = 0;
    for (RegExpMatch match in matches) {
      result.add(symbolName.substring(start, match.start));
      result.add(match.group(0)!);
      start = match.end;
    }
    result.add(symbolName.substring(start));
    List<TextSpan> childrens = [];
    for (var element in result) {
      childrens.add(TextSpan(
        text: element,
        style: _titleStyle.copyWith(
          backgroundColor:
              element.toLowerCase() == inputKey?.toLowerCase() ? context.cvColors().mainA40 : null,
        ),
      ));
    }
    return Container(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: RichText(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        text: TextSpan(
          children: childrens,
        ),
      ),
    );
  }

  //
  TextStyle get _titleStyle {
    return context.font15().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: MSXFontWeightXT.w500,
        );
  }

  ///
  Color _getValueTextColor(MSXFuturesTickertModel? tickerM) {
    Color valueTextColor = context.cvColors().positive;
    if (tickerM != null && tickerM.r.isNotNullOrEmpty) {
      double r = tickerM.r.toDouble();
      if (r >= 0) {
        valueTextColor = context.cvColors().positive;
      } else {
        valueTextColor = context.cvColors().negative;
      }
    }
    return valueTextColor;
  }

  Widget _getImgWidget({required bool isHot}) {
    String assetPath = MsximageAsset.assetSvgMsxFuturesJcFuturesDrawerHotIcon;
    return Container(
      margin: const EdgeInsets.only(
        left: 2,
      ),
      child: SvgPicture.asset(
        context.assetNoDark(assetPath),
        width: isHot ? 16 : 25,
        height: isHot ? 16 : 12,
      ),
    );
  }

  Widget _inSettlementWidget() {
    return Container(
      margin: const EdgeInsets.only(
        left: 2,
      ),
      padding: const EdgeInsets.only(top: 4, bottom: 4, left: 5, right: 5),
      decoration:
          BoxDecoration(color: context.cvColors().mainA10, borderRadius: BorderRadius.circular(3)),
      child: Text(
        context.l10n().futures_settlement,
        style: context.font8().copyWith(
              color: context.cvColors().main,
            ),
      ),
    );
  }

  /// 只针对侧边栏名称的方法使用
  String getSliderViewShowName(MSXFuturesSymbolModel model) {
    String symbolName = model.symbol.replaceAll('_', '');
    String res = symbolName.toUpperCase();
    if (model.contractType.toUpperCase() == "PERPETUAL") {
      /// --
    } else if (model.contractType.toUpperCase() == "PREDICT") {
      var currentLanguage = MSXAppInfoManager().appInfo?.lang;
      if (currentLanguage == MSXLanguageUtils.getZendeskLanguageCode("zh_CN") ||
          currentLanguage == MSXLanguageUtils.getZendeskLanguageCode("zh_tw")) {
        res = model.cnName;
      } else {
        res = model.enName;
      }
    } else {
      res = model.pair.replaceAll("_", "").toUpperCase();
    }
    return res;
  }

  /// 获取图标类型
  MSXJCDrawerIconType getDrawerIconType(MSXFuturesSymbolModel model) {
    late List<String?>? labels = model.labels;
    if (labels.isEmpty) {
      return MSXJCDrawerIconType.none;
    }
    int iconType = 0;
    if (labels.contains('HOT') || labels.contains('hot')) {
      iconType += 1;
    }
    if (labels.contains('NEW') || labels.contains('new')) {
      iconType += 2;
    }
    if (iconType > 3) {
      iconType = 3;
    }
    MSXJCDrawerIconType drawerIconType = MSXJCDrawerIconType.fromInt(iconType) ?? MSXJCDrawerIconType.none;
    return drawerIconType;
  }

  /// 添加收藏
  void _addFavorite() {
    if (MSXUserInfoManager().isLogin()) {
      // 已经登录的情况，判断是否已开通合约
      if (_coinType.isOpenFuture != true) {
        validIsOpenFutures(context, _symbolM, coinType: _coinType);
        return;
      }
    }
    _updateFavoriteState();
    MSXEventsTrackUtil.track(futuresFavoriteSymbolAddClick, properties: {
      'symbol': _infoItem.symbol,
      'trade_market_type': widget.coinType.isSpot ? 'spot' : 'futures',
      'contract_type': widget.coinType.eventTrackType
    });
    _quotaServer.setOptional(_infoItem.symbol, type: 0, marketType: _coinType).then((value) {
      if (!mounted) return;
      _getOptionalList();
      if (_coinType == MSXKlineMarketType.rwaFutures) {
        eventBus.fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
      }
      XCMToast.success(context.l10n().collect_success);
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 移除收藏
  void _removeFavorite() {
    _updateFavoriteState();
    MSXEventsTrackUtil.track(futuresFavoriteSymbolRemoveClick, properties: {
      'symbol': _infoItem.symbol,
      'trade_market_type': widget.coinType.isSpot ? 'spot' : 'futures',
      'contract_type': widget.coinType.eventTrackType
    });
    _quotaServer.setOptional(_infoItem.symbol, type: 1, marketType: _coinType).then((value) {
      if (!mounted) return;
      _getOptionalList();
      if (_coinType == MSXKlineMarketType.rwaFutures) {
        eventBus.fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
      }
      XCMToast.success(context.l10n().cancel_collect_success);
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  // 更新收藏状态
  void _updateFavoriteState() {
    if (_infoItem.symbol.isNullOrEmpty) {
      return;
    }
    final optionalSymbols =
        ref.read(futuresStateProvider(type: _coinType).select((value) => value.optionalList));
    final isFavorite = optionalSymbols.contains(_infoItem.symbol);
    if (isFavorite) {
      optionalSymbols.remove(_infoItem.symbol);
    } else {
      optionalSymbols.add(_infoItem.symbol);
    }
    _stateNotifier.updateOptionalList(optionalSymbols);
    setState(() {});
  }

  /// 获取收藏列表
  void _getOptionalList() {
    if (widget.coinType.isDemoFutures()) {
      _apiServer.collectionList().then((value) {
        _stateNotifier.updateOptionalList(value ?? []);
      });
    } else {
      _quotaServer.getOptionalList(marketType: _coinType).then((value) {
        if (!mounted) return;
        final optionalSymbols = value?.map((e) => e.symbol ?? '').toList() ?? [];
        _stateNotifier.updateOptionalList(optionalSymbols);
      });
    }
  }
}
