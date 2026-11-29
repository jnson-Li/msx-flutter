import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_quota_prefs.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_option_cache_model.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_quota/msx_data/msx_quota_prefs.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_data/msx_futures_quota_prefs.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';

import '../../msx_common/msx_constants/msx_str_constants.dart';

class MSXQuotaRepo {
  ///获取当前折合币种单位
  Future<String> obtainConvertCoinUnit() async {
    final convertCoinUnit = MSXConvertRepository().getLegalTenderUnit();
    return convertCoinUnit;
  }

  ///计算出传入的ticker列表，计算出对应的折合价
  Future<List<MSXTickerConvert>> convertInLists(List<MSXSpotQuotaListModel?> configList, List<MSXSpotTicker24h>? tickerList,
      {bool isToConverIn = true}) async {
    List<MSXTickerConvert> list = [];
    for (var element in configList) {
      var bean = tickerList?.firstOrNullWhere((ticker) => ticker.symbol == element?.symbol);

      String? convertAmount = "0";
      if (isToConverIn) {
        convertAmount = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: element?.quoteCurrency ?? '', amount: bean?.close ?? '0', fiat: MSXConvertRepository().currency);
      }
      list.add(MSXTickerConvert(
          symbol: element?.symbol,
          price: bean?.close,
          convert: convertAmount,
          cr: bean?.changeRate,
          vol: bean?.volume));
    }
    return list;
  }

  ///获取行情的tab列表，包括现货，行情，待补充
  /// bizType: SPOT ->现货，LEVER -> 杠杆 ，
  /// isPopup:true ->是交易页面弹窗内的， false->是主页行情内的
  List<MSXQuotaItemModel> obtainQuotaTabList(BuildContext context, {required MSXBizType bizType, bool isPopup = false}) {
    if (bizType == MSXBizType.spot) {
      List<MSXQuotaItemModel> list = [];
      if (isPopup) {
        list.add(MSXQuotaItemModel(
            name: context.l10n().futures_favorites,
            id: MSXQuotaItemIdEnum.optional.value));
        list.add(MSXQuotaItemModel(
            name: context.l10n().qutoa_all_name,
            id: MSXQuotaItemIdEnum.all.value));
      } else {
        list.addAll([
          MSXQuotaItemModel(
              name: context.l10n().qutoa_all_name,
              id: MSXQuotaItemIdEnum.all.value),
          // MSXQuotaItemModel(
          //     name: 'News',
          //     id: MSXQuotaItemIdEnum.newest.value,
          //     plateCode: 'new_list'),
        ]);
      }
      list.addAll([
        // MSXQuotaItemModel(name: 'USDⓈ', id: MSXQuotaItemIdEnum.usds.value),
        // QuotaItemBean(name: 'ETF', id: QuotaItemId.etf.value),
        // QuotaItemBean(name: 'BTC', id: QuotaItemId.btc.value),
        // QuotaItemBean(name: 'ETH', id: QuotaItemId.eth.value),
        // QuotaItemBean(name: 'Cex', id: QuotaItemId.Cex.value),
        // QuotaItemBean(name: 'ALTS', id: QuotaItemId.alts.value),
      ]);

      // var spotConfigList = MSXSpotMarketConfigRepository().getAllMarketConfig();

      // final isAnyAtt =
      //     spotConfigList.any((e) => e.quoteCurrency?.toUpperCase() == 'ATT');
      // if (isAnyAtt) {
      //   list.add(
      //     QuotaItemBean(name: 'ATT', id: QuotaItemId.att.value),
      //   );
      // }
      // list.add(
      //     QuotaItemBean(name: context.l10n().plate, id: QuotaItemId.bk.value));
      return list;
    }
    if (bizType == MSXBizType.lever) {
      return [
        MSXQuotaItemModel(name: context.l10n().futures_favorites, id: MSXQuotaItemIdEnum.optional.value),
        MSXQuotaItemModel(name: 'USDT', id: MSXQuotaItemIdEnum.usdt.value),
        MSXQuotaItemModel(name: 'BTC', id: MSXQuotaItemIdEnum.btc.value),
      ];
    }
    return [];
  }

  /*----------------------------------------------------*/
  //处理ws数据
  Future<List<MSXSpotQuotaListModel>?> dealWsTickersDatas(
      List<MSXTickerModel> wsData, List<MSXSpotQuotaListModel> pageList) async {
    var returnList = <MSXSpotQuotaListModel>[];
    returnList.addAll(pageList);
    for (int i = 0; i < wsData.length; i++) {
      var inBean = returnList.firstOrNullWhere((element) => element.symbol == wsData[i].symbol);
      if (inBean == null) {
        continue;
      }
      var mIndex = returnList.indexOf(inBean);

      var convertAmount = MSXAssistPriceRepository().calculateConvertPriceSting(
          coin: inBean.quoteCurrency ?? '', amount: wsData[i].close ?? '0', fiat: MSXConvertRepository().currency);

      int pricePrecision =
          MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: inBean.symbol ?? '')?.pricePrecision ?? 0;

      var closeValue = wsData[i].close?.toDecimalString(minDigits: pricePrecision);
      returnList[mIndex] = MSXSpotQuotaListModel(
          symbol: inBean.symbol,
          quoteCurrency: inBean.quoteCurrency,
          baseCurrency: inBean.baseCurrency,
          close: closeValue,
          closeIntentString: closeValue?.toIndentString(forceChange: true),
          realClose: wsData[i].close,
          ratio: inBean.ratio,
          cr: wsData[i].changeRate.isNullOrEmpty == true
              ? null
              : '${wsData[i].changeRate?.contains('-') == true ? '' : '+'}${stringToPercentValue(wsData[i].changeRate)}',
          realCr: wsData[i].changeRate,
          vol: wsData[i].volume,
          weight: inBean.weight,
          isOnLine: inBean.isOnLine,
          isOptional: inBean.isOptional,
          state: inBean.state,
          displayLevel: inBean.displayLevel,
          type: inBean.type,
          convert: convertAmount,
          baseCurrencyDisplayName: inBean.baseCurrencyDisplayName,
          quoteCurrencyDisplayName: inBean.quoteCurrencyDisplayName,
          stateTime: inBean.stateTime,
          nextStateTime: inBean.nextStateTime,
          nextState: inBean.nextState,
          logo: inBean.logo);
    }
    return returnList;
  }

  /*----------------------------------------------------*/
  List<MSXSpotSymbolStar>? userOptionalList;

  //获取某一tab内的所有市场,bool:自选是否是空，要显示默认的布局
  Future<Pair<bool?, List<MSXSpotQuotaListModel>>> obtainTabSymbolList(
      {required MSXQuotaItemModel quotaBean, required MSXBizType bizType, required bool isPopup}) async {
    bool? isOptionalEmpty;
    //现货所有市场的配置
    var spotConfigList = MSXSpotMarketConfigRepository().getAllMarketConfig();
    if (spotConfigList.isEmpty) {
      spotConfigList = await MSXSpotMarketConfigRepository().getSpotMarketConfigFromApi();
    }
    userOptionalList = await obtainOptionalList();

    ///筛选后的config列表
    List<MSXSpotMarketConfig> configList = [];

    ///如果是杠杆市场，则获取杠杆配置接口
    List<MSXLeverMarketConfig> marginConfigList = [];
    if (bizType == MSXBizType.lever) {
      marginConfigList = await MSXLeverMarketConfigRepository().getLeverMarketConfigFromApi();
    }

    if (quotaBean.id == MSXQuotaItemIdEnum.optional.value) {
      if (userOptionalList != null && userOptionalList!.isNotEmpty) {
        userOptionalList?.forEach((element) {
          var spotBean = MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: element.symbol ?? '');
          bool isMargin = true;
          if (bizType == MSXBizType.lever) {
            isMargin = marginConfigList.any((e) => e.symbol == element.symbol);
          }
          if (isMargin && spotBean != null && meetWithConfig(spotBean)) {
            configList.add(spotBean);
          }
        });
      } else {
        isOptionalEmpty = true;
        Map<String, MSXSpotMarketConfig> configMap = {};
        spotConfigList.forEach((e) {
          if (e.symbol != null) {
            configMap[e.symbol!] = e;
          }
        });
        MSXConstants.defaultCoinList.forEach((symbolName) {
          final config = configMap[symbolName];
          if (config != null) {
            configList.add(config);
          }
        });
      }
    } else {
      configList = spotConfigList.filter((element) {
        if (quotaBean.id == MSXQuotaItemIdEnum.usds.value) {
          return obtainUSDSCoinList().contains(element.quoteCurrency) && meetWithConfig(element);
        }
        if (quotaBean.id == MSXQuotaItemIdEnum.all.value) {
          return meetWithConfig(element);
        }

        if (quotaBean.id == MSXQuotaItemIdEnum.newest.value) {
          return meetWithConfig(element);
        }

        if (quotaBean.id == MSXQuotaItemIdEnum.btc.value ||
            quotaBean.id == MSXQuotaItemIdEnum.eth.value ||
            quotaBean.id == MSXQuotaItemIdEnum.usdt.value ||
            quotaBean.id == MSXQuotaItemIdEnum.att.value ||
            quotaBean.id == MSXQuotaItemIdEnum.bnb.value ||
            quotaBean.id == MSXQuotaItemIdEnum.bitci.value ||
            quotaBean.id == MSXQuotaItemIdEnum.matic.value) {
          bool isMargin = true;
          if (bizType == MSXBizType.lever) {
            isMargin = marginConfigList.any((marginBean) => marginBean.symbol == element.symbol);
          }
          return element.quoteCurrency?.toUpperCase() == quotaBean.name && meetWithConfig(element) && isMargin;
        }
        if (quotaBean.id == MSXQuotaItemIdEnum.etf.value) {
          return MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: element.symbol ?? '') != null &&
              meetWithConfig(element);
        }
        return element.plates?.contains(quotaBean.id!.toInt()) == true && meetWithConfig(element);
      }).toList();
      //非自选，进行权重排序
      configList.sort((a, b) {
        if (a.displayWeight == null && b.displayWeight == null) {
          return 0;
        } else if (a.displayWeight == null) {
          return 1;
        } else if (b.displayWeight == null) {
          return -1;
        } else {
          return b.displayWeight!.compareTo(a.displayWeight!);
        }
      });
    }

    var returnList = configList.map((e) {
      bool hadOptional = false;
      if (quotaBean.id != MSXQuotaItemIdEnum.optional.value) {
        hadOptional = userOptionalList?.any((oal) => oal.symbol == e.symbol) ?? false;
      }

      var baseCurrency = MSXCurrencyConfigRepository().getCurrencyConfig(currency: e.baseCurrency ?? '');
      var quoteCurrency = MSXCurrencyConfigRepository().getCurrencyConfig(currency: e.quoteCurrency ?? '');

      return MSXSpotQuotaListModel(
          symbol: e.symbol,
          quoteCurrency: e.quoteCurrency,
          baseCurrency: e.baseCurrency,
          weight: e.displayWeight,
          isOnLine: e.state == MSXSpotMarketState.online,
          isOptional: hadOptional,
          state: e.state?.value,
          displayLevel: e.displayLevel?.value,
          type: e.type,
          baseCurrencyDisplayName: baseCurrency?.displayName ?? e.baseCurrency?.toUpperCase(),
          quoteCurrencyDisplayName: quoteCurrency?.displayName ?? e.quoteCurrency?.toUpperCase(),
          stateTime: e.stateTime,
          nextStateTime: e.nextStateTime,
          nextState: e.nextState?.value,
          logo: baseCurrency?.logo,
          pricePrecision: e.pricePrecision,
          isListing: e.isListing == 1,
          listingStartTime: e.listingStartTime,
          listingEndTime: e.listingEndTime);
    }).toList();
    return Pair(isOptionalEmpty, returnList);
  }

  //获取tab内市场的所有行情数据
  Future<List<MSXSpotQuotaListModel>> getTabSymbolTickers(
      {required List<MSXSpotQuotaListModel> tabList, bool isToConverIn = true}) async {
    //行情数据
    final allTickerList = await MSXSpotRepository().tickers24hFromCache();
    //所有杠杆市场的配置
    final marginConfigList = MSXLeverMarketConfigRepository().getAllMarketConfig();

    final convertList = await convertInLists(tabList, allTickerList, isToConverIn: isToConverIn);
    for (var element in tabList) {
      var margin = marginConfigList.firstOrNullWhere((margin) => margin.symbol == element.symbol);
      var bean = convertList.firstOrNullWhere((convertBean) => convertBean.symbol == element.symbol);
      int pricePrecision =
          MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: bean?.symbol ?? '')?.pricePrecision ?? 0;
      element.close = bean?.price?.toDecimalString(minDigits: pricePrecision, scale: pricePrecision);
      element.closeIntentString = element.close?.toIndentString();
      element.realClose = bean?.price;
      element.convert = bean?.convert;
      element.cr = bean?.cr.isNullOrEmpty == true
          ? null
          : '${bean?.cr?.contains('-') == true ? '' : '+'}${stringToPercentValue(bean?.cr)}';
      element.realCr = bean?.cr;
      element.vol = bean?.vol;
      element.ratio = margin?.maxLeverage?.toString();
    }
    return tabList;
  }

  ///对传入的数据列表进行对应的排序,sortDefault:对默认列表是否进行权重排序
  Future<List<MSXSpotQuotaListModel>> sortSpotQuotaList(
      List<MSXSpotQuotaListModel> originList, MSXQuotaSortTypeEnum type, bool isOptionalSort,
      {bool sortDefault = true}) async {
    switch (type) {
      case MSXQuotaSortTypeEnum.none:
        if (isOptionalSort) {
          ///如果是自选，获取自选列表
          userOptionalList ??= await obtainOptionalList();
          var configList = <MSXSpotQuotaListModel>[];
          if (userOptionalList != null && userOptionalList!.isNotEmpty) {
            userOptionalList?.forEach((element) {
              var bean = originList.firstOrNullWhere((inBean) => inBean.symbol == element.symbol);
              if (bean != null && meetWithSpotQuotaBean(bean)) {
                configList.add(bean);
              }
            });
          } else {
            return originList;
          }
          return configList;
        } else {
          if (sortDefault) {
            originList.sort((a, b) {
              if (a.weight == null && b.weight == null) {
                return 0;
              } else if (a.weight == null) {
                return 1;
              } else if (b.weight == null) {
                return -1;
              } else {
                return b.weight!.compareTo(a.weight!);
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

  /// 修改收藏列表(上面的变体)
  Future<dynamic> add2SymbolStar({required List<String> symbols}) async {
    var postStr = symbols.joinToString(separator: ',');
    var result = await MSXRequest().post(path: '/ex/spot/account/symbol-star/edit', data: {'symbols': postStr, 'assetType': msxCryptoSpotAssetType});
    return result;
  }

  /// 修改收藏列表
  Future<dynamic> edit2SymbolStar({required List<MSXSpotSymbolStar?> symbols}) async {
    var postStr = symbols.map((e) => e?.symbol).joinToString(separator: ',');
    var result = await MSXRequest().post(path: '/ex/spot/account/symbol-star/edit', data: {'symbols': postStr, 'assetType': msxCryptoSpotAssetType});
    return result;
  }

  ///单条数据置顶功能
  Future setSingleDataTop(String symbol, {List<MSXSpotSymbolStar>? spotLastList}) async {
    if (MSXUserInfoManager().isLogin()) {
      if (spotLastList != null) {
        var result = await edit2SymbolStar(symbols: spotLastList);
        return result;
      } else {
        return;
      }
    } else {
      await MSXQuotaPrefs.setSingleDataTop(symbol);
    }
  }

  ///加入收藏/取消收藏，未登录时加入本地缓存，登录状态时请求接口 type:0 -> 存储 ; 1 -> 移除
  Future changeOptional(String symbol, {required int type}) async {
    if (MSXUserInfoManager().isLogin()) {
      if (type == 0) {
          await MSXSpotRepository().addSymbolStar(symbol: symbol);
      } else {
          await MSXSpotRepository().deleteSymbolStar(symbol: symbol);
      }
    } else {
       MSXQuotaPrefs.setSymbolOptional(symbol, type: type);
    }
  }

  ///获取收藏列表,未登录时获取的时本地缓存，登录时获取的时接口数据
  Future<List<MSXSpotSymbolStar>?> obtainOptionalList() async {
    if (MSXUserInfoManager().isLogin()) {
      final result = await MSXSpotRepository().getSymbolStar();

      final spotConfigList = MSXSpotMarketConfigRepository().getAllMarketConfig();

      var screenList = result?.filter((element) {
        var bean = MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: element.symbol ?? '');
        return bean != null && meetWithConfig(bean);
      }).toList();
      return screenList?.map((e) {
        return MSXSpotSymbolStar(
            id: e.id,
            symbolId: e.symbolId,
            symbol: e.symbol,
            isSelect: e.isSelect,
            contractType: e.contractType,
            symbolDisplayName: spotConfigList.firstOrNullWhere((element) => element.symbol == e.symbol)?.displayName,
            cnName: e.cnName,
            enName: e.enName);
      }).toList();
    } else {
      final result = <MSXSpotSymbolStar>[];
      final list = await MSXQuotaPrefs.getSymbolOptional();

      var screenList = list.filter((element) {
        var bean = MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: element);
        return bean != null && meetWithConfig(bean);
      }).toList();

      for (var element in screenList) {
        result.add(MSXSpotSymbolStar(symbol: element));
      }
      return result.map((e) {
        return MSXSpotSymbolStar(
            id: e.id,
            symbolId: e.symbolId,
            symbol: e.symbol,
            isSelect: e.isSelect,
            contractType: e.contractType,
            symbolDisplayName: MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: e.symbol ?? '')?.displayName,
            cnName: e.cnName,
            enName: e.enName);
      }).toList();
    }
  }

  ///更新合约市场（用于首次自选没有数据时，批量添加至自选）
  Future<bool> add2FuturesOptional(List<String> list) async {
    if (MSXUserInfoManager().isLogin()) {
      //更新合约自选列表
      await MSXFuturesQuotaRepo()
          .updateFuturesOptionalListService(typeApi: MSXKlineMarketType.uType.futuresTypeApi(), symbols: list);
    } else {
      var soList = list.map((e) => MSXOptionalFuturesSymbol(symbol: e, contractType: 'PERPETUAL')).toList();
       MSXFuturesQuotaPrefs.updateFuturesOptionalLists(soList);
    }
    return true;
  }

  ///更新现货市场（用于首次自选没有数据时，批量添加至自选）
  Future<bool> add2SpotOptional(List<String> list) async {
    if (MSXUserInfoManager().isLogin()) {
        //更新现货自选列表
        await add2SymbolStar(symbols: list);
    } else {
         MSXQuotaPrefs.updateSpotOptionalLists(list);
    }
    return true;
  }

  //获取现货板块列表的接口。RWA 现货传 assetType=1。
  Future<List<MSXPlatesModel>?> obtainPlateList({int? assetType}) async {
    final resultJson = await MSXRequest().get(
      path: "/ex/spot/market/public/plate",
      // 不传 assetType 会返回全部品种，币币默认传 0。
      queryParameters: {'assetType': assetType ?? msxCryptoSpotAssetType},
    );
    if (resultJson is List) {
      var list = resultJson.map((e) => MSXPlatesModel.fromJson(e)).toList();
      list.removeWhere((element) => element.plate == 'ETF');
      return list;
    }
    return [];
  }

  //获取现货板块列表的接口。RWA 现货传 assetType=1。
  Future<List<CexSpotPlate>?> obtainPlateListV2({int? assetType}) async {
    final result = await MSXRequest().get(
      path: "/ex/spot/market/public/plate/v2/list",
      // 不传 assetType 会返回全部品种，币币默认传 0。
      queryParameters: {'assetType': assetType ?? msxCryptoSpotAssetType},
    );
    if (result is List) {
      List<CexSpotPlate> values = result.map((e) => CexSpotPlate.fromJson(e)).toList();
      return values;
    }
    return [];
  }

  /// 更新现货/合约的自选市场
  Future<bool> updateOptionalLists(
    List<MSXSpotSymbolStar?>? spotLastList,
    List<MSXSpotSymbolStar?>? futuresLastList,
    List<MSXSpotSymbolStar?>? onChainLastList,
  ) async {
    if (MSXUserInfoManager().isLogin()) {
      if (spotLastList != null) {
        //更新现货自选列表
        await edit2SymbolStar(symbols: spotLastList);
      }
      if (futuresLastList != null) {
        var list = futuresLastList.map((e) => e?.symbol ?? '').toList();
        await MSXFuturesQuotaRepo()
            .updateFuturesOptionalListService(typeApi: MSXKlineMarketType.uType.futuresTypeApi(), symbols: list);
      }
      if (onChainLastList != null) {
        List<dynamic> data = [];
        onChainLastList.forEach((e) {
          Map<String, dynamic> map = {};
          map['chain'] = e?.onChainQuotaModel?.chain;
          map['address'] = e?.onChainQuotaModel?.contractAddress;

          data.add(map);
        });

        Map<String, dynamic> params = {'items': data};
        await MSXOnChainQuotaApi.editOptionalQuotaLists(params);
        favOnChainController.loadDatas();
      }
      return true;
    } else {
      if (spotLastList != null) {
        var list = spotLastList.map((e) => e?.symbol ?? '').toList();
         MSXQuotaPrefs.updateSpotOptionalLists(list);
      }
      if (futuresLastList != null) {
        var list = futuresLastList
            .map((e) => MSXOptionalFuturesSymbol(symbol: e?.symbol ?? '', contractType: e?.contractType))
            .toList();
         MSXFuturesQuotaPrefs.updateFuturesOptionalLists(list);
      }
      if (onChainLastList != null) {
        var list = onChainLastList.map((e) {
          return MSXOptionalSymbolCacheModel.fromQuotaModel(e!.onChainQuotaModel!);
        }).toList();
         MSXOnChainQuotaPrefs.updateOptionalList(list);
      }
      return true;
    }
  }

  Future<List<MSXSpotQuotaListModel>> obtainSymbolListForSearch() async {
    var spotConfigList = MSXSpotMarketConfigRepository().getAllMarketConfig();
    if (spotConfigList.isEmpty) {
      spotConfigList = await MSXSpotMarketConfigRepository().getSpotMarketConfigFromApi();
    }
    var configList = spotConfigList.filter((element) => meetWithConfigDisplaySearch(element)).toList();
    configList.sort((a, b) {
      if (a.displayWeight == null && b.displayWeight == null) {
        return 0;
      } else if (a.displayWeight == null) {
        return 1;
      } else if (b.displayWeight == null) {
        return -1;
      } else {
        return b.displayWeight!.compareTo(a.displayWeight!);
      }
    });
    var returnList = configList.map((e) {
      bool hadOptional = false;
      hadOptional = userOptionalList?.any((oal) => oal.symbol == e.symbol) ?? false;

      var baseCurrency = MSXCurrencyConfigRepository().getCurrencyConfig(currency: e.baseCurrency ?? '');
      var quoteCurrency = MSXCurrencyConfigRepository().getCurrencyConfig(currency: e.quoteCurrency ?? '');

      return MSXSpotQuotaListModel(
        symbol: e.symbol,
        quoteCurrency: e.quoteCurrency,
        baseCurrency: e.baseCurrency,
        weight: e.displayWeight,
        isOnLine: e.state == MSXSpotMarketState.online,
        isOptional: hadOptional,
        state: e.state?.value,
        displayLevel: e.displayLevel?.value,
        type: e.type,
        baseCurrencyDisplayName: baseCurrency?.displayName ?? e.baseCurrency?.toUpperCase(),
        quoteCurrencyDisplayName: quoteCurrency?.displayName ?? e.quoteCurrency?.toUpperCase(),
        stateTime: e.stateTime,
        nextStateTime: e.nextStateTime,
        nextState: e.nextState?.value,
        logo: baseCurrency?.logo,
      );
    }).toList();
    return returnList;
  }

  //展示在行情列表中的数据，要满足如下几点：
  // 1. state != DELISTED 非退市状态
  // 2. displayLevel == FULL
  // 3. displayWeight 从大到小排序
  bool meetWithConfig(MSXSpotMarketConfig? config) {
    return config?.state != MSXSpotMarketState.delisted &&
        config?.displayLevel != MSXSpotMarketDisplayLevel.none &&
        config?.displayLevel != MSXSpotMarketDisplayLevel.direct &&
        config?.displayLevel != MSXSpotMarketDisplayLevel.search;
  }

  // 尽显示DisplayLevel.search;
  bool meetWithConfigDisplaySearch(MSXSpotMarketConfig? config) {
    return config?.state != MSXSpotMarketState.delisted &&
        config?.displayLevel != MSXSpotMarketDisplayLevel.none &&
        config?.displayLevel != MSXSpotMarketDisplayLevel.direct &&
        config?.displayLevel == MSXSpotMarketDisplayLevel.search;
  }

  //在交易页面是否展示etf相关内容
  bool meetWithConfigForETF(MSXSpotMarketConfig? config) {
    return config?.state != MSXSpotMarketState.delisted && config?.displayLevel != MSXSpotMarketDisplayLevel.none;
  }

  bool meetWithSpotQuotaBean(MSXSpotQuotaListModel? config) {
    return config?.state != 'DELISTED' &&
        config?.displayLevel != 'NONE' &&
        config?.displayLevel != 'DIRECT' &&
        config?.displayLevel != 'SEARCH';
  }

  Future<List<MSXSpotQuotaListModel>> refreshFavoriteLists(
      List<MSXSpotQuotaListModel> list, MSXQuotaItemModel tabBean) async {
    userOptionalList = await obtainOptionalList();
    if (userOptionalList != null) {
      for (var e in list) {
        e.isOptional = userOptionalList?.firstOrNullWhere((fe) => fe.symbol == e.symbol) != null;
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

  List<String> obtainUSDSCoinList() {
    return ['usdt', 'tusd', 'pax', 'ausd', 'usdk', 'usdc', 'ust', 'jcusd', 'busd'];
  }
}

///行情页面的排序
enum MSXQuotaSortTypeEnum {
  none, //无任何排序，就按照权重来
  nameUp, //名称正序排序
  nameDown, //名称倒序排序
  volUp, //成交额从低到高
  volDown, //成交额从高到低
  lastUp, //最新价从低到高
  lastDown, //最新价从高到低
  crUp, //涨跌幅从低到高
  crDown //涨跌幅从高到低
}

enum MSXQuotaItemIdEnum {
  all('all.svg'),
  newest('newest.svg'),
  usds('usds.svg'),
  etf('etf.svg'),
  usdt('usdt.svg'),
  btc('btc.svg'),
  eth('eth.svg'),
  att('att.svg'),
  alts('alts.svg'),
  bk('bk.svg'),
  optional('optional.svg'), //自选

  //板块里面的tab
  bnb('bnb.svg'),
  bitci('bitci.svg'),
  matic('bitci.svg');

  const MSXQuotaItemIdEnum(this.value);

  final String value;

  static MSXQuotaItemIdEnum? fromString(dynamic value) =>
      MSXQuotaItemIdEnum.values.firstOrNullWhere((element) => element.value == value);
}

class MSXQuotaItemModel {
  String? name;
  String? id;
  String? plateCode;
  List<MSXQuotaItemModel>? subplates;
  final String? Function(BuildContext context)? i18nNameBuilder;

  MSXQuotaItemModel({this.name, this.id, this.i18nNameBuilder, this.subplates, this.plateCode});
}
