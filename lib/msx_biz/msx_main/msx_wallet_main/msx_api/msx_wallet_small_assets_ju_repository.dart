

import 'package:flutter/cupertino.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_to_ju_model.dart';

class MSXWalletSmallAssetsJuRepository {
  String baseUrl = "/ex/spot/balance";

  /// 获取小额资产列表(用于兑换JU)
  static const String _smallAssetsToJuList = '/ex/instant-swap/minor/assets';
  /// 获取小额资产兑换Ju记录
  static const String _smallAssetsToJuRecords = '/ex/instant-swap/orders';
  /// 获取小额资产兑换JU
  static const String _smallAssetsToJu = '/ex/instant-swap/order';
  /// 获取小额资产兑换JU状态 /ex/instant-swap/order/{id}
  static const String _smallAssetsToJuStatus = '/ex/instant-swap/order/';


  static Future<MSXSmallAssetToJuListModel?> smallAssetsToJuLit({
    String? convert,
  }) async {
    final result = await MSXRequest().get(path: _smallAssetsToJuList,);
    if (result == null) {
      return null;
    }
    return MSXSmallAssetToJuListModel.fromJson(result);
  }

  static Future<String> smallAssetsToJu(List<int> currenyIdList) async {
    final result = await MSXRequest().post(path: _smallAssetsToJu,
    data: {
      'currencyIdList' : currenyIdList,
    });
    return result;
  }

  /// 获取小额资产兑换JU状态
  static Future<bool?> smallAssetsToJuStatus(String id) async {
    final result = await MSXRequest().get(path: '$_smallAssetsToJuStatus$id',);
    if (result == null) {
      return null;
    }
    return result;
  }


  static Future<List<MSXSmallAssetToJuExchangeRecord>?> smallAssetsToJuRecords({
    required int pageIndex, required int pageSize,
  }) async {
    final result = await MSXRequest().get(path: _smallAssetsToJuRecords,
    queryParameters: {
      'pageIndex' : pageIndex,
      'pageSize' : pageSize,
    });
    List<dynamic>? items = result['items'];
    return items?.map((e) => MSXSmallAssetToJuExchangeRecord.fromJson(e)).toList();
  }



}
