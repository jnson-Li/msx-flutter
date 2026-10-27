import 'dart:typed_data';

import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/cex_copy_trade/msx_repository/msx_ct_symbol_provide.dart';
import '../../msx_user_center/msx_model/msx_avatar_model.dart';

///合约跟单的网络类
class MSXCopyFuturesRepository {
  static const String futureUrl = '/ex/future-u';
  static const String futureCopyUrl = '/ex/future-u/copytrading';
  static const String ctUrl = '/ex/future-u/ct';
  static const String accountUrl = '/ex/spot/account';
  static const String balanceUrl = '/ex/spot/balance';
  static const String orderUrl = '/ex/spot/order';
  static const String userUrl = '/ex/future-u/user';
  static const String uaapiUserUrl = '/ex/user/user';
  static const String tradeUrl = '/ex/future-u/trade';

  /// 上传文件
  static String get _uploadFile => '$userUrl/common/upload-private';

  /// 上传头像
  static String get _setHeadImg => '$uaapiUserUrl/sub-account/head-img';

  /// 用户中心的上传文件
  static String get _uploadFileUserCenter => '/ex/user/file/upload';

  /// 获取交易员申请状态, APPLY(0, "审核中"), AUDIT(1, "带单中"), LOGGING(2, "注销中"),
  static Future<MSXLeaderApplyState?> getLeaderApplyStatus() async {
    const path = '$futureCopyUrl/leader/apply-status';
    if (MSXUserInfoManager().isLogin()) {
      final resultJson = await MSXRequest()
          .get(
        path: path,
        apiErrorHandler: (error) => true,
      )
          .onError((error, stackTrace) {
        if (error is MSXJCBizError && error.code == 'contract_not_open') {
          return [];
        }
      });
      return resultJson == null
          ? MSXLeaderApplyState.notOpen
          : MSXLeaderApplyState.fromInt(resultJson['status']);
    } else {
      return MSXLeaderApplyState.notOpen;
    }
  }

  /* --------------------- 跟单业务-带单员相关接口 --------------------------*/

  /// 申请带单员
  static Future<bool?> postLeaderApply(Map<String, dynamic>? data) async {
    const path = '$futureUrl/copytrading/leader/apply';
    return await MSXRequest().post(path: path, data: data, isBehaviorTracker: true);
  }

  /// 交易员设置交易对
  static Future<String?> postLeaderCopyTradeEditSymbol(String symbols) async {
    const path = '$futureCopyUrl/leader/copy-trade/leader-edit-symbol';
    return path;
  }

  /// 获取系统默认头像,交易员标签,带单配置信息
  static Future<String?> getLeaderCopyTradeSysAvatarTagsConfig() async {
    const path = '$futureCopyUrl/leader/copy-trade/sys-avatar-tags-config';
    return path;
  }

  /// 获取交易员/跟单员 设置信息(XT废弃，租户用) /leader/copy-trade/user
  static Future<String?> getLeaderCopyTradeUser() async {
    const path = '$futureCopyUrl/leader/copy-trade/user';
    return path;
  }

  /// 交易员/跟单员 信息设置/隐私设置 /leader/copy-trade/user-settings
  static Future<String?> getLeaderCopyTradeUserSettings() async {
    const path = '$futureCopyUrl/leader/copy-trade/user-settings';
    return path;
  }

  /// 我的跟单 - 结束
  static Future<bool?> close({required int leaderOrderId, required String symbol}) async {
    // 合约无此接口
    return null;
  }

  /// 我的跟单 - 全部结束
  static Future<bool?> closeAll({required String symbol}) async {
    // 合约无此接口
    return null;
  }

