import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_common/msx_read_only_sort.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_favorites_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';

import '../../msx_common/msx_constants/msx_str_constants.dart';

class MSXFuturesQuotaRepo {
  MSXFuturesQuotaRepo({
    MSXFuturesTickerStore? tickerStore,
    MSXAssistPriceRepository? assistPriceRepository,
  })  : _tickerStore = tickerStore ?? MSXFuturesTickerStore.instance,
        _assistPriceRepository = assistPriceRepository ?? MSXAssistPriceRepository();

  final MSXFuturesTickerStore _tickerStore;
  final MSXAssistPriceRepository _assistPriceRepository;

  /// 自选列表数据，内存缓存，排序时如果已有值则不发起接口请求
  List<MSXSpotSymbolStar>? userOptionalList;

  Future<List<MSXFuturesQuotaListBean>> refreshFavoriteLists(
      List<MSXFuturesQuotaListBean> list, MSXQuotaItemModel tabBean,
      {MSXKlineMarketType marketType = MSXKlineMarketType.uType}) async {
    userOptionalList = await getOptionalList(marketType: marketType);
    if (userOptionalList != null) {
      for (var e in list) {
        e.isOptional =
            userOptionalList?.firstOrNullWhere((fe) => fe.symbol == e.symbol) !=
                null;
      }
      if (userOptionalList?.isNotEmpty != true) {
        if (tabBean.id == MSXQuotaItemIdEnum.optional.value) {
          return Future.value([]);
        }
      }
    } else {
      if (tabBean.id == MSXQuotaItemIdEnum.optional.value) {
        return Future.value([]);
      }
    }
    return Future.value(list);
  }

  ///获取当前折合币种单位
  Future<String> obtainConvertCoinUnit() async {
    final convertCoinUnit = MSXConvertRepository().getLegalTenderUnit();
    return convertCoinUnit;
  }

  ///更新合约市场（用于首次自选没有数据时，批量添加至自选）
  Future<bool> add2FuturesOptional(List<String> list,
      {MSXKlineMarketType marketType = MSXKlineMarketType.uType}) async {
    await MSXFuturesFavoritesRepository().update(marketType, list);
    return true;
  }

