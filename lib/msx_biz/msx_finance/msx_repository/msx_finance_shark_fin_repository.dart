import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_model/msx_shark_fin_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';

class MSXFinanceSharkFinRepository {
  /// api 路径
  String get _productPath => '/ex/spot/balance/public/finance/product';

  /// 获取理财产品列表
  String get _productList => '$_productPath';
  // 获取鲨鱼鳍年化区间
  String get _apyRange => '$_productPath/shark/apy';
  // 获取鲨鱼鳍
  String get _sharkDetail => '$_productPath/shark/detail';
  // 自动续投
  String get _isReInvest => "/ex/spot/order/finance/re-subscribe";
  String get _reInvest => "/ex/spot/order/finance/re-invest-shark-fin";

  /// 产品列表
  /// @param status 鲨鱼鳍的产品状态：PENDING（运行前），ONGOING，CLOSED
  Future<List<MSXFinanceProductGroup>> getProducts({
    required String status,
  }) async {
    var params = {
      "categories": "COMBO",
      "financeProductType": "SHARK_FIN",
      "limit": -1,
      "status": status,
    };
    final result = await MSXRequest().get(path: _productList, queryParameters: params);
    try {
      final list = (result["items"] as List).map((e) => MSXFinanceProductGroup.fromMap(e)).toList();
      return list;
    } catch (e) {
      return Future.value([]);
    }
  }

  /// 获取鲨鱼鳍年化区间
  Future<MSXSharkApyRange?> getApyRange() async {
    final result = await MSXRequest().get(path: _apyRange);
    try {
      final model = MSXSharkApyRange.fromMap(result);
      return model;
    } catch (e) {
      return null;
    }
  }

  /// 获取鲨鱼鳍
  Future<List<MSXSharkDetail>> getSharkDetail(String ids) async {
    var params = {"productIdMergeIds": ids};
    final result = await MSXRequest().get(path: _sharkDetail, queryParameters: params);
    try {
      final list = (result as List).map((e) => MSXSharkDetail.fromMap(e)).toList();
      return list;
    } catch (e) {
      return Future.value([]);
    }
  }

  // 是否自动续投
  Future getReinvest({
    required String productId,
    // required Function(String) errorHandler,
  }) async {
    var params = {
      "productId": productId,
    };
    final result = await MSXRequest().get(
      path: _isReInvest,
      queryParameters: params,
      apiErrorHandler: (error) {
        // errorHandler(error.mc);
        return true;
      },
    );
    return result;
  }

  // 开启/关闭自动续投
  Future postReinvest({
    required bool reInvest,
    required String positionId,
    required String productId,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    var params = {
      "enabled": reInvest,
      "positionId": positionId,
      "productId": productId,
    };
    final result = await MSXRequest().post(
      path: _reInvest,
      data: params,
      apiErrorHandler: apiErrorHandler,
    );
    return result;
  }
}
