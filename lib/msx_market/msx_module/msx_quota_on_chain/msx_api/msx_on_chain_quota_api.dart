import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_model/msx_latest_trade_model.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_chain_list_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_fav_recommend_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_plate_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_on_chain_pres.dart';
import 'package:k_chart/entity/pair.dart';

import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';

class MSXOnChainQuotaApi {
  /// 获取链列表
  static Future<List<MSXChainListModel>?> getChainList() async {
    // try {
    //   final resultJson = await MSXRequest().get(
    //     path: '/cedefi/public/api/ex/chain/list',
    //     isBehaviorTracker: true,
    //   );
    //   var items = resultJson['items'];
    //   if (items is List) {
    //     var list =
    //     items.map((e) => MSXChainListModel.fromJson(e)).toList();
    //     return list;
    //   }
    // } catch (e) {
    // }
    return null;
  }

  /// 获取榜单列表
  static Future<List<MSXChainPlateModel>?> getPlateList() async {
    // try {
    //   final resultJson = await MSXRequest().get(
    //     path: '/cedefi/public/api/ex/market/customRanking/list',
    //     isBehaviorTracker: true,
    //   );
    //   if (resultJson is List) {
    //     var list =
    //     resultJson.map((e) => MSXChainPlateModel.fromJson(e)).toList();
    //     return list;
    //   }
    // } catch (e) {
    // }
    return null;
  }

  ///获取列表的接口
  ///ex: /cedefi/public/api/ex/market/token
  ///v2: /cedefi/public/api/ex/market/customRankingCoin/list
  /// 自定义板块需求中替换为新接口
  /// 与旧接口区别：新接口支持所有自定义的榜单作为入参，并且在代币列表的排序中后端修改了逻辑
  static Future<MSXOnChainQuotaList?> getQuotaLists(
    Map<String, dynamic> params, {
    CancelToken? cancelToken,
  }) async {
    // try {
    //   params['timezone'] = timeZoneSettingController.timezone;
    //   final resultJson = await MSXRequest().get(
    //     path: '/cedefi/public/api/ex/market/customRankingCoin/list',
    //     queryParameters: params,
    //     cancelToken: cancelToken,
    //   );
    //   return MSXOnChainQuotaList.fromJson(resultJson);
    // } catch (e) {}
    return null;
  }

  /// 搜索列表的接口
  /// Pair.first 返回参数对应的KeyWord，用于业务逻辑判断是否需要更新数据
  static Future<Pair<String, MSXOnChainQuotaList?>> searchLists(
      Map<String, dynamic> params) async {
    // try {
    //   final resultJson = await MSXRequest().getOnChainSearch(
    //       path: '/cedefi/public/api/ex/market/token/search',
    //       queryParameters: params);
    //   Uri uri = Uri.parse(resultJson.first.toString());
    //   String keyword = uri.queryParameters['keyword'] ?? '';
    //   return Pair(keyword, MSXOnChainQuotaList.fromJson(resultJson.second));
    // } catch (e) {}

    return Pair('', null);
  }

  //获取币种详情数据
  static Future<MSXOnChainTokenDetailModel?> getTokenDetail(
      String chain, String symbol, String address) async {
    // try {
    //   Map<String, dynamic> data = {};
    //   data['chain'] = chain;
    //   data['symbol'] = symbol;
    //   data['address'] = address;
    //   data['timezone'] = timeZoneSettingController.timezone;
    //   final resultJson = await MSXRequest().get(
    //     path: '/cedefi/public/api/ex/market/token/detail',
    //     queryParameters: data,
    //     isBehaviorTracker: true,
    //   );
    //   if (resultJson is Map) {
    //     return MSXOnChainTokenDetailModel.fromJson(resultJson);
    //   }
    // } catch (e) {
    //   rethrow;
    // }

    return null;
  }

  //获取币种k线
  static Future<List<MSXSpotKline>?> getTokenKline(
    String address,
    String interval,
    int? endTime,
    int? beginTime,
    int timezone,
  ) async {
    // try {
    //   Map<String, dynamic> data = {};
    //
    //   data['baseAddress'] = address;
    //   data['interval'] = interval;
    //   if ((endTime ?? 0) > 0) {
    //     data['endTime'] = endTime;
    //   }
    //   if ((beginTime ?? 0) > 0) {
    //     data['beginTime'] = beginTime;
    //   }
    //   data['timezone'] = timezone;
    //
    //   final resultJson = await MSXRequest().get(
    //       path: '/cedefi/public/api/ex/market/kline', queryParameters: data);
    //   if (resultJson is List) {
    //     // return resultJson.map((e) => KLineEntity.fromOnChainJson(e)).toList();
    //     return resultJson.map((e) {
    //       return MSXSpotKline.fromJson(
    //         e,
    //         symbol: address,
    //         interval: interval,
    //       );
    //     }).toList();
    //   }
    // } catch (e) {
    // }

    return null;
  }

  //获取最近成交
  static Future<List<MSXLatestTradeModel>?> getLatestTrade(
    String chain,
    String address,
  ) async {
    // try {
    //   Map<String, dynamic> data = {};
    //   data['chain'] = chain;
    //   data['address'] = address;
    //
    //   final resultJson = await MSXRequest().get(
    //       path: '/cedefi/public/api/ex/market/token/latestTrade',
    //       queryParameters: data);
    //   if (resultJson is List) {
    //     return resultJson.map((e) => MSXLatestTradeModel.fromJson(e)).toList();
    //   }
    // } catch (e) {}

    return null;
  }

