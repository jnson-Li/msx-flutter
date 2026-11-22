import 'package:url_launcher/url_launcher.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_model/msx_launchpad_exceed_model.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_model/msx_launchpad_model.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';

class MSXStarterRepository {
  final String _marketPath = '/ex/spot/market';
  final String _balancePath = '/ex/spot/balance';
  final String _orderPath = '/ex/spot/order';

  String get _fianceProductPath => '$_balancePath/public/finance/product';

  /// 获取系统时间
  String get _publicTime => '$_marketPath/public/time';

  /// 获取 IEO 统计指标
  String get _ieoStatistic => '$_fianceProductPath/ieo/statistic';

  /// IEO 列表
  String get _ieo => '$_fianceProductPath/ieo';

  /// 获取 IEO 详情
  String get _ieoDetail => '$_fianceProductPath/ieo/detail';

  /// 申购赎回
  String get _financeOrder => '$_orderPath/finance/order';

  ///超募我的申购
  String get _exceedSubscribe => "/ex/spot/balance/finance/exceed-subscribe";

  /// 查询个人资金限制对应可申购额
  String get _maxCanSubscribe => '$_orderPath/finance/max-can-subscribe';

  /// 获取用户 IEO 订单
  String get _ieoOrder => '$_balancePath/finance/ieo/order';
}

extension MSXStarterRequest on MSXStarterRepository {
  // 获取系统时间
  Future<MSXServiceTime?> getServiceTime() async {
    final resultJson = await MSXRequest().get(path: _publicTime);
    return resultJson == null ? null : MSXServiceTime.fromJson(resultJson);
  }

  /// 获取 IEO 统计指标
  Future<MSXIeoStaticVo?> getIeoStatistic() async {
    final resultJson = await MSXRequest().get(path: _ieoStatistic);
    return resultJson == null ? null : MSXIeoStaticVo.fromJson(resultJson);
  }

  /// IEO 列表
  Future<List<MSXStarterIeoList>?> getIeoConfigList() async {
    final resultJson = await MSXRequest().get(path: _ieo);
    if (resultJson is List) {
      return resultJson.map((e) => MSXStarterIeoList.fromJson(e)).toList();
    }
    return null;
  }

  /// 获取 IEO 详情
  Future<MSXIeoConfigDetail?> getIeoConfigDetail(String? id) async {
    final params = {'productId': id ?? ''};
    final resultJson =
        await MSXRequest().get(path: _ieoDetail, queryParameters: params);
    return resultJson == null ? null : MSXIeoConfigDetail.fromJson(resultJson);
  }

  /// 获取用户 IEO 订单
  /// [category] 产品类型 [ADVANCED, COMBO, FINANCE, HASH_RATE, IEO, SAVING, SHARK_FIN, SIMPLE_EARN, STAKING]
  /// [currencyId] 币种 ID
  /// [endTime] 到达时间
  /// [productType] MSXAvailable values: [AIR_DROP, CCP, DEMAND_SAVING, DISCOUNT, HASH_RATE, IDO, LAUNCH_POOL, NONE, POS_STAKING, RATE_CYCLICAL, RATE_PERSISTENT, RUSH, SHARK_FIN, TIME_SAVING, JC_MEMBER]
  /// [startTime] 起始时间
  Future<MSXIeoOrderListResp?> getIeoRecordList({
    String category = 'IEO',
    int? currencyId,
    int? endTime,
    int? pageIndex,
    int? pageSize,
    String? productId,
    String? productType,
    int? startTime,
  }) async {
    var parameters = {
      'category': category,
      'currencyId': currencyId,
      'endTime': endTime,
      'pageIndex': pageIndex,
      'pageSize': pageSize ?? 10,
      'productId': productId,
      'productType': productType,
      'startTime': startTime,
    };
    parameters.removeWhere((key, value) => value == null);
    final resultJson =
        await MSXRequest().get(path: _ieoOrder, queryParameters: parameters);
    return resultJson == null ? null : MSXIeoOrderListResp.fromJson(resultJson);
  }