  /// 获取对应type的symbol配置列表
  /// uFutures: 是否为U本位，true U本位   false 本位
  /// isOptional: 是否为自选tab
  /// currentIndex: 合约类型，0 全部  1 永续  2 交割
  Future<Pair<bool?, List<MSXFuturesQuotaListBean>>> obtainTypeSymbolList({
    required MSXQuotaItemModel quotaBean,
    required bool uFutures,
    MSXKlineMarketType? marketType,
    required bool isOptional,
    required int currentIndex,
    List<MSXFuturesSymbolModel>? configs,
    List<MSXSpotSymbolStar>? optionals,
    bool useProvidedOptionals = false,
    String? Function(String currency)? logoOf,
  }) async {
    bool? isOptionalEmpty;
    final market = marketType ?? (uFutures ? MSXKlineMarketType.uType : MSXKlineMarketType.cType);
    // 测试可直接传入目录和自选。生产环境仍读取合约目录和自选缓存。
    final resultJson = configs ??
        await MSXFuturesMarketDataRepository.instance.load(market);
    userOptionalList = useProvidedOptionals
        ? optionals
        : await getOptionalList(marketType: market);
    String? logoFor(String currency) {
      if (logoOf != null) {
        return logoOf(currency);
      }
      return MSXCurrencyConfigRepository()
          .getCurrencyConfig(currency: currency)
          ?.logo;
    }
    List<MSXFuturesQuotaListBean> returnList = [];

    if (isOptional) {
      if (userOptionalList != null && userOptionalList!.isNotEmpty) {
        userOptionalList!.forEachIndexed((index, element) {
          var mBean = resultJson.firstOrNullWhere((inBean) {
            return inBean.symbol == element.symbol;
          });
          var addBean = mBean;
          if (addBean != null && addBean.isDisplay == true) {
            returnList.add(MSXFuturesQuotaListBean(
                symbol: addBean.symbol,
                quoteCurrency: addBean.quoteCoin,
                baseCurrency: addBean.baseCoin,
                isDisplay: addBean.isDisplay,
                cnName: addBean.cnName,
                enName: addBean.enName,
                pair: addBean.pair,
                contractType: addBean.contractType,
                isOptional: true,
                plates: addBean.plates.map((e) => e.toString()).toList(),
                logo: logoFor(addBean.baseCoin),
                index: index,
                isUcontract: mBean != null,
                onboardDate: addBean.onboardDate,
                deliveryDate: addBean.deliveryDate,
                labels: addBean.labels,
                pricePrecision: addBean.pricePrecision,
            ));
          }
        });
      } else {
        isOptionalEmpty = true;
        Map<String, MSXFuturesSymbolModel> configMap = {};
        resultJson.forEach((e) {
          if (e.symbol.isNotEmpty) {
            configMap[e.symbol] = e;
          }
        });
        MSXConstants.defaultCoinList.forEachIndexed((index, symbolName) {
          final addBean = configMap[symbolName];
          if (addBean != null) {
            returnList.add(MSXFuturesQuotaListBean(
              symbol: addBean.symbol,
              quoteCurrency: addBean.quoteCoin,
              baseCurrency: addBean.baseCoin,
              isDisplay: addBean.isDisplay,
              cnName: addBean.cnName,
              enName: addBean.enName,
              pair: addBean.pair,
              contractType: addBean.contractType,
              isOptional: false,
              logo: logoFor(addBean.baseCoin),
              plates: addBean.plates.map((e) => e.toString()).toList(),
              index: resultJson.indexOf(addBean),
              onboardDate: addBean.onboardDate,
              deliveryDate: addBean.deliveryDate,
              labels: addBean.labels,
              pricePrecision: addBean.pricePrecision,
            ));
          }
        });
      }
    } else {
      resultJson.forEachIndexed((index, bean) {
        var bool1 = currentIndex == 1 && bean.contractType == 'PERPETUAL';
        var bool2 = currentIndex == 2 &&
            (bean.contractType != 'PERPETUAL' &&
                bean.contractType != 'PREDICT');
        var bool3 = currentIndex == 0 &&
            (bean.contractType == 'PERPETUAL' ||
                bean.contractType != 'PREDICT');
        if (bean.isDisplay == true && (bool1 || bool2 || bool3)) {
          var mIsOptional = userOptionalList?.any((op) {
            return op.symbol == bean.symbol;
          });

          final addFunc = () {
            // 与自选列表一致：用标的币种配置补 logo，供行情合约 item 展示
            returnList.add(
              MSXFuturesQuotaListBean(
                symbol: bean.symbol,
                quoteCurrency: bean.quoteCoin,
                baseCurrency: bean.baseCoin,
                isDisplay: bean.isDisplay,
                cnName: bean.cnName,
                enName: bean.enName,
                pair: bean.pair,
                contractType: bean.contractType,
                isOptional: mIsOptional,
                plates: bean.plates.map((e) => e.toString()).toList(),
                logo: logoFor(bean.baseCoin),
                index: index,
                isUcontract: uFutures,
                onboardDate: bean.onboardDate,
                deliveryDate: bean.deliveryDate,
                labels: bean.labels,
                pricePrecision: bean.pricePrecision,
              ),
            );
          };
          if (quotaBean.id == MSXQuotaItemIdEnum.all.value ||
              quotaBean.id == MSXQuotaItemIdEnum.newest.value) {
            // 全量添加symbol
            addFunc();
          } else {
            // 仅添加匹配上板块id的symbol
            int? quotaId = int.tryParse(quotaBean.id ?? '');
            if (bean.plates.contains(quotaId)) {
              addFunc();
            }
          }
        }
      });
    }
    return Pair(isOptionalEmpty, returnList);
  }