  ///  我的跟单/我的带单 - 卖出
  /// - Parameters:
  ///   - leaderOrder: 是否带单:true 带单,false 跟单
  ///   - trackNo: trackNo
  ///   - origQty: 平仓数据
  ///   - accountId,跟单员子账户id,或者带单员主账号id
  ///   - symbol 交易对
  ///   - positionSide 仓位方向 LONG/SHORT
  static Future<bool?> closeCopyTrade({
    required bool isLeader,
    int? accountId,
    String? trackNo,
    String? origQty,
    String? symbol,
    String? positionSide,
  }) async {
    final serializedOrigQty = origQty == null
        ? null
        : MSXFuturesOrderQuantity.serialize(origQty.decimal);
    var params = {
      "isLeader": isLeader,
      "trackNo": trackNo,
      'origQty': serializedOrigQty,
      'accountId': accountId,
      'symbol': symbol,
      'positionSide': positionSide
    };
    params.removeWhere((key, value) => value == null);
    final result = await MSXRequest().post(path: '$futureCopyUrl/close-order', data: params);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /* --------------------- 跟单业务-通用接口 --------------------------*/

  /// 获取设置
  static Future<bool?> getFollowerNoTradeSetting() async {
    const path = '$futureCopyUrl/follower/no-trade/setting';
    final result = await MSXRequest().get(path: path);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 设置连续7天无带单交易，取消跟随
  static Future<bool?> putFollowerNoTradeSetting({required bool cancelLeaderNoTrade}) async {
    const path = '$futureCopyUrl/follower/no-trade/setting';
    var parameters = {
      'cancelLeaderNoTrade': cancelLeaderNoTrade,
    };
    final result = await MSXRequest().put(path: path, data: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  ///查询当前用户正在跟随的交易员id
  static Future<List<String>> getFollowingTraderList() async {
    if (MSXUserInfoManager().isLogin()) {
      const path = "$futureCopyUrl/follower/my-follow-list"; //
      final resultJson = await MSXRequest()
          .get(
        path: path,
        apiErrorHandler: (error) => true,
      )
          .onError((error, stackTrace) {
        if (error is MSXJCBizError && error.code == 'contract_not_open') {
          return [];
        }
      });
      if (resultJson is List) {
        return resultJson.map((e) => e.toString()).toList();
      }
    } else {
      return [];
    }
    return [];
  }

  /// 关注/取消关注
  static Future<bool?> postCopyTradeAttention(
      {required int leaderAccountId, required bool attention}) async {
    const path = '$futureCopyUrl/attention';
    // final userId = MSXUserInfoManager().getUserInfo()?.userId ?? 0;
    final result = await MSXRequest().post(
      path: path,
      data: {
        // 'userId': userId,
        // 'accountId': userId,
        'attention': attention,
        'leaderAccountId': leaderAccountId,
      },
      isBehaviorTracker: true,
    );
    if (result is bool) {
      return result;
    }
    return null;
  }

  ///查询当前用户正在跟随的交易员id
  static Future<List<String>> getMyAttentionListTraderList() async {
    if (MSXUserInfoManager().isLogin()) {
      const path = "$futureCopyUrl/my-attention-list";
      final resultJson = await MSXRequest()
          .get(
        path: path,
        apiErrorHandler: (error) => true,
      )
          .onError((error, stackTrace) {
        if (error is MSXJCBizError && error.code == 'contract_not_open') {
          return [];
        }
      });
      if (resultJson is List) {
        return resultJson.map((e) => e.toString()).toList();
      }
    } else {
      return [];
    }
    return [];
  }



  /// 空位提醒-取消空位提醒
  /// [leaderAccountId] 交易员账号
  /// [remind] 是否空位提醒
  static Future<bool?> vacancyRemind({required int leaderAccountId, required bool remind}) async {
    final parameters = {
      'accountId': leaderAccountId,
      'remind': remind,
    };
    final result = await MSXRequest()
        .get(path: '$futureCopyUrl/leader-vacancy-remind', queryParameters: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 用户订阅交易员空位提醒信息,仅返回已订阅的交易员id
  static Future<List<int>?> leaderVacancyRemindInfo({required String accountIds}) async {
    const path = '$futureCopyUrl/leader-vacancy-remind-info';
    final parameters = {
      'accountIds': accountIds,
    };
    final result = await MSXRequest()
        .get(
      path: path,
      queryParameters: parameters,
      apiErrorHandler: (error) => true,
    )
        .onError((error, stackTrace) {
      if (error is MSXJCBizError && error.code == 'contract_not_open') {
        return null;
      }
    });
    if (result is List) {
      return result.mapNotNull((e) => e is int ? e : null).toList();
    } else {
      return null;
    }
  }

  /// 交易员/跟单员 信息设置/隐私设置(XT废弃，租户用)
  static Future<void> postCopyTradeSetUser() async {
    const path = '$futureCopyUrl/copy-trade/set-user';
  }

  /// 获取系统默认头像,交易员标签,带单配置信息
  static Future<void> getCopyTradeSysAvatarTagsConfig() async {
    const path = '$futureCopyUrl/copy-trade/sys-avatar-tags-config';
  }

  /* --------------------- 止盈止损设置 --------------------------*/

  /// 设置止盈止损
  static Future<bool?> stopProfitLoss({
    required bool isLeader,
    required int orderId,
    required MSXJCCoinSelectedPrice? triggerPriceType,
    String? triggerProfitPrice,
    String? triggerStopPrice,
  }) async {
    // 触发价格类型 1指数 2标记 3最新
    // int type = 3; // 最新
    // if (triggerPriceType == MSXJCCoinSelectedPrice.MARK) {
    //   type = 2;
    // } else if (triggerPriceType == MSXJCCoinSelectedPrice.INDEX) {
    //   type = 1;
    // }
    var parameters = {
      'isLeader': isLeader,
      'trackNo': orderId,
      'triggerPriceType': triggerPriceType?.triggerPriceType ?? "LATEST_PRICE",
      'triggerProfitPrice': triggerProfitPrice,
      'triggerStopPrice': triggerStopPrice,
    };
    parameters.removeWhere((key, value) => value == null);
    // final result = await MSXRequest().post(
    //   headers: {},
    //     path: '${futureCopyUrl}/profit', formData: FormData.fromMap(parameters));
    // if (result != null) {
    //   return true;
    // }
    final result = await MSXRequest().put(
        // headers: {},
        path: '$futureCopyUrl/profit',
        data: parameters);
    if (result != null) {
      return true;
    }
    return null;
  }

  /// 更新止盈止损
  static Future<void> putProfit(
      int orderId, int triggerPriceType, int triggerProfitPrice, int triggerStopPrice) async {
    const path = '$futureCopyUrl/profit';
  }

  /* --------------------- 跟单相关接口 --------------------------*/

  /// 查询balance信息
  static Future<MSXFuturesBalanceModel?> getFollowerBalance({required int leaderAccountId}) async {
    const path = '$futureCopyUrl/follower/balance';
    var queryParameters = {'leaderAccountId': leaderAccountId};
    final result = await MSXRequest().get(
      path: path,
      queryParameters: queryParameters,
      isBehaviorTracker: true,
    );
    return result == null ? null : MSXFuturesBalanceModel.fromMap(result);
  }

  /// 获取取消跟单原因列表
  static Future<List<String>?> fetchCancelReasons() async {
    const path = '$futureCopyUrl/public/follower/cancel-reason';
    final result = await MSXRequest().get(path: path);
    if (result is List) {
      return result.cast<String>();
    }
    return null;
  }

  /// 查询当前进行中的跟单订单
  static Future<List<MSXFuturesLeaderOrderModel>?> getFollowerActiveFollowOrder(
      {int? leaderAccountId,
      String? symbol,
      int? fromId,
      String? direction,
      int? limit = 10}) async {
    const path = '$futureCopyUrl/follower/active/follow-order';
    var queryParameters = {
      'leaderAccountId': leaderAccountId,
      'symbol': symbol,
      'fromId': fromId,
      'direction': direction,
      'limit': limit
    };
    queryParameters.removeWhere((key, value) => value == null);

    final result = await MSXRequest().get(path: path, queryParameters: queryParameters);
    if (result is List) {
      final list = result.map((element) => MSXFuturesLeaderOrderModel.fromMap(element)).toList();
      return list;
    } else {
      return null;
    }
  }

  // 跟单-汇总
  static Future<List<MSXFuturesLeaderOrderModel>?> getFollowerPosition({
    int? leaderAccountId,
    String? symbol,
  }) async {
    const path = '$futureCopyUrl/follower/position';
    var queryParameters = {
      'leaderAccountId': leaderAccountId,
      'symbol': symbol,
    };
    queryParameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest().get(path: path, queryParameters: queryParameters);
    if (result is List) {
      final list1 = result.map((element) => MSXFuturesLeaderOrderModel.fromMap(element)).toList();
      return list1;
    } else {
      return null;
    }
  }

  /* ---------------------- 其他（已调整）------------------------------*/

  /// MARK: 带单设置相关
  /// 获取带单合约配置
  static Future<List<String>?> getLeaderSymbols() async {
    final result =
        await MSXRequest().get(path: '$futureCopyUrl/leader/leader-symbol', isBehaviorTracker: true);
    if (result != null && result is List) {
      return result.map((e) => e.toString()).toList();
    }
    return null;
  }

  /// 获取合约支持的交易对配置
  static Future<List<String>?> getAllSymbols() async {
    final result =
        await MSXRequest().get(path: '$futureCopyUrl/public/symbol-list', isBehaviorTracker: true);
    if (result != null && result is List) {
      return result.map((e) => e.toString()).toList();
    }
    return null;
  }

  /// 修改带单设置-分润比例
  static Future<void> setLeaderProfitRate(String rate) async {
    await MSXRequest().post(
        path: '$futureCopyUrl/leader/user-settings/leader-profit-rate',
        data: {'profitRate': rate},
        isBehaviorTracker: true);
  }

  /// 修改带单设置-交易员简介
  static Future<void> setLeaderIntro(String intro) async {
    await MSXRequest()
        .post(path: '$futureCopyUrl/leader/set-user/user-settings/info', data: {'intro': intro});
  }

  /// 修改带单设置-带单标的
  static Future<void> setTraderSymbols(List<String> symbols) async {
    await MSXRequest().post(
        path: '$futureCopyUrl/leader/leader-edit-symbol',
        queryParameters: {'symbols': symbols.join(',')},
        isBehaviorTracker: true,
        apiErrorHandler: (e) {
          //本地处理 存在持仓/活跃委托，不允许调整带单标的 错误
          return e.mc == 'leader_order_position_exist';
        });
  }

  /// 修改带单设置-最小跟单金额
  static Future<void> setFollowCapitalMin(String amount) async {
    await MSXRequest().post(
        path: '$futureCopyUrl/leader/set-user/user-settings/order-amount',
        data: {'followCapitalMin': amount},
        isBehaviorTracker: true);
  }

  /// 修改带单设置-带单延迟
  static Future<void> setDelay(int? delayMinutes, bool enableDelay) async {
    await MSXRequest().post(
      path: '$futureCopyUrl/leader/set-user/user-settings/delay',
      data: {'delayMinutes': delayMinutes, 'delay': enableDelay},
    );
  }

  /// 取消带单
  static Future<void> cancelOrder(String reason, String remark) async {
    await MSXRequest().post(
      path: '$futureCopyUrl/leader/cancel-leader',
      isBehaviorTracker: true,
      data: {'applyReason': reason, 'remark': remark},
      apiErrorHandler: (error) => true,
    );
  }

  /// 获取交易员预计待分润
  static Future<double?> fetchLeaderExpectProfitShare({required int accountId}) async {
    final result = await MSXRequest().get(
        path: '$futureCopyUrl/follower/expect-profit-share',
        queryParameters: {'leaderAccountId': accountId},
        isBehaviorTracker: true);
    if (result != null && result is double) {
      return result;
    } else {
      return null;
    }
  }


  /// 交易员移除跟单用户
  static Future<int> removeFollowers({required List<int> followerAccountIds}) async {
    final res = await MSXRequest().post(
        path: '$futureCopyUrl/leader/remove-follower-leader',
        data: {'followerAccountIds': followerAccountIds});
    if (res != null && res is int) {
      return res;
    } else {
      return 0;
    }
  }

  /// 取消跟单
  static Future<bool> cancelFollower(
      {required int leaderAccountId, required String reason, required String suggestion}) async {
    final res = await MSXRequest().delete(
      path: '$futureCopyUrl/follower',
      data: {'leaderAccountId': leaderAccountId, 'cancelReason': reason, 'suggestion': suggestion},
      isBehaviorTracker: true,
    );
    if (res != null && res is bool) {
      return res;
    } else {
      return false;
    }
  }

  /// 修改跟单保证金
  static Future<bool> updateFollowerMargin(
      {required int leaderAccountId,
      required int followerAccountId,
      required double fundAmount,
      required bool isAdd}) async {
    // billSideType: 调整方向 1增加 2减少
    final params = {
      'leaderAccountId': leaderAccountId,
      'followerAccountId': followerAccountId,
      'fundAmount': fundAmount,
      'billSideType': isAdd ? 1 : 2,
    };
    final res = await MSXRequest().post(path: '$futureCopyUrl/follower/margin', data: params);
    if (res != null && res is bool) {
      return res;
    } else {
      return false;
    }
  }

  //获取用户身份
  static Future<MSXCopyTradeStatus> getUserStatus() async {
    final resultJson = await MSXRequest().get(path: '$accountUrl/copy-trade/user-status');
    return resultJson == null
        ? MSXCopyTradeStatus.none
        : resultJson == 'LEADER'
            ? MSXCopyTradeStatus.leader
            : resultJson == 'FOLLOWER'
                ? MSXCopyTradeStatus.follower
                : MSXCopyTradeStatus.none;
  }

  /* -----------------  先用旧的接口 --------------------------*/

  /// 跟单合约所有交易对列表
  static Future<List<String>?> getSymbolList() async {
    final result = await MSXRequest().get(path: '$futureCopyUrl/public/symbol-list');
    if (result is List) {
      return result.mapNotNull((e) => e is String ? e : null).toList();
    } else {
      return null;
    }
  }

  /// 获取系统默认头像,交易员标签,带单配置信息
  static Future<MSXCopyTradeSysAvatarTagsConfig?> getSysAvatarTagsConfig() async {
    final result = await MSXRequest().get(path: '/ex/user/public/avatar/options');
    return result == null ? null : MSXCopyTradeSysAvatarTagsConfig.fromMap(result);
  }

  ///上传文件
  static Future<String?> uploadFile(String? file, {String busType = 'copytrade'}) async {
    if (file == null) {
      return null;
    }

    FormData formData = FormData.fromMap({"file": await MultipartFile.fromFile(file)});

    ///TODO userUrl 要换成 accountUrl，因为accountUrl暂时不通
    final resultJson =
        await MSXRequest().post(path: "$_uploadFile?busType=$busType", formData: formData);

    return resultJson.toString();
  }

  /// 上传截图文件
  static Future<String?> uploadCaptureFile(Uint8List imageBytes) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        imageBytes,
        filename: 'screenshot_${DateTime.now().millisecondsSinceEpoch}.png',
        contentType: DioMediaType('image', 'png'),
      ),
    });
    final resultJson = await MSXRequest().post(
      path: "$_uploadFile?busType=copytrade",
      formData: formData,
      isBehaviorTracker: true,
    );
    return resultJson.toString();
  }

  ///上传头像
  static Future<dynamic> setHeadImg({required String headImg}) async {
    final resultJson = await MSXRequest().post(path: _setHeadImg, data: {'headImg': headImg});
    return resultJson;
  }

  ///用户中心的上传文件
  static Future<String?> uploadFileUserCenter(String? file) async {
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

  ///申请成为交易员
  static Future<bool?> applySingleAudit({required String? images}) async {
    final resultJson =
        await MSXRequest().post(path: '$accountUrl/copy-trade/apply', data: {'images': images});
    return resultJson;
  }

  ///上传昵称
  static Future<dynamic> setNickName({required String name}) async {
    final resultJson =
        await MSXRequest().put(path: '$uaapiUserUrl/sub-account/nick-name', data: {'nickName': name});
    return resultJson;
  }

  ///获取合约u本位市场配置，获取仓位列表
  static Future<Pair<List<MSXFuturesSymbolModel>?, List<MSXFuturesPositionModel>>> getSymbolConfigAndPos(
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

  static Future follow(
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
    FormData formData = FormData.fromMap({
      'leaderAccountId': leaderAccountId,
      'symbols': symbols?.join(','),
      'followDirection': followDirection?.value,
      'followLoss': followLoss,
      'followType': followType?.value,
      'followVal': followVal,
      'followLossOperate': stopLossOperate?.value,
      'triggerProfitRate': stopProfitRate,
      'triggerStopRate': stopLossRate,
      'autoFollowSymbol': autoFollowSymbol
    });
    final resultJson =
        await MSXRequest().post(path: '$ctUrl/copy-trade/choose-leader', formData: formData);
    return resultJson;
  }

  static Future<Pair<int, String?>> getBalanceAndPrecision() async {
    String coinName = 'usdt';
    final coinConfig = MSXCurrencyConfigRepository().getCurrencyConfig(currency: coinName);
    int maxPrecision = coinConfig?.maxPrecision ?? 2;

    final result = await MSXWalletRepository()
        .getFuturesUOrBHaveAmountCoinList(urlStr: MSXWalletContractApiType.FUTURES_U_API.value);

    String? usdtBalance = result
        ?.firstOrNullWhere((element) {
          return element?.coin == coinName;
        })
        ?.amount
        ?.toDecimalString(scale: maxPrecision, isNeedGroupSeparator: false)
        ?.doubleSubmit();

    return Pair(maxPrecision, usdtBalance);
  }


  static Future cancelFollow({String? leaderAccountId}) async {
    FormData formData = FormData.fromMap({"leaderAccountId": leaderAccountId});
    final resultJson =
        await MSXRequest().post(path: '$ctUrl/copy-trade/cancel-choose-leader', formData: formData);
    return resultJson;
  }

  static Future<List<MSXCoinSymbolModel>?> allUTypeCoinSymbolCoins() async {
    const path = '/ex/future-u/market/public/symbol/coin/detail';
    final result = await MSXRequest().get(path: path, queryParameters: null);
    if (result is List) {
      return result.map((e) => MSXCoinSymbolModel.fromMap(e)).toList();
    } else {
      return null;
    }
  }
}
