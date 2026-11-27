import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';

class MSXWalletSmallAssetsJuRepository {
  String baseUrl = "/ex/spot/balance";

  /// 获取小额资产列表(用于兑换JU)
  static const String _smallAssetsExchangeList =
      '/ex/instant-swap/minor/assets';

  /// 获取小额资产兑换Ju记录
  static const String _smallAssetsExchangeRecords = '/ex/instant-swap/orders';

  /// 获取小额资产兑换JU
  static const String _smallAssetsExchange = '/ex/instant-swap/order';

  /// 获取小额资产兑换JU状态 /ex/instant-swap/order/{id}
  static const String _smallAssetsExchangeStatus = '/ex/instant-swap/order/';

  static Future<MSXSmallAssetToJuListModel?> smallAssetsExchangeLit({
    String? convert,
  }) async {
    final result = await MSXRequest().get(
      path: _smallAssetsExchangeList,
    );
    if (result == null) {
      return null;
    }
    return MSXSmallAssetToJuListModel.fromJson(result);
  }

  static Future<String> smallAssetsExchange(List<int> currenyIdList) async {
    final result = await MSXRequest().post(path: _smallAssetsExchange, data: {
      'currencyIdList': currenyIdList,
    });
    return result;
  }

  /// 获取小额资产兑换JU状态
  static Future<bool?> smallAssetsExchangeStatus(String id) async {
    final result = await MSXRequest().get(
      path: '$_smallAssetsExchangeStatus$id',
      routeTemplate: '$_smallAssetsExchangeStatus:id',
    );
    if (result == null) {
      return null;
    }
    return result;
  }


  /// 兑换记录分页。[request] 仅用于测试注入，默认使用全局请求单例。
  /// 接口返回空响应或缺少 items 时返回 null，由调用方按「没有数据」处理，不再抛出空指针。
  static Future<List<MSXSmallAssetToJuExchangeRecord>?> smallAssetsExchangeRecords({
    required int pageIndex, required int pageSize,
    MSXRequest? request,
  }) async {
    final result = await (request ?? MSXRequest()).get(path: _smallAssetsExchangeRecords,
    queryParameters: {
      'pageIndex' : pageIndex,
      'pageSize' : pageSize,
    });
    if (result is! Map) {
      return null;
    }
    final items = result['items'];
    if (items is! List) {
      return null;
    }
    return items
        .map((e) => MSXSmallAssetToJuExchangeRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