  ///获取板块信息-合约
  Future<List<MSXPlateConfig>?> obtainPlateList({required String typeApi}) async {
    // Web 的公开行情不插入 RWA 段，市场身份仅用于参数和本地隔离。
    final api = typeApi == 'rwa-futures' ? 'future-u' : typeApi;
    // 币合约传 0、RWA 传 1；其他市场保持原请求。
    final assetType = msxFuturesAssetTypeForMarketKey(typeApi);
    final result = await MSXRequest().get(
        path: '/ex/$api/market/public/plate/list',
        queryParameters: assetType == null ? null : {'assetType': assetType});
    if (result is List) {
      late List<MSXPlateConfig> values =
      result.map((e) => MSXPlateConfig.fromJson(e)).toList();
      return values;
    }
    return null;
  }


    ///获取板块信息-合约
  Future<List<CexFuturesPlate>?> obtainPlateListV2({required String typeApi}) async {
    final api = typeApi == 'rwa-futures' ? 'future-u' : typeApi;
    // 币合约传 0、RWA 传 1；其他市场保持原请求。
    final assetType = msxFuturesAssetTypeForMarketKey(typeApi);
    final result = await MSXRequest().get(
        path: '/ex/$api/market/public/plate/v2/list',
        queryParameters: assetType == null ? null : {'assetType': assetType});
        if (result is List) {
      late List<CexFuturesPlate> values =
      result.map((e) => CexFuturesPlate.fromJson(e)).toList();
      return values;
    }
    return null;
  }

  /// 获取行情固定的版本列表
  /// isPopup:true ->是交易页面弹窗内的， false->是主页行情内的
  List<MSXQuotaItemModel> obtainQuotaTabList(BuildContext context,
      {bool isPopup = false}) {
    List<MSXQuotaItemModel> list = [];
    if (isPopup) {
      list.add(MSXQuotaItemModel(
          name: context.l10n().futures_favorites,
          id: MSXQuotaItemIdEnum.optional.value));
    } else {
      list.addAll([
        MSXQuotaItemModel(name: 'ALL', id: MSXQuotaItemIdEnum.all.value),
        MSXQuotaItemModel(
          name: 'News',
          id: MSXQuotaItemIdEnum.newest.value,
          plateCode: 'new_list',
        ),
      ]);
    }
    return list;
  }

  ///获取tab内市场的所有行情数据
  Future<List<MSXFuturesQuotaListBean>> obtainTabSymbolTickers(
      {required List<MSXFuturesQuotaListBean> tabList,
      required String typeApi,
      required bool isOptional,
      bool refresh = false}) async {
    List<MSXFuturesTickerModel>? tickerList =
        await obtainFuturesTickers(typeApi: typeApi, refresh: refresh);

    final convertList =
        await convertInLists(tabList, tickerList, null);

    for (var element in tabList) {
      var bean = convertList.firstOrNullWhere(
          (convertBean) => convertBean.symbol == element.symbol);

      var configU = element.pricePrecision;
      int pricePrecision = configU ?? 0;
      element.close = bean?.price?.toDecimalString(minDigits: pricePrecision);
      element.realClose = bean?.price;
      element.convert = bean?.convert;
      element.cr = bean?.cr.isNullOrEmpty == true
          ? null
          : '${bean?.cr?.contains('-') == true ? '' : '+'}${bean?.cr?.getPercentValue()}%';
      element.realCr = bean?.cr;
      element.vol = bean?.vol;
    }

    return tabList;
  }

