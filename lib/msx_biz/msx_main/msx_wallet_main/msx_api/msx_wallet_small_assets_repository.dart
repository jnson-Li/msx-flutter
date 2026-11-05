import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';

class MSXWalletSmallAssetsRepository {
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

  static Future<MSXSmallAssetExchangeListModel?> smallAssetsExchangeLit({
    String? convert,
  }) async {
    final result = await MSXRequest().get(
      path: _smallAssetsExchangeList,
    );
    if (result == null) {
      return null;
    }
    return MSXSmallAssetExchangeListModel.fromJson(result);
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
    );
    if (result == null) {
      return null;
    }
    return result;
  }

  static Future<List<MSXSmallAssetExchangeRecord>?> smallAssetsExchangeRecords({
    required int pageIndex,
    required int pageSize,
  }) async {
    final result = await MSXRequest()
        .get(path: _smallAssetsExchangeRecords, queryParameters: {
      'pageIndex': pageIndex,
      'pageSize': pageSize,
    });
    List<dynamic>? items = result['items'];
    return items?.map((e) => MSXSmallAssetExchangeRecord.fromJson(e)).toList();
  }
}