  //认购
  Future exchange(String amount, int? id, String money) async {
    final resultJson = await MSXRequest()
        .post(path: "/ex/activity/private/ieo-config/exchange", data: {
      "amount": amount,
      "id": id,
      "money": money,
    });
    return resultJson;
  }

  /// 认购产品（申购赎回）
  /// [id] 理财产品ID
  /// [amount] 数量只有正数,没有负数
  /// [currency] 币种名称
  /// [stakingAmount] 质押数量只有正数,没有负数
  /// [stakingCurrency] 质押币种名称
  /// [positionId] 持仓 Id,赎回的时候需要
  /// [reInvest] 是否续投
  Future subProduct({
    required int id,
    required String amount,
    required String currency,
    String? stakingAmount,
    String? stakingCurrency,
    int? positionId,
    bool? reInvest,
  }) async {
    var params = {
      // 业务 ID
      'bizId': DateTime.now().millisecondsSinceEpoch,
      // 理财产品ID
      'productId': id,
      // 申购或者赎回 SUBSCRIBE/REDEEM
      'type': "SUBSCRIBE",
      // 数量只有正数,没有负数
      'amount': amount,
      // 币种名称
      'currency': currency,
      // 质押数量只有正数,没有负数
      'stakingAmount': stakingAmount,
      // 质押币种名称
      'stakingCurrency': stakingCurrency,
      // 持仓 Id,赎回的时候需要
      'positionId': positionId,
      // 是否续投
      'reInvest': reInvest ?? false,
    };
    params.removeWhere((key, value) => value == null);
    final resultJson = await MSXRequest().post(path: _financeOrder, data: params);
    return resultJson;
  }

  /// 查询 Launchpad 已申购数量
  Future<String?> productPosition({
    required int productId,
  }) async {
    var params = {"productId": productId};
    try {
      final result = await MSXRequest().get(path: '$_balancePath/finance/product-position', queryParameters: params);
      if (result is String) {
        return result;
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  /// 查询个人资金限制对应可申购额
  Future<String?> getMaxCanSubscribe({required int productId}) async {
    final result = await MSXRequest()
        .get(path: _maxCanSubscribe, queryParameters: {'productId': productId});
    return result;
  }

  //取消认购
  Future cancelExchange(int? id) async {
    final resultJson =
        // await MSXRequest().delete(path: "/ex/activity/private/ieo-record/$id");
        await MSXRequest().delete(path: "/ex/spot/order/order?orderId=$id");
    return resultJson;
  }

  ///超募的认购数额
  Future<MSXLaunchpadExceedModel?> exceedSubscribe({
    required int productId,
  }) async {
    var params = {"productId": productId};
    try {
      final result =
          await MSXRequest().get(path: _exceedSubscribe, queryParameters: params);
      return result != null ? MSXLaunchpadExceedModel.fromJson(result) : null;
    } catch (error) {
      return null;
    }
  }

  //获取认购额度
  // Future<MSXIeoConfigQuotaModel?> getQuota(int? detailId) async {
  //   final resultJson = await MSXRequest().get(
  //       path: "/ex/activity/private/ieo-config/quota",
  //       queryParameters: {"detailId": detailId});
  //   return resultJson == null ? null : MSXIeoConfigQuotaModel.fromJson(resultJson);
  // }

  //获取币种资产
  Future<MSXSpotCoinAmountModel?> getCoinAmount(List<String>? coinName) async {
    final resultJson = await MSXRequest()
        .get(path: "/ex/spot/balance/balances", queryParameters: {
      "currencies": coinName?.join(','),
    });
    return resultJson == null ? null : MSXSpotCoinAmountModel.fromJson(resultJson);
  }

  //携url跳转到外部浏览器
  void launchURL(String url) async {
    try {
      await canLaunchUrl(Uri.parse(url))
          ? await launchUrl(Uri.parse(url))
          : throw 'Could not launch $url';
    } catch (e) {
    }
  }
}
