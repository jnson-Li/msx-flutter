import 'package:dartx/dartx.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_repository/msx_copy_repository.dart';

///现货跟单的网络类
class MSXCopySpotRepository extends MSXCopyRepository {
  /*-----------------带单分润相关接口 start------------------------------*/

  /*-----------------带单分润相关接口 end------------------------------*/

  /*-----------------跟/带单员主页相关接口 start------------------------------*/




  /// 我的带单/带单员主页 - 交易偏好
  /// [accountId] 交易员accountId
  /// [days] 7:近7天;30:近30天;90:近90天;180:近180天;
  @override
  Future<List<MSXLeaderSymbolPreferModel>?> getLeaderSymbolPrefer(
      {required int accountId, int? days}) async {
    var queryParameters = {'accountId': accountId, 'days': days};
    queryParameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest().get(
        path: '${balanceUrl}public/copy-trade/leader-trading-prefer',
        queryParameters: queryParameters);
    if (result is List) {
      return result.map((element) => MSXLeaderSymbolPreferModel.fromMap(element)).toList();
    } else {
      return null;
    }
  }

  /// 带单员主页 - 跟随者
  /// [accountId]	交易员帐号
  @override
  Future<MSXFollowersPaging?> getPublicLeaderFollowers(
      {String? direction, int? id, int? limit, int? accountId}) async {
    var queryParameters = {
      'direction': direction,
      'id': id,
      'limit': limit,
      'accountId': accountId
    };
    queryParameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest().get(
        path: '${accountUrl}public/copy-trade/leader-followers', queryParameters: queryParameters);
    return result == null ? null : MSXFollowersPaging.fromMap(result);
  }

  /// 我的带单 - 跟随者
  @override
  Future<MSXFollowersPaging?> getLeaderFollowers({String? direction, int? id, int? limit}) async {
    var queryParameters = {'direction': direction, 'id': id, 'limit': limit};
    queryParameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest()
        .get(path: '${accountUrl}copy-trade/leader-followers', queryParameters: queryParameters);
    return result == null ? null : MSXFollowersPaging.fromMap(result);
  }

