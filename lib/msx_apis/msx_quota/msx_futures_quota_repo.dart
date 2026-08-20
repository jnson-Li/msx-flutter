import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_global_state/msx_global_var.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_data/msx_futures_quota_prefs.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';

import '../../msx_common/msx_constants/msx_str_constants.dart';

class MSXFuturesQuotaRepo {
  /// 自选列表数据，内存缓存，排序时如果已有值则不发起接口请求
  List<MSXSpotSymbolStar>? userOptionalList;

  Future<List<MSXFuturesQuotaListBean>> refreshFavoriteLists(
      List<MSXFuturesQuotaListBean> list, MSXQuotaItemModel tabBean) async {
    userOptionalList = await getOptionalList();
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
  Future<bool> add2FuturesOptional(List<String> list) async {
    if (MSXUserInfoManager().isLogin()) {
      //更新合约自选列表
      await MSXFuturesQuotaRepo().updateFuturesOptionalListService(
          typeApi: MSXKlineMarketType.uType.futuresTypeApi(), symbols: list);
    } else {
      var soList = list
          .map((e) =>
          MSXOptionalFuturesSymbol(symbol: e, contractType: 'PERPETUAL'))
          .toList();
       MSXFuturesQuotaPrefs.updateFuturesOptionalLists(soList);
    }
    return true;
  }

  /// 获取对应type的symbol配置列表
  /// uFutures: 是否为U本位，true U本位   false 本位
  /// isOptional: 是否为自选tab
  /// currentIndex: 合约类型，0 全部  1 永续  2 交割
  Future<Pair<bool?, List<MSXFuturesQuotaListBean>>> obtainTypeSymbolList({
    required MSXQuotaItemModel quotaBean,
    required bool uFutures,
    required bool isOptional,
    required int currentIndex,
  }) async {
    bool? isOptionalEmpty;
    var resultJson = MSXFuturesMarketConfigRepository().getAllMarketConfig(isUFutures: uFutures);
    if(resultJson.isEmpty){
       resultJson =await MSXFuturesMarketConfigRepository().getFuturesMarketConfigFromApi(isUFutures: uFutures);
    }

    ///如果是自选，获取自选列表
    userOptionalList = await getOptionalList();
    List<MSXFuturesQuotaListBean> returnList = [];

    if (isOptional) {
      if (userOptionalList != null && userOptionalList!.isNotEmpty) {
        userOptionalList!.forEachIndexed((index, element) {
          var mBean = resultJson.firstOrNullWhere((inBean) {
            return inBean.symbol == element.symbol;
          });
          var addBean = mBean;
          if (addBean != null && addBean.isDisplay == true) {
            var baseCurrency = MSXCurrencyConfigRepository()
                .getCurrencyConfig(currency: addBean.baseCoin);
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
                logo: baseCurrency?.logo,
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
            var baseCurrency = MSXCurrencyConfigRepository()
                .getCurrencyConfig(currency: addBean.baseCoin);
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
              logo: baseCurrency?.logo,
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
    final result =
    await MSXRequest().get(path: "/ex/$typeApi/market/public/plate/list");
    if (result is List) {
      late List<MSXPlateConfig> values =
      result.map((e) => MSXPlateConfig.fromJson(e)).toList();
      return values;
    }
    return null;
  }


    ///获取板块信息-合约
  Future<List<CexFuturesPlate>?> obtainPlateListV2({required String typeApi}) async {
    final result =
    await MSXRequest().get(path: "/ex/$typeApi/market/public/plate/v2/list");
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
      required bool isOptional}) async {
    List<MSXFuturesTickerModel>? tickerList =
        await obtainFuturesTickers(typeApi: typeApi);

    final convertList =
        await convertInLists(tabList, tickerList, null);

    for (var element in tabList) {
      var bean = convertList.firstOrNullWhere(
          (convertBean) => convertBean.symbol == element.symbol);

      var configU = MSXFuturesMarketConfigRepository()
          .getFuturesMarketConfig(
              symbol: element.symbol ?? '', isUFutures: true)
          ?.pricePrecision;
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
          ?.firstOrNullWhere((ticker) => ticker.symbol == element?.symbol);

      var beanCoin = tickerListCoin
          ?.firstOrNullWhere((ticker) => ticker.symbol == element?.symbol);

      var convertAmount = MSXAssistPriceRepository().calculateConvertPriceSting(coin: element?.quoteCurrency ?? '', amount: bean?.close ?? beanCoin?.close ?? '0',fiat: MSXConvertRepository().currency);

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
      {required String typeApi}) async {
    final resultJson = await MSXRequest().get(
        path: "/ex/$typeApi/market/public/q/tickers",
        queryParameters: {"isDelivery": true, "isPredict": false});
    if (resultJson is List) {
      var list = resultJson.map((e) => MSXFuturesTickerModel.fromJson(e)).toList();
      return list;
    }
    return null;
  }

  Future<List<MSXFuturesTickerModel>?> obtainFuturesTickersFromCache(
      {required String typeApi}) async {
    return MSXFuturesTickersCacheManager().getTickersFromCache(typeApi: typeApi);
  }

  //处理ws数据
  Future<List<MSXFuturesQuotaListBean>?> dealWsTickersDatas(
      List<MSXTickerModel> wsData, List<MSXFuturesQuotaListBean> pageList) async {
    var returnList = <MSXFuturesQuotaListBean>[];
    returnList.addAll(pageList);
    for (int i = 0; i < wsData.length; i++) {
      var inBean = returnList
          .firstOrNullWhere((element) => element.symbol == wsData[i].symbol);
      if (inBean == null) {
        continue;
      }
      var mIndex = returnList.indexOf(inBean);

      var convertAmount = MSXAssistPriceRepository().calculateConvertPriceSting(coin: inBean.quoteCurrency ?? '', amount: wsData[i].close ?? '0',fiat: MSXConvertRepository().currency);

      var configU = MSXFuturesMarketConfigRepository()
          .getFuturesMarketConfig(symbol: inBean.symbol ?? '', isUFutures: true)
          ?.pricePrecision;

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
      {bool sortDefault = true}) async {
    switch (type) {
      case MSXQuotaSortTypeEnum.none:
        if (isOptionalSort) {
          ///如果是自选，获取自选列表
          userOptionalList ??= await getOptionalList();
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
      case MSXQuotaSortTypeEnum.volUp:
        originList.sort((a, b) {
          if (a.vol == null && b.vol == null) {
            return 0;
          } else if (a.vol == null) {
            return 1;
          } else if (b.vol == null) {
            return -1;
          } else {
            return a.vol!.toDouble().compareTo(b.vol!.toDouble());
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
            return a.realClose!.toDouble().compareTo(b.realClose!.toDouble());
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
            return a.realCr!.toDouble().compareTo(b.realCr!.toDouble());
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
            return b.vol!.toDouble().compareTo(a.vol!.toDouble());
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
            return b.realClose!.toDouble().compareTo(a.realClose!.toDouble());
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
            return b.realCr!.toDouble().compareTo(a.realCr!.toDouble());
          }
        });
        break;
    }
    return originList;
  }

  /*--------------------------------*/

  ///获取合约自选交易对列表 - 保存在服务器内的数据
  Future<List<String>> getFuturesOptionalListService({required String typeApi}) async {
    final resultJson = await MSXRequest().get(
      path: '/ex/$typeApi/user/user/collection/list',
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
    final resultJson = await MSXRequest().post(
        path: '/ex/$typeApi/user/user/collection/update',
        data: {'symbols': symbols});
    return resultJson;
  }

  /*--------------------------------*/

  ///加入收藏/取消收藏，未登录时加入本地缓存，登录状态时请求接口 type:0 -> 存储 ; 1 -> 移除
  Future setOptional(String symbol,
      {required int type,
      int? symbolId,
      required MSXKlineMarketType marketType,
      String? contractType,
      String? cnName,
      String? enName}) async {
    if (MSXUserInfoManager().isLogin()) {
      if (type == 0) {
        await MSXFuturesRepository(type: marketType).collectionAdd(symbol: symbol);
      } else {
        await MSXFuturesRepository(type: marketType)
            .collectionCancel(symbol: symbol);
      }
    } else {
      if (contractType != null) {
         MSXFuturesQuotaPrefs.setSymbolOptional(symbol,
            type: type,
            contractType: contractType,
            cnName: cnName,
            enName: enName);
      } else {
        final resultJson =
            MSXFuturesMarketConfigRepository().getAllMarketConfig(isUFutures: true);
        var bean = resultJson
                .firstOrNullWhere((element) => element.symbol == symbol);
         MSXFuturesQuotaPrefs.setSymbolOptional(symbol,
            type: type,
            contractType: bean?.contractType,
            cnName: bean?.cnName,
            enName: bean?.enName);
      }
    }
  }

  ///单条数据置顶功能
  Future setSingleDataTopping(String symbol,
      {List<String>? futuresLastList, String? contractType}) async {
    if (MSXUserInfoManager().isLogin()) {
      if (futuresLastList != null) {
        var result = await updateFuturesOptionalListService(
            typeApi: MSXKlineMarketType.uType.futuresTypeApi(),
            symbols: futuresLastList);
        return result;
      } else {
        return;
      }
    } else {
       MSXFuturesQuotaPrefs.setSingleDataTop(symbol, contractType);
    }
  }

  ///获取收藏列表,未登录时获取的时本地缓存，登录时获取的是接口数据
  Future<List<MSXSpotSymbolStar>?> getOptionalList() async {
    if (MSXUserInfoManager().isLogin()) {
      final result = await getFuturesOptionalListService(
              typeApi: MSXKlineMarketType.uType.futuresTypeApi())
          .onError((error, stackTrace) {
        return [];
      });

      var resultJson = MSXFuturesMarketConfigRepository().getAllMarketConfig(isUFutures: true);
      if(resultJson.isEmpty){
        resultJson =await MSXFuturesMarketConfigRepository().getFuturesMarketConfigFromApi(isUFutures: true);
      }
      var screenList = result.filter((element) {
        var symbolBean = resultJson
            .firstOrNullWhere((inElement) => inElement.symbol == element);

        return symbolBean != null && symbolBean.isDisplay == true;
      }).map((e) {
        var symbolBean =
            resultJson.firstOrNullWhere((inElement) => inElement.symbol == e);
        var contractType = symbolBean?.contractType;
        var cnName = symbolBean?.cnName;
        var enName = symbolBean?.enName;
        return MSXOptionalFuturesSymbol(
            symbol: e,
            contractType: contractType,
            cnName: cnName,
            enName: enName);
      });
      var list = screenList
          .map((e) => MSXSpotSymbolStar(
              symbol: e.symbol,
              contractType: e.contractType,
              symbolDisplayName: e.symbol?.toUpperCase(),
              cnName: e.cnName,
              enName: e.enName))
          .toList();
      return list;
    } else {
      final result = <MSXSpotSymbolStar>[];
      final list = await MSXFuturesQuotaPrefs.getSymbolOptional();

      var resultJson = MSXFuturesMarketConfigRepository().getAllMarketConfig(isUFutures: true);
      if(resultJson.isEmpty){
        resultJson =await MSXFuturesMarketConfigRepository().getFuturesMarketConfigFromApi(isUFutures: true);
      }

      var screenList = list.filter((element) {
        var symbolBean = resultJson.firstOrNullWhere(
            (inElement) => inElement.symbol == element.symbol);
        return symbolBean != null && symbolBean.isDisplay == true;
      });

      for (var element in screenList) {
        result.add(MSXSpotSymbolStar(
            symbol: element.symbol,
            contractType: element.contractType,
            symbolDisplayName: element.symbol?.toUpperCase(),
            cnName: element.cnName,
            enName: element.enName));
      }
      return result;
    }
  }
}
