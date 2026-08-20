import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

abstract class MSXCopyRepository {
  final String accountUrl = '/ex/spot/account/';
  final String balanceUrl = '/ex/spot/balance/';
  final String orderUrl = '/ex/spot/order/';
  final String marketUrl = '/ex/spot/market/';

  final String userUrl = '/ex/future-u/user/';
  final String tradeUrl = '/ex/future-u/trade/';
  final String uaapiUserUrl = '/ex/user/user/';
  final String ctUrl = '/ex/future-u/ct/';

  /// 上传文件
  String get _uploadFile => '${userUrl}common/upload-private';

  /// 用户中心的上传文件
  String get _uploadFileUserCenter => '/ex/user/file/upload';

  /// 上传头像
  String get _setHeadImg => '${uaapiUserUrl}sub-account/head-img';

  /// 上传昵称
  String get _setNickName => '${uaapiUserUrl}sub-account/nick-name';

  /// 获取用户身份
  String get _getUserStatus => '${accountUrl}copy-trade/user-status';

  ///上传文件
  Future<String?> uploadFile(String? file, {String busType = 'copytrade'}) async {
    if (file == null) {
      return null;
    }
    FormData formData = FormData.fromMap({"file": await MultipartFile.fromFile(file)});
    final resultJson =
        await MSXRequest().post(path: "$_uploadFile?busType=$busType", formData: formData);

    return resultJson.toString();
  }

  ///用户中心的上传文件
  Future<String?> uploadFileUserCenter(String? file) async {
    if (file == null) {
      return null;
    }

    FormData formData = FormData.fromMap({"file": await MultipartFile.fromFile(file)});
    final resultJson = await MSXRequest().post(
      path: _uploadFileUserCenter,
      formData: formData,
      apiErrorHandler: (error) => true,
    );
    return resultJson[0];
  }

  ///上传头像
  Future<dynamic> setHeadImg({required String headImg}) async {
    final resultJson = await MSXRequest().post(path: _setHeadImg, data: {'headImg': headImg});
    return resultJson;
  }

  ///上传昵称
  Future<dynamic> setNickName({required String name}) async {
    final resultJson = await MSXRequest().put(path: _setNickName, data: {'nickName': name});
    return resultJson;
  }


  //获取用户身份
  Future<MSXCopyTradeStatus> getUserStatus() async {
    final resultJson = await MSXRequest().get(path: _getUserStatus);
    return resultJson == null
        ? MSXCopyTradeStatus.none
        : resultJson == 'LEADER'
            ? MSXCopyTradeStatus.leader
            : resultJson == 'FOLLOWER'
                ? MSXCopyTradeStatus.follower
                : MSXCopyTradeStatus.none;
  }

  /// 带单员主页 - 当前带单
  /// [leaderAccountId]	交易员帐号
  /// [symbol]	交易对，不传表示查询所有的交易对
  /// [type]	查询类型,1:明细,2:汇总
  Future<List<MSXCopyTradeOrderModel>?> getPublicLeaderOrderPage(
      {int? leaderAccountId, String? symbol, int? type});

  /// 主页面 - 我的带单
  /// [symbol]	交易对，不传表示查询所有的交易对
  /// [type]	查询类型,1:明细,2:汇总
  Future<List<MSXCopyTradeOrderModel>?> getLeaderOrderList({String? symbol, int? type});

  /// 主页面 - 我的跟单
  /// [symbol]	交易对，不传表示查询所有的交易对
  /// [type]	查询类型,1:明细,2:汇总
  Future<List<MSXCopyTradeOrderModel>?> getFollowerOrderList({String? symbol, int? type});

  /// 我的带单 - 带单员详情
  // Future<MSXLeaderDetailModel?> getLeaderDetail();

  /// 我的带单 - 当前带单
  /// [symbol]	交易对，不传表示查询所有的交易对
  /// [type]	查询类型,1:明细,2:汇总
  Future<List<MSXCopyTradeOrderModel>?> getCurLeaderOrder({String? symbol, int? type});

  /// 我的带单 - 历史带单
  /// [symbol]	交易对，不传表示查询所有的交易对
  Future<MSXCopyTradeOrderPaging?> getHisLeaderOrder(
      {String direction = 'NEXT', int? id, int limit = 10, String? symbol});