  ///计算出传入的ticker列表，计算出对应的折合价
  Future<List<MSXTickerConvert>> convertInLists(
      List<MSXFuturesQuotaListBean?> configList,
      List<MSXFuturesTickerModel>? tickerList,
      List<MSXFuturesTickerModel>? tickerListCoin,
      ) async {
    List<MSXTickerConvert> list = [];
    for (var element in configList) {
      var bean = tickerList
          ?.firstOrNullWhere((ticker) =>
              MSXFuturesTickerStore.matchesSymbol(ticker.symbol, element?.symbol));

      var beanCoin = tickerListCoin
          ?.firstOrNullWhere((ticker) =>
              MSXFuturesTickerStore.matchesSymbol(ticker.symbol, element?.symbol));

      var convertAmount = _assistPriceRepository.calculateConvertPriceSting(coin: element?.quoteCurrency ?? '', amount: bean?.close ?? beanCoin?.close ?? '0',fiat: MSXConvertRepository().currency);

      list.add(MSXTickerConvert(
          symbol: element?.symbol,
          price: bean?.close ?? beanCoin?.close,
          convert: convertAmount,
          cr: bean?.rateChange ?? beanCoin?.rateChange,
          vol: bean?.vol ?? beanCoin?.vol));
    }
    return list;
  }

  Future<List<MSXFuturesTickerModel>?> obtainFuturesTickers(
      {required String typeApi, bool refresh = false}) async {
    final market = MSXFuturesMarketDataRepository.marketForApi(typeApi);
    return _tickerStore.loadLegacy(market, refresh: refresh);
  }

  /// 沿用旧入口的缓存优先加载契约，缓存缺失或过期时请求 HTTP。
  /// 只读快照使用 TickerStore.peek，不能将本入口改为只读而使冷启动列表缺少行情。
  Future<List<MSXFuturesTickerModel>?> obtainFuturesTickersFromCache(
      {required String typeApi}) async {
    return obtainFuturesTickers(typeApi: typeApi);
  }

  //处理ws数据
  Future<List<MSXFuturesQuotaListBean>?> dealWsTickersDatas(
      List<MSXTickerModel> wsData, List<MSXFuturesQuotaListBean> pageList) async {
    var returnList = <MSXFuturesQuotaListBean>[];
    returnList.addAll(pageList);
    for (int i = 0; i < wsData.length; i++) {
      var inBean = returnList
          .firstOrNullWhere((element) => MSXFuturesTickerStore.matchesSymbol(
              element.symbol, wsData[i].symbol));
      if (inBean == null) {
        continue;
      }
      var mIndex = returnList.indexOf(inBean);

      var convertAmount = _assistPriceRepository.calculateConvertPriceSting(coin: inBean.quoteCurrency ?? '', amount: wsData[i].close ?? '0',fiat: MSXConvertRepository().currency);

      var configU = inBean.pricePrecision;

      int pricePrecision = configU ?? 0;
      returnList[mIndex] = MSXFuturesQuotaListBean(
          symbol: inBean.symbol,
          quoteCurrency: inBean.quoteCurrency,
          baseCurrency: inBean.baseCurrency,
          close: wsData[i].close?.toDecimalString(minDigits: pricePrecision),
          realClose: wsData[i].close,
          cr: wsData[i].changeRate.isNullOrEmpty == true
              ? null
              : '${wsData[i].changeRate?.contains('-') == true ? '' : '+'}${wsData[i].changeRate?.getPercentValue()}%',
          realCr: wsData[i].changeRate,
          vol: wsData[i].volume,
          isOptional: inBean.isOptional,
          isDisplay: inBean.isDisplay,
          cnName: inBean.cnName,
          enName: inBean.enName,
          logo: inBean.logo,
          contractType: inBean.contractType,
          pair: inBean.pair,
          index: inBean.index,
          plates: inBean.plates,
          convert: convertAmount,
          isUcontract: inBean.isUcontract,
          onboardDate: inBean.onboardDate,
          deliveryDate: inBean.deliveryDate,
          labels: inBean.labels,
          pricePrecision: inBean.pricePrecision,
      );
    }
    return returnList;
  }