  ///********* 自选相关接口 - start ********/
  /// 获取自选列表的接口
  static Future<List<MSXOnChainQuotaModel>?> getOptionalQuotaLists(
      Map<String, dynamic> params) async {
    // try {
    //   params['timezone'] = timeZoneSettingController.timezone;
    //   final resultJson = await MSXRequest().get(
    //       path: '/cedefi/private/api/ex/market/token/watchlist',
    //       queryParameters: params);
    //   if (resultJson is List) {
    //     var list =
    //     resultJson.map((e) => MSXOnChainQuotaModel.fromJson(e)).toList();
    //     return list;
    //   }
    // } catch (e) {
    // }

    return null;
  }

  /// 编辑自选列表接口
  static Future<bool> editOptionalQuotaLists(Map<String, dynamic> data) async {
    // try {
    //   final resultJson = await MSXRequest().put(
    //       path: '/cedefi/private/api/ex/market/token/watchlist/setmulti',
    //       data: data);
    //   return resultJson['code'] == 1;
    // } catch (e) {
    // }

    return false;
  }

  /// 批量添加自选
  static Future<bool> addOptionList(Map<String, dynamic> data) async {
    // try {
    //   await MSXRequest().put(
    //     path: '/cedefi/private/api/ex/market/token/watchlist/addBatch',
    //     data: data,
    //   );
    //   return true;
    // } catch(e) {
    // }
    return false;
  }

  /// 编辑自选接口（单个代币添加或者删除）
  static Future<bool> editOptionalQuota(Map<String, dynamic> data) async {
    // try {
    //   await MSXRequest()
    //       .post(path: '/cedefi/private/api/ex/market/token/watch', data: data);
    //   return true;
    // } catch (e) {
    //   return false;
    // }
    return false;
  }

  /// 获取推荐自选代币，没有用户自选数据时显示推荐的代币
  static Future<List<MSXOnChainFavRecommendModel>> getOptionRecommend() async {
    // try {
    //   Map<String, dynamic> params = {};
    //   params['timezone'] = timeZoneSettingController.timezone;
    //   params['isApp'] = true;
    //   final resultJson = await MSXRequest().get(
    //     path: '/cedefi/public/api/ex/market/token/watchlist/recommend',
    //     queryParameters: params,
    //   );
    //   List<MSXOnChainFavRecommendModel> items = [];
    //   if (resultJson is List) {
    //     items = resultJson.map((e) => MSXOnChainFavRecommendModel.fromJson(e)).toList();
    //   }
    //   return items;
    // } catch (e) {
    // }
    return [];
  }

  /// 批量获取代币详情，detail接口的批处理接口
  /// 1. 保持行情逻辑统一，使用MSXOnChainQuotaModel接收数据
  /// 2. 接口实际返回的也只有MSXOnChainQuotaModel相关字段
  static Future<List<MSXOnChainQuotaModel>?> getBatchQuotaLists({
    required Map<String, dynamic> params,
    CancelToken? cancelToken,
  }) async {
    // try {
    //   params['timezone'] = timeZoneSettingController.timezone;
    //   final resultJson = await MSXRequest().post(
    //     path: '/cedefi/public/api/ex/market/token/detail/batch',
    //     data: params,
    //     cancelToken: cancelToken,
    //   );
    //   if (resultJson is List) {
    //     var list =
    //     resultJson.map((e) => MSXOnChainQuotaModel.fromJson(e)).toList();
    //     return list;
    //   }
    // } catch (e) {
    // }

    return null;
  }
  ///********* 自选相关接口 - end ********/

  /// 默认代币，字段值固定写死，字段有限使用时需考虑已赋值字段是否满足业务场景，目前已使用场景如下：
  /// 1. detail接口返回506错误码，找不到代币时使用默认代币展示，changeSymbol函数入参这个三个赋值的字段进行切换
  /// 2. 交易页面默认显示代币请求兜底
  static MSXOnChainQuotaModel getDefaultSymbol() {
    return MSXOnChainQuotaModel(
      symbol: 'USDT',
      chain: 'juchain',
      contractAddress: '0xc8e19C19479a866142B42fB390F2ea1Ff082E0D2',
    );
  }

  /// 获取用户上一次操作的代币，进入交易页面默认展示使用
  /// sp有值：使用sp保存的值
  /// sp没有值：JuChain热门五分钟的第一个代币
  static Future<MSXOnChainQuotaModel> getUserSpSymbol() async {
    Map<dynamic, dynamic>? cache = await MSXOnchainTradePrefs.getOnchainTradeSymbol();
    String address = cache?['address'] ?? '';
    if (cache != null && address.isNotEmpty) {
      return MSXOnChainQuotaModel(
        symbol: cache['symbol'],
        chain: cache['chain'],
        contractAddress: address,
      );
    }
    MSXOnChainQuotaModel? first;
    Map<String, dynamic> map = {};
    map['pageNum'] = 1;
    map['pageSize'] = 10;
    map['chain'] = MSXListChainType.juChain.chainName;
    map['type'] = MSXListType.hot.name;
    map['interval'] = MSXOnChainInterval.minute5.key;
    MSXOnChainQuotaList? result = await MSXOnChainQuotaApi.getQuotaLists(map);
    if (result?.items?.isNotEmpty ?? false) {
      first = result?.items?.first;
    }
    if (first != null) {
      return MSXOnChainQuotaModel(
        symbol: first.symbol,
        chain: first.chain,
        contractAddress: first.contractAddress,
      );
    }
    return getDefaultSymbol();
  }
}