  /// 我的带单 - 移除跟单员
  @override
  Future<bool?> removeFollower({required int followerAccountId}) async {
    final parameters = {'followerAccountId': followerAccountId};
    final result = await MSXRequest()
        .post(path: '${accountUrl}copy-trade/remove-follower', queryParameters: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 我的跟单 - 跟单数据
  @override
  Future<MSXFollowerDetailModel?> getFollowerDetail() async {
    final result = await MSXRequest().get(path: '${balanceUrl}copy-trade/follow-detail');
    return result == null ? null : MSXFollowerDetailModel.fromMap(result);
  }

  /// 我的跟单 - 我的带单员
  /// [type] 查询类型,1:当前跟随,2:历史跟随
  @override
  Future<MSXLeadersPaging?> getMyLeaders(
      {String? direction, int? id, int? limit, required int type}) async {
    var queryParameters = {'direction': direction, 'id': id, 'limit': limit, 'type': type};
    queryParameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest()
        .get(path: '${accountUrl}copy-trade/my-leaders', queryParameters: queryParameters);
    return result == null ? null : MSXLeadersPaging.fromMap(result);
  }

  /// 带单员主页 - 空位提醒/取消空位提醒
  /// [leaderAccountId] 带单员账号
  /// [remind] 是否空位提醒
  @override
  Future<bool?> vacancyRemind({required int leaderAccountId, required bool remind}) async {
    final parameters = {
      'leaderAccountId': leaderAccountId,
      'remind': remind,
    };
    final result =
        await MSXRequest().post(path: '${accountUrl}copy-trade/vacancy-remind', data: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 我的跟单 - 跟单设置查询
  @override
  Future<bool?> getFollowerSettings() async {
    final result = await MSXRequest().get(path: '${accountUrl}copy-trade/follower-settings');
    return result == null ? null : result['autoUnfollowSpot'];
  }

  /// 我的带单 - 带单设置 - 获取带单员设置
  @override
  Future<MSXCopyTradeUserSettingsModel?> getLeaderSettings() async {
    final result = await MSXRequest().get(path: '${accountUrl}copy-trade/leader-settings');
    return result == null ? null : MSXCopyTradeUserSettingsModel.fromSpotMap(result);
  }

  /// 跟单交易对下拉列表
  @override
  Future<List<String>?> getSymbolList() async {
    final result = await MSXRequest().get(path: '${marketUrl}public/symbol/copy-trade');
    if (result is List) {
      final list = result.map((e) => MSXSpotMarketConfig.fromJson(e)).toList();
      return list.mapNotNull((element) => element.symbol).toList();
    } else {
      return null;
    }
  }

  /// 我的带单 - 带单设置 - 修改带单员设置
  @override
  Future<bool?> leaderSetting({
    bool? displayEquity,
    bool? displayPosition,
    bool? openLeader,
    String? labelIds,
    String? intro,
    String? symbols,
  }) async {
    var parameters = {
      'displayEquity': displayEquity,
      'displayQuantity': displayPosition,
      'labelIds': labelIds,
      'leaderIntro': intro,
      'openLeader': openLeader,
      'symbols': symbols,
    };
    parameters.removeWhere((key, value) => value == null);
    final result =
        await MSXRequest().post(path: '${accountUrl}copy-trade/leader-settings', data: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 我的跟单 - 跟单设置 - 自动取消现货跟单
  @override
  Future<bool?> autoCancelFollow({required bool autoUnfollow}) async {
    final result = await MSXRequest().post(
        path: '${accountUrl}copy-trade/auto-cancel-follow',
        queryParameters: {'autoUnfollowSpot': autoUnfollow});
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 我的跟单/我的带单 - 止盈止损
  @override
  Future<bool?> stopProfitLoss({
    required String symbol,
    required int orderId,
    required String triggerPriceType,
    String? triggerProfitPrice,
    String? triggerStopPrice,
    bool? leaderOrder,
  }) async {
    var parameters = {
      'symbol': symbol,
      'leaderOrderId': orderId,
      'triggerProfitPrice': triggerProfitPrice,
      'triggerStopPrice': triggerStopPrice,
    };
    parameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest()
        .post(path: '${orderUrl}copy-trade/order/stop-profit-loss', data: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 我的跟单/我的带单 - 卖出
  /// [leaderOrderId] 现货：跟单传leaderOrderId，带单传orderId
  @override
  Future<bool?> sell(
      {required int leaderOrderId, required String symbol, bool? leaderOrder}) async {
    final parameters = {
      'leaderOrderId': leaderOrderId,
      'symbol': symbol,
    };
    final result =
        await MSXRequest().post(path: '${orderUrl}copy-trade/order/sell', queryParameters: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 我的跟单/我的带单/主页面 -全部卖出/一键卖出
  /// [leaderOrder] 是否带单:true 带单,false 跟单
  /// [symbol] 交易对，不传表示卖出所有交易对
  @override
  Future<bool?> sellAll(
      {required bool leaderOrder, String? symbol, String? closeLongShortType}) async {
    var parameters = {
      'symbol': symbol,
      'leaderOrder': leaderOrder,
    };
    parameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest()
        .post(path: '${orderUrl}copy-trade/order/sell-all', queryParameters: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 我的跟单 - 结束
  @override
  Future<bool?> close({required int leaderOrderId, required String symbol}) async {
    final parameters = {
      'leaderOrderId': leaderOrderId,
      'symbol': symbol,
    };
    final result = await MSXRequest()
        .post(path: '${orderUrl}copy-trade/order/close', queryParameters: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 我的跟单 - 全部结束
  @override
  Future<bool?> closeAll({required String symbol}) async {
    final parameters = {
      'symbol': symbol,
    };
    final result = await MSXRequest()
        .post(path: '${orderUrl}copy-trade/order/close-all', queryParameters: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

/*-----------------跟/带单员主页相关接口 end------------------------------*/

/*-----------------关注相关接口 start------------------------------*/

  /// 带单员主页 - 跟单员是否已跟随/订阅空位提醒/关注带单员
  @override
  Future<MSXFollowRelationModel?> getFollowRelation({required int leaderAccountId}) async {
    final result = await MSXRequest().get(
        path: '${accountUrl}copy-trade/follow-relation',
        queryParameters: {'leaderAccountId': leaderAccountId});
    return result != null ? MSXFollowRelationModel.fromMap(result) : null;
  }

  /*-----------------关注相关接口 end------------------------------*/

/*-----------------跟单主页相关接口 start------------------------------*/

  /// 交易员最高等级接口
  /// （交易员等级级别，交易员等级名称，分润比例）
  @override
  Future<MSXLeaderLevelModel?> getLeaderHighestLevel() async {
    final resultJson =
        await MSXRequest().get(path: "${accountUrl}public/copy-trade/leader-highest-level");
    return resultJson == null ? null : MSXLeaderLevelModel.fromSpotMap(resultJson);
  }

  ///查询当前用户正在跟随的交易员id
  @override
  Future<List<String>> getFollowingTraderList() async {
    if (MSXUserInfoManager().isLogin()) {
      final resultJson = await MSXRequest().get(path: "${accountUrl}copy-trade/leaders");
      if (resultJson is List) {
        return resultJson.map((e) => e.toString()).toList();
      }
    } else {
      return [];
    }
    return [];
  }

  /// 交易员列表
  @override
  Future<MSXSquareLeaderListModel?> getLeaderList(
      {bool? canFollow, //是否可跟随
      int? days, //近N天
      String? id,
      int limit = 20,
      MSXSortDirection? sortDirection, //排序方向
      String? nickName, //昵称搜索
      MSXSortType? sortType, //排序方式
      MSXCopyTradeSotType? copyTradeSotType, //精英过滤分类排序
      bool? elite //是否按精英条件过滤
      }) async {
    Map<String, dynamic> params = {};
    canFollow?.let((self) => params['canFollow'] = self);
    days?.let((self) => params['days'] = self);
    nickName?.let((self) => params['nickName'] = self);
    id?.let((self) => params['id'] = self);
    sortDirection?.let((self) => params['sortDirection'] = self.value);
    sortType?.let((self) => params['sortType'] = self.value);
    copyTradeSotType?.let((self) => params['sortType'] = self.value);
    elite?.let((self) => params['elite'] = self);
    params['limit'] = limit;
    final resultJson = await MSXRequest()
        .get(path: "${accountUrl}public/copy-trade/leader-list", queryParameters: params);
    return resultJson == null ? null : MSXSquareLeaderListModel.fromJson(resultJson);
  }

/*-----------------跟单主页相关接口 end------------------------------*/

/*-----------------跟单配置相关接口 start------------------------------*/

  ///跟单员的跟单配置（跟单设置的阀值）
  /// 现货不用传leaderAccountId
  @override
  Future<MSXLeaderRelConfigModel?> leaderRelConfig({String? leaderAccountId}) async {
    final resultJson = await MSXRequest().get(
      path: "${accountUrl}copy-trade/follow-global-config",
    );
    return resultJson == null
        ? null
        : MSXLeaderRelConfigModel.fromJson(resultJson, copyTradeType: MSXCopyTradeType.spot);
  }

  @override
  Future<Pair<int, String?>> getBalanceAndPrecision() async {
    String coinName = 'usdt';
    final coinConfig = MSXCurrencyConfigRepository().getCurrencyConfig(currency: coinName);
    int maxPrecision = coinConfig?.maxPrecision ?? 2;

    final result = await MSXSpotTradeRepository().getCoinAmount(coinName: [coinName]);

    String? usdtBalance = result?.assets
        ?.firstOrNullWhere((element) {
          return element.currency == coinName;
        })
        ?.availableAmount
        ?.toDecimalString(scale: maxPrecision, isNeedGroupSeparator: false)
        ?.doubleSubmit();

    return Pair(maxPrecision, usdtBalance);
  }

  @override
  Future<MSXFollowLeaderConfigSpotModel?> followLeaderConfig({String? leaderAccountId}) async {
    final resultJson = await MSXRequest().get(
        path: "${accountUrl}copy-trade/follow-leader-config",
        queryParameters: {'leaderAccountId': leaderAccountId});
    return resultJson == null ? null : MSXFollowLeaderConfigSpotModel.fromJson(resultJson);
  }

  @override
  Future cancelFollow({String? leaderAccountId}) async {
    final resultJson = await MSXRequest()
        .post(path: "${accountUrl}copy-trade/cancel-follow?leaderAccountId=$leaderAccountId");
    return resultJson;
  }

  @override
  Future follow(
      {required String leaderAccountId,
      List<String>? symbols,
      MSXFollowDirection? followDirection,
      String? followLoss,
      MSXFollowType? followType,
      String? followVal,
      MSXStopLossOperate? stopLossOperate,
      String? stopProfitRate,
      String? stopLossRate,
      bool? autoFollowSymbol}) async {
    Map<String, dynamic> params = {
      'leaderAccountId': leaderAccountId,
      'symbols': symbols?.join(','),
      'followDirection': followDirection?.value,
      'followLoss': followLoss,
      'followType': followType?.value,
      'followVal': followVal,
      'followLossOperate': stopLossOperate?.value,
      'triggerProfitRate': stopProfitRate,
      'triggerStopRate': stopLossRate,
      'autoFollowSymbol': autoFollowSymbol,
    };
    final resultJson = await MSXRequest().post(path: '${accountUrl}copy-trade/follow', data: params);
    return resultJson;
  }

/*-----------------跟单配置相关接口 end------------------------------*/

  @override
  Future<MSXMyFollowProfitSpotModel?> getProfitStats() async {
    final resultJson = await MSXRequest().get(path: "${balanceUrl}copy-trade/profit-stats");
    return resultJson == null ? null : MSXMyFollowProfitSpotModel.fromJson(resultJson);
  }

  @override
  Future<List<MSXCopyTradeOrderModel>?> getCurFollowerOrder({String? symbol, int? type}) {
    // TODO: implement getCurFollowerOrder
    throw UnimplementedError();
  }

  @override
  Future<List<MSXCopyTradeOrderModel>?> getCurLeaderOrder({String? symbol, int? type}) {
    // TODO: implement getCurLeaderOrder
    throw UnimplementedError();
  }

  @override
  Future<List<MSXCopyTradeOrderModel>?> getFollowerOrderList({String? symbol, int? type}) {
    // TODO: implement getFollowerOrderList
    throw UnimplementedError();
  }

  @override
  Future<MSXCopyTradeOrderPaging?> getHisFollowerOrder(
      {String direction = 'NEXT', int? id, int limit = 10, String? symbol}) {
    // TODO: implement getHisFollowerOrder
    throw UnimplementedError();
  }

  @override
  Future<MSXCopyTradeOrderPaging?> getHisLeaderOrder(
      {String direction = 'NEXT', int? id, int limit = 10, String? symbol}) {
    // TODO: implement getHisLeaderOrder
    throw UnimplementedError();
  }

  @override
  Future<List<MSXCopyTradeOrderModel>?> getLeaderOrderList({String? symbol, int? type}) {
    // TODO: implement getLeaderOrderList
    throw UnimplementedError();
  }

  @override
  Future<List<MSXCopyTradeOrderModel>?> getPublicLeaderOrderPage(
      {int? leaderAccountId, String? symbol, int? type}) {
    // TODO: implement getPublicLeaderOrderPage
    throw UnimplementedError();
  }
}