  /// 我的带单 - 跟随者
  Future<MSXFollowersPaging?> getLeaderFollowers({String direction = 'NEXT', int? id, int limit = 10});

  /// 我的带单 - 移除跟单员
  Future<bool?> removeFollower({required int followerAccountId});

  /// 我的跟单 - 跟单数据
  Future<MSXFollowerDetailModel?> getFollowerDetail();

  /// 我的跟单 - 当前跟单
  /// [symbol]	交易对，不传表示查询所有的交易对
  /// [type]	查询类型,1:明细,2:汇总
  Future<List<MSXCopyTradeOrderModel>?> getCurFollowerOrder({String? symbol, int? type});

  /// 我的跟单 - 历史跟单
  /// [symbol]	交易对，不传表示查询所有的交易对
  Future<MSXCopyTradeOrderPaging?> getHisFollowerOrder(
      {String direction = 'NEXT', int? id, int limit = 10, String? symbol});

  /// 我的跟单 - 我的带单员
  /// [type] 查询类型,1:当前跟随,2:历史跟随
  Future<MSXLeadersPaging?> getMyLeaders(
      {String direction = 'NEXT', int? id, int limit = 10, required int type});

  /// 带单员主页 - 空位提醒/取消空位提醒
  /// [leaderAccountId] 带单员账号
  /// [remind] 是否空位提醒
  Future<bool?> vacancyRemind({required int leaderAccountId, required bool remind});

  /// 我的跟单 - 跟单设置查询
  Future<bool?> getFollowerSettings();

  /// 我的带单 - 带单设置 - 获取带单员设置
  Future<MSXCopyTradeUserSettingsModel?> getLeaderSettings();

  /// 跟单所有交易对列表
  Future<List<String>?> getSymbolList();

  /// 我的带单 - 带单设置 - 修改带单员设置
  Future<bool?> leaderSetting({
    bool? displayEquity,
    bool? displayPosition,
    bool? openLeader,
    String? labelIds,
    String? intro,
    String? symbols,
  });

  /// 我的跟单 - 跟单设置 - 自动取消现货跟单
  Future<bool?> autoCancelFollow({required bool autoUnfollow});

  /// 我的跟单/我的带单 - 止盈止损
  /// [orderId] 现货：跟单传leaderOrderId，带单传orderId 合约：trackNo
  /// [triggerPriceType] (合约)触发价格类型:LATEST_PRICE,MARK_PRICE
  /// [leaderOrder] 是否带单:true 带单,false 跟单
  Future<bool?> stopProfitLoss({
    required String symbol,
    required int orderId,
    required String triggerPriceType,
    String? triggerProfitPrice,
    String? triggerStopPrice,
    bool? leaderOrder,
  });

  /// 我的跟单/我的带单 - 卖出
  /// [leaderOrderId] 现货：跟单传leaderOrderId，带单传orderId 合约：trackNo
  /// [leaderOrder] (合约)是否带单:true 带单,false 跟单
  Future<bool?> sell({required int leaderOrderId, required String symbol, bool? leaderOrder});

  /// 我的跟单/我的带单/主页面 -全部卖出/一键卖出
  /// [leaderOrder] 是否带单:true 带单,false 跟单
  /// [symbol] 交易对，不传表示卖出所有交易对
  /// [closeLongShortType] (合约)平仓方向:LONG;SHORT;BOTH
  Future<bool?> sellAll({required bool leaderOrder, String? symbol, String? closeLongShortType});

  /// 我的跟单 - 结束
  Future<bool?> close({required int leaderOrderId, required String symbol});

  /// 我的跟单 - 全部结束
  Future<bool?> closeAll({required String symbol});

/*-----------------跟/带单员主页相关接口 end------------------------------*/

  /*-----------------关注相关接口 start------------------------------*/

  /// 带单员主页 - 粉丝数
  Future<int?> getFansNum({required int accountId}) async {
    final result = await MSXRequest().get(
        path: '${accountUrl}public/copy-trade/fans-num', queryParameters: {'accountId': accountId});
    if (result is int) {
      return result;
    }
    return null;
  }

  /// 我的跟单 - 关注人数
  Future<int?> getAttentionNum() async {
    final result = await MSXRequest().get(path: '${accountUrl}copy-trade/attention-num');
    if (result is int) {
      return result;
    }
    return null;
  }