  ///对传入的数据列表进行对应的排序,sortDefault:对默认列表是否进行权重排序
  Future<List<MSXFuturesQuotaListBean>> sortFuturesQuotaList(
      List<MSXFuturesQuotaListBean> originList,
      MSXQuotaSortTypeEnum type,
      bool isOptionalSort,
      {bool sortDefault = true, MSXKlineMarketType marketType = MSXKlineMarketType.uType}) async {
    switch (type) {
      case MSXQuotaSortTypeEnum.none:
        if (isOptionalSort) {
          ///如果是自选，获取自选列表
          userOptionalList = await getOptionalList(marketType: marketType);
          var configList = <MSXFuturesQuotaListBean>[];
          if (userOptionalList != null && userOptionalList!.isNotEmpty) {
            for (var element in userOptionalList!) {
              var bean = originList.firstOrNullWhere(
                  (inBean) => inBean.symbol == element.symbol);
              if (bean != null && bean.isDisplay == true) {
                configList.add(bean);
              }
            }
          } else {
            return originList;
          }
          return configList;
        } else {
          if (sortDefault) {
            originList.sort((a, b) {
              if (a.index == null && b.index == null) {
                return 0;
              } else if (a.index == null) {
                return 1;
              } else if (b.index == null) {
                return -1;
              } else {
                return a.index!.compareTo(b.index!);
              }
            });
          }
        }
        break;
      case MSXQuotaSortTypeEnum.nameUp:
        originList.sort((a, b) {
          if (a.symbol == null && b.symbol == null) {
            return 0;
          } else if (a.symbol == null) {
            return 1;
          } else if (b.symbol == null) {
            return -1;
          } else {
            return a.symbol!.compareTo(b.symbol!);
          }
        });
        break;
      // 币对列表允许近似排序；只转换比较键，原始价格、成交额和比例保持不变。
      case MSXQuotaSortTypeEnum.volUp:
        originList.sort((a, b) {
          if (a.vol == null && b.vol == null) {
            return 0;
          } else if (a.vol == null) {
            return 1;
          } else if (b.vol == null) {
            return -1;
          } else {
            return msxReadOnlySortValue(a.vol).compareTo(msxReadOnlySortValue(b.vol));
          }
        });
        break;
      case MSXQuotaSortTypeEnum.lastUp:
        originList.sort((a, b) {
          if (a.realClose == null && b.realClose == null) {
            return 0;
          } else if (a.realClose == null) {
            return 1;
          } else if (b.realClose == null) {
            return -1;
          } else {
            return msxReadOnlySortValue(a.realClose).compareTo(msxReadOnlySortValue(b.realClose));
          }
        });
        break;
      case MSXQuotaSortTypeEnum.crUp:
        originList.sort((a, b) {
          if (a.realCr == null && b.realCr == null) {
            return 0;
          } else if (a.realCr == null) {
            return 1;
          } else if (b.realCr == null) {
            return -1;
          } else {
            return msxReadOnlySortValue(a.realCr).compareTo(msxReadOnlySortValue(b.realCr));
          }
        });
        break;
      case MSXQuotaSortTypeEnum.nameDown:
        originList.sort((a, b) {
          if (a.symbol == null && b.symbol == null) {
            return 0;
          } else if (a.symbol == null) {
            return 1;
          } else if (b.symbol == null) {
            return -1;
          } else {
            return b.symbol!.compareTo(a.symbol!);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.volDown:
        originList.sort((a, b) {
          if (a.vol == null && b.vol == null) {
            return 0;
          } else if (a.vol == null) {
            return 1;
          } else if (b.vol == null) {
            return -1;
          } else {
            return msxReadOnlySortValue(b.vol).compareTo(msxReadOnlySortValue(a.vol));
          }
        });
        break;
      case MSXQuotaSortTypeEnum.lastDown:
        originList.sort((a, b) {
          if (a.realClose == null && b.realClose == null) {
            return 0;
          } else if (a.realClose == null) {
            return 1;
          } else if (b.realClose == null) {
            return -1;
          } else {
            return msxReadOnlySortValue(b.realClose).compareTo(msxReadOnlySortValue(a.realClose));
          }
        });
        break;
      case MSXQuotaSortTypeEnum.crDown:
        originList.sort((a, b) {
          if (a.realCr == null && b.realCr == null) {
            return 0;
          } else if (a.realCr == null) {
            return 1;
          } else if (b.realCr == null) {
            return -1;
          } else {
            return msxReadOnlySortValue(b.realCr).compareTo(msxReadOnlySortValue(a.realCr));
          }
        });
        break;
    }
    return originList;
  }

  /*--------------------------------*/

  ///获取合约自选交易对列表 - 保存在服务器内的数据
  Future<List<String>> getFuturesOptionalListService({required String typeApi}) async {
    // 旧调用入口也遵循 RWA 共用收藏路径，并通过参数限定 RWA 列表。
    final api = typeApi == 'rwa-futures' ? 'future-u' : typeApi;
    // 币合约传 0、RWA 传 1；其他市场保持原请求。
    final assetType = msxFuturesAssetTypeForMarketKey(typeApi);
    final resultJson = await MSXRequest().get(
      path: '/ex/$api/user/user/collection/list',
      queryParameters: assetType == null ? null : {'assetType': assetType},
      apiErrorHandler: (error) => true,
    );
    if (resultJson is List) {
      var list = resultJson.map((e) => e.toString()).toList();
      return list;
    }
    return [];
  }

  ///更新自选交易对列表
  Future<bool> updateFuturesOptionalListService(
      {required String typeApi, required List<String> symbols}) async {
    final api = typeApi == 'rwa-futures' ? 'future-u' : typeApi;
    // 币合约传 0、RWA 传 1；其他市场保持原请求。
    final assetType = msxFuturesAssetTypeForMarketKey(typeApi);
    final resultJson = await MSXRequest().post(
        path: '/ex/$api/user/user/collection/update',
        data: {'symbols': symbols,
          if (assetType != null) 'assetType': assetType});
    return resultJson;
  }

  /*--------------------------------*/

  /// 收藏操作显式传入所属市场；服务端失败继续交由页面显示错误。
  Future<void> setOptional(String symbol, {required int type, int? symbolId,
      required MSXKlineMarketType marketType, String? contractType,
      String? cnName, String? enName}) {
    // RWA 交易页复用行情和 K 线收藏入口，统一接口路径及未登录时的本地自选。
    if (marketType == MSXKlineMarketType.rwaFutures) {
      final stars = MSXRwaFuturesStarRepository();
      return type == 0 ? stars.add(symbol) : stars.remove(symbol);
    }
    return MSXFuturesFavoritesRepository().set(marketType, symbol, add: type == 0);
  }

  Future<void> setSingleDataTopping(String symbol,
      {List<String>? futuresLastList, String? contractType,
      MSXKlineMarketType marketType = MSXKlineMarketType.uType}) async {
    final repository = MSXFuturesFavoritesRepository();
    final list = [...(futuresLastList ?? (await repository.load(marketType)).map((e) => e.symbol ?? '').toList())];
    list.remove(symbol);
    list.insert(0, symbol);
    await repository.update(marketType, list);
  }

  Future<List<MSXSpotSymbolStar>?> getOptionalList(
      {MSXKlineMarketType marketType = MSXKlineMarketType.uType}) async {
    // RWA 列表使用共用收藏路径并带 assetType=rwa，避免读到普通合约自选。
    if (marketType == MSXKlineMarketType.rwaFutures) {
      final symbols = await MSXRwaFuturesStarRepository().symbols();
      return symbols.map((symbol) => MSXSpotSymbolStar(symbol: symbol)).toList();
    }
    final list = await MSXFuturesFavoritesRepository().load(marketType);
    return list.map((e) => MSXSpotSymbolStar(symbol: e.symbol, contractType: e.contractType,
        symbolDisplayName: e.symbol?.toUpperCase(), cnName: e.cnName, enName: e.enName)).toList();
  }
}