  /// 我的跟单 - 关注列表
  Future<MSXAttentionLeaderPaging?> getAttentionLeaders(
      {String direction = 'NEXT', int? id, int limit = 20}) async {
    var queryParameters = {
      'direction': direction,
      'id': id,
      'limit': limit,
    };
    queryParameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest()
        .get(path: '${accountUrl}copy-trade/attention-leaders', queryParameters: queryParameters);
    return result != null ? MSXAttentionLeaderPaging.fromMap(result) : null;
  }

  /// 带单员主页 - 关注
  Future<bool?> attention({required int leaderAccountId}) async {
    final result = await MSXRequest().post(
        path: '${accountUrl}copy-trade/attention',
        queryParameters: {'leaderAccountId': leaderAccountId});
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 我的跟单 - 取消关注
  Future<bool?> cancelAttention({required int leaderAccountId}) async {
    final result = await MSXRequest().post(
        path: '${accountUrl}copy-trade/cancel-attention',
        queryParameters: {'leaderAccountId': leaderAccountId});
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 带单员主页 - 跟单员是否已跟随/订阅空位提醒/关注带单员
  Future<MSXFollowRelationModel?> getFollowRelation({required int leaderAccountId});

  /*-----------------关注相关接口 end------------------------------*/

  /*-----------------跟单主页相关接口 start------------------------------*/

  ///收益统计
  Future<dynamic> getProfitStats();

  /// 交易员最高等级接口
  /// （交易员等级级别，交易员等级名称，分润比例）
  Future<MSXLeaderLevelModel?> getLeaderHighestLevel();

  ///查询当前用户正在跟随的交易员id
  Future<List<String>> getFollowingTraderList();



/*-----------------跟单主页相关接口 end------------------------------*/

  /*-----------------跟单配置相关接口 end------------------------------*/

  ///跟单全局配置
  Future<MSXLeaderRelConfigModel?> leaderRelConfig({String? leaderAccountId});

  ///返回可用余额，以及对应币种的精度
  Future<Pair<int, String?>> getBalanceAndPrecision();

  ///跟随配置信息
  Future<dynamic> followLeaderConfig({String? leaderAccountId});

  ///取消跟随
  Future cancelFollow({String? leaderAccountId});

  ///立即跟单
  Future follow({
    required String leaderAccountId, //交易员accountId
    List<String>? symbols, //跟单交易对
    MSXFollowDirection? followDirection, //跟单方向
    String? followLoss, //跟单止损
    MSXFollowType? followType, //跟单类型:FUND(固定保证金);RATE(按倍率跟单);MARGIN_RATE(同比例跟单)
    String? followVal, //跟单本金/跟单比例 = 保证金/倍率
    MSXStopLossOperate? stopLossOperate, //跟单止损仓位处理,可用值:LEADER_CLOSE,MANUAL_PROCESS,MARKET_CLOSE
    String? stopProfitRate, //止盈比率 triggerProfitRate
    String? stopLossRate, //止损比率 triggerStopRate
    //现货才有
    bool? autoFollowSymbol, //自动跟单新增币对
  });

  ///获取合约u本位市场配置，获取仓位列表
  Future<Pair<List<MSXFuturesSymbolModel>?, List<MSXFuturesPositionModel>>> getSymbolConfigAndPos(
      {List<MSXFuturesSymbolModel>? futureInfoItemList}) async {
    List<MSXFuturesSymbolModel>? configList;
    if (futureInfoItemList != null) {
      configList = futureInfoItemList;
    } else {
      configList = await MSXFuturesRepository(type: MSXKlineMarketType.uType).allSymbolList();
    }
    var posList = await MSXFuturesRepository(type: MSXKlineMarketType.uType).allPositionList();
    return Pair(configList, posList);
  }

/*-----------------跟单配置相关接口 end------------------------------*/

  Future<bool> leaderSpotRemind() async {
    final result = await MSXRequest()
        .get(
      path: '${ctUrl}copy-trade/leader-spot-remind',
      apiErrorHandler: (error) => true,
    )
        .onError((error, stackTrace) {
      if (error is MSXJCBizError && error.code == 'contract_not_open') {
        return false;
      }
    });
    if (result is bool) {
      return result;
    }
    return false;
  }
}
