import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_api_paths.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_apis/msx_home/user_symbol_limit_model.dart';
import 'package:msx/msx_biz/msx_main/msx_ip_banned.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_profit_loss_analysis_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_balance_analysis.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_kline_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:msx/msx_biz/msx_timetable/msx_model/msx_schedule_model.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_community_model.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_market_data_model.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

class MSXHomeRepository {
  final String _jcApp = '/ex/app';

  final String _jcNotice = '/ex/notice';

  final String _uaUaa = '/ex/uaa';

  final String _spotV4Market = '/ex/spot/market';

  final String _walletV4Balance = '/ex/spot/balance';

  /// 日程表
  String get _scheduleList => '$_jcNotice/public/schedule/list';

  /// 总资产
  String get _balanceTotal => '$_walletV4Balance/balance/total';

  /// 资产趋势
  String get _assetTrend => '/ex/report/asset/trend';

  /// 排行榜配置
  String get _topConfig => '$_spotV4Market/public/top/config';

  /// 获取banner
  String get _bannerList => '$_jcApp/public/banner/list';

  /// 获取社区
  String get _communityList =>
      '/ex/community/public/community/article/home-page/list';

  //新币&恐慌情绪
  final String _homeMarketConfig = '/ex/spot/market/public/top/other-config';

  /// 获取全部金刚区
  String get _vajraDistrictList => '$_jcApp/public/vajra-district/list';

  /// 获取自定义金刚区
  String get _vajraDistrictCustomizeList =>
      '$_jcApp/public/vajra-district/customize-list';

  /// 设置自定义金刚区
  String get _vajraDistrict => '$_jcApp/private/vajra-district';

  /// 悬浮广告
  String get _advertSpace => '$_jcApp/public/advert-space';

  /// 广告列表
  String get _adList => '$_jcApp/public/ad/new/list';

  /// 上报广告点击事件
  String get _adClickReport => '$_jcApp/public/ad/new/click/report';

  /// 获取私钥,二维码
  String get _qrKey => '$_uaUaa/authorize/token/qrKey';

  /// 扫码登录
  String get _qrLogin => '$_uaUaa/authorize/token/qrLogin';

  /// 交易对配置两栏共用这条路径，均获取全部品种以匹配跨栏委托名称。
  static String get symbolPath =>
      const MSXSpotApiPaths(MSXSpotProduct.spot).symbol;

  /// 不传 assetType，币币与 RWA 现货共用完整交易对配置。
  static Map<String, dynamic> symbolQuery({
    String? symbol,
    List<String>? symbols,
    String? version,
  }) {
    return {
      'symbol': symbol,
      'symbols': symbols,
      'version': version,
    };
  }

  /// 币币保留 version 参数；RWA 独立传 assetType，无版本时不携带 version。
  /// [includeHidden] 为 true 时附带 includeHidden=true，默认不携带。
  static Map<String, dynamic> currenciesQuery({
    String? version,
    int? assetType,
    bool includeHidden = false,
  }) {
    return {
      // 币币沿用 version 缓存语义；assetType 不传时默认 0，避免混入 RWA 币种。
      if (assetType == null || version != null) 'version': version,
      'assetType': assetType ?? msxCryptoSpotAssetType,
      if (includeHidden) 'includeHidden': true,
    };
  }

  /// 获取币种配置
  String get _currencies => '$_walletV4Balance/public/currencies';

  /// 查询 ETF 交易对列表
  String get _etfSymbol => '$_spotV4Market/public/etf/symbol';

  /// 版本审核状态信息 1:审核中 2:审核通过 0:未查找到相关版本
  String get _versionStats => '$_jcApp/public/app-info/version-stats';

  /// 检查用户是否已经拥有了国家信息
  String get _checkUserHaveCountry => '/ex/user/user/checkUserHaveCountry';

  String get _completeUserCountry => '/ex/user/user/addUserCountry';

  ///上传用户信息
  String get _appDeviceInfo => '/ex/user/api/login/records';

  String get _appPushInfo => '/ex/message/public/push/register';

  String get _appPushUnregister => '/ex/message/public/push/unregister';

  ///用户是否为黑名单用户与IP是否为被禁止IP
  String get _appUserBeBanned => '/ex/user/user/app/black';

  String get _balanceAnalysis => '/ex/spot/asset/asset/analysis';

  String get _kline => '$_spotV4Market/public/kline';

  ///根据ip 获取当前用户城市code
  String get _userCityCode => "/ex/spot/order/public/symbol-country-disallowed/country-info";

  /// 现货根据黑白名单过滤token接口
  String get _userSpotSymbolLimit => "/ex/spot/order/public/symbol-country-disallowed/info";

  // 金融产品列表
}

extension MSXHomeRequest on MSXHomeRepository {
  /// 总资产与资产走势 0801 version
  /// type: 类别枚举值，1：1天，2：7天，3：30天
  /// quoteCurrency: 计价货币：USDT 、 BTC
  Future<MSXProfitLossAnalysisModel?> balanceAnalysis(
      {String quoteCurrency = 'btc', int type = 7}) async {
    final result = await MSXRequest().get(
        path: _balanceAnalysis,
        queryParameters: {'quoteCurrency	': quoteCurrency, 'type': type});
    return result != null
        ? MSXProfitLossAnalysisModel.fromJson(result)
        : null;
  }

  //单独拿出来以后会改变 仅仅作为图表内部接口使用
  Future<MSXBalanceAnalysis?> balanceChartAnalysis(
      {String quoteCurrency = 'btc', int type = 7}) async {
    final result = await MSXRequest().get(
        path: _balanceAnalysis,
        queryParameters: {'quoteCurrency	': quoteCurrency, 'type': type});
    return result != null ? MSXBalanceAnalysis.fromJson(result) : null;
  }

  /// 总资产
  Future<MSXTotalBalance?> balanceTotal({String convert = 'btc'}) async {
    final result = await MSXRequest()
        .get(path: _balanceTotal, queryParameters: {'convert': convert});
    return result != null ? MSXTotalBalance.fromJson(result) : null;
  }

  /// 资产趋势
  Future<List<MSXAssetTrend>?> assetTrend(
      {String converts = 'btc', required int days}) async {
    final result = await MSXRequest().get(
        path: _assetTrend,
        queryParameters: {'converts': converts, 'days': days});
    if (result is List) {
      return result.map((e) => MSXAssetTrend.fromJson(e)).toList();
    } else {
      return null;
    }
  }

  /// 排行榜配置
  Future<MSXHomeTopConfig?> topConfig() async {
    final result = await MSXRequest().get(path: _topConfig);
    return result != null ? MSXHomeTopConfig.fromJson(result) : null;
  }

  /// 获取[type] (1：web 2:app) 平台的[actType] (0:最新活动，1：新币上线，2：全部) 类型banner coordinate 1是首页 2 是行情
  Future<List<MSXHomeBannerModel>?> getBannerList(
      {int type = 2, required int actType, int coordinate = 1}) async {
    final result = await MSXRequest().get(path: _bannerList, queryParameters: {
      'type': type,
      'actType': actType,
      'coordinate': coordinate
    });
    if (result is List) {
      return result.map((e) => MSXHomeBannerModel.fromJson(e)).toList();
    } else {
      return null;
    }
  }

  Future<List<MSXCommunityModel>?> getCommunityList() async {
    final result = await MSXRequest().get(path: _communityList);
    if (result is List) {
      return result.map((e) => MSXCommunityModel.fromJson(e)).toList();
    } else {
      return null;
    }
  }

  /// 市场配置
  Future<MSXMarketDataModel?> getHomeMarketConfig() async {
    final result = await MSXRequest().get(path: _homeMarketConfig);
    MSXHomeEventsTracker.trackHomeLoadTime(
      exploreLoadTime: DateTime.now().millisecondsSinceEpoch,
    );
    return result != null ? MSXMarketDataModel.fromJson(result) : null;
  }

  /// 获取全部金刚区
  Future<List<MSXHomeVajraSectionModel>?> getVajraDistrictList() async {
    final result = await MSXRequest().get(path: _vajraDistrictList);
    if (result is List) {
      return result.map((e) => MSXHomeVajraSectionModel.fromJson(e)).toList();
    } else {
      return null;
    }
  }

  /// 获取自定义金刚区
  Future<List<MSXHomeVajraModel>?> getVajraDistrictCustomizeList() async {
    final result = await MSXRequest().get(path: _vajraDistrictCustomizeList);
    if (result is List) {
      return result.map((e) => MSXHomeVajraModel.fromJson(e)).toList();
    } else {
      return null;
    }
  }

  /// 设置自定义金刚区
  Future editVajraDistrict({required String ids, bool reset = false}) async {
    final result = await MSXRequest()
        .put(path: _vajraDistrict, data: {'vajraDistrictIds': ids, 'reset' : reset ? '1' : '0'});
    return result;
  }

  /// 悬浮广告
  // '1003', 'app充值广告位',
  // '1005', 'app合约交易广告位',
  Future<MSXHomeAppFloatAd?> getAppFloatAd({String code = '1000'}) async {
    final result = await MSXRequest().get(
      path: '$_advertSpace/$code',
      routeTemplate: '$_advertSpace/:code',
    );
    return result != null ? MSXHomeAppFloatAd.fromJson(result) : null;
  }

  /// 广告列表
  Future<List<MSXHomeAdModel>?> getHomeAdList() async {
    final result = await MSXRequest().get(path: _adList);
    if (result is List) {
      return result.map((e) => MSXHomeAdModel.fromJson(e)).toList();
    } else {
      return null;
    }
  }

  /// 上报广告点击事件
  Future reportAdEvent({String? code}) async {
    final result = await MSXRequest().get(
        path: '$_adClickReport/$code', routeTemplate: '$_adClickReport/:code');
    return result;
  }

  /// 获取私钥,二维码
  Future<MSXQrLoginPrivateKey?> authorizeQrLoginPrivateKey(
      {required String qrKey}) async {
    final result =
        await MSXRequest().get(path: _qrKey, queryParameters: {'qrKey': qrKey});
    return result != null ? MSXQrLoginPrivateKey.fromJson(result) : null;
  }

  /// 扫码登录
  Future<MSXQrLoginClient?> qrLogin({
    String? qrKey,
    String? sign,
    String scanStatus = '1',
    String? timestamp,
  }) async {
    final result = await MSXRequest().get(
        path: _qrLogin,
        queryParameters: {
          'qrKey': qrKey,
          'sign': sign,
          'scanStatus': scanStatus,
          'timestamp': timestamp,
        },
        apiErrorHandler: (error) => true);
    return result != null ? MSXQrLoginClient.fromJson(result) : null;
  }

  /// 获取交易对配置 [symbol] 交易对 [symbols] 交易对集合 [version] 版本号,当请求版本号与响应内容版本一致时，不返回清单，减少IO
  /// 币币与 RWA 现货均不传 assetType，返回范围仅由 symbol / symbols 限定。
  Future<dynamic> symbol({
    String? symbol,
    List<String>? symbols,
    String? version,
  }) async {
    final result = await MSXRequest().get(
      path: MSXHomeRepository.symbolPath,
      queryParameters: MSXHomeRepository.symbolQuery(
        symbol: symbol,
        symbols: symbols,
        version: version,
      ),
    );
    return result;
    // return result != null ? SpotMarketConfigVersion.fromJson(result) : null;
  }



  ///通过用户ip的 获取cityCode ，进行判断
  Future<String?> getUserCityCodeData() async {
    //根据ip 获取city code
    try{
      final result = await MSXRequest().get(path: _userCityCode);

      return result?.toString();
    }catch(e){
      return null;
    }
    //测试代码
    // return "4";
  }


  ///获取现货黑白名单
  Future<List<UserSymbolLimitModel>?> getSpotLimitList() async{
    try{
      final result = await MSXRequest().get(path: _userSpotSymbolLimit);
      if (result is List) {
        return result.map((e) => UserSymbolLimitModel.fromJson(e)).toList();
      }

      return null;
    }catch(e){
      return null;
    }

    //测试代码
    // var result = [];
    // var map1 = {
    //   "symbolId": 8854, "symbol": "me_aris", "allowedDisallowed": "ALLOWED", "countryIds": "206,4,1", "visibleStatus": 0
    // };
    // var map12 = {
    //   "symbolId": 8843, "symbol": "att_usdt", "allowedDisallowed": "DISALLOWED", "countryIds": "5,4", "visibleStatus": 0
    // };
    // result.add(map1);
    // result.add(map12);
    // return result.map((e) => UserSymbolLimitModel.fromJson(e)).toList();
  }


  /// 获取币种配置。不传 [assetType] 时只查币币，查询参数只有 version。
  /// RWA 现货传 1，不和币币版本号混用。
  /// [includeHidden] 为 true 时请求包含隐藏币种。
  /// [gzip] 为 true 时请求压缩响应（约 200KB 压缩到 28KB），默认保持原请求。
  Future<dynamic> currencies({
    String? version,
    int? assetType,
    bool includeHidden = false,
    bool gzip = false,
  }) async {
    final query = MSXHomeRepository.currenciesQuery(
      version: version,
      assetType: assetType,
      includeHidden: includeHidden,
    );
    final request = MSXRequest();
    final result = gzip
        ? await request.getGzipJson(path: _currencies, queryParameters: query)
        : await request.get(path: _currencies, queryParameters: query);
    return result;
  }

  /// 获取杠杆市场配置
  Future<dynamic> lever() async {
    // final result = await MSXRequest().get(path: _levelSymbol);
    // return result;
    return null;
  }

  /// 获取合约交易对配置 [symbol] 交易对 [symbols] 交易对集合 [version] 版本号,当请求版本号与响应内容版本一致时，不返回清单，减少IO
  /// isUFutures: true:U本位,false:币本位
  Future<dynamic> futuresSymbol({required bool isUFutures, String? version}) async {
    final result = await MSXRequest().get(
        path: '/ex/${isUFutures ? 'future-u' : 'future-c'}/market/public/symbol/list',
        queryParameters: {
          'version': version,
          // U 本位币合约传 0，避免混入 RWA 合约；币本位不处理。
          if (isUFutures) 'assetType': msxCryptoFuturesAssetType,
        });
    return result;
  }

  /// 日程表 [time] 月份 yyyy-MM 格式
  Future<List<MSXScheduleModel>?> scheduleList({required String time}) async {
    final parameter = {'time': time};
    final result =
        await MSXRequest().get(path: _scheduleList, queryParameters: parameter);
    if (result is List) {
      return result.map((e) => MSXScheduleModel.fromJson(e)).toList();
    }
    return null;
  }

  /// 查询 ETF 交易对列表
  Future<dynamic> etfList({String? baseCurrency}) async {
    // TODO 注释etf接口
    // final result = await MSXRequest()
    //     .get(path: _etfSymbol, queryParameters: {'baseCurrency': baseCurrency});
    // return result;
    return Future.value(null);
  }

  /// 查询 ETF 单个配置
  Future<MSXETFMarketConfig?> etfConfig({required int symbolId}) async {
    final result = await MSXRequest().get(
        path: '$_etfSymbol/$symbolId', routeTemplate: '$_etfSymbol/:symbolId');
    return result != null ? MSXETFMarketConfig.fromJson(result) : null;
  }

  /// 获取净值
  Future<MSXEtfNetAsset?> etfNetWorth({required int symbolId}) async {
    // TODO 注释etf接口
    // final result = await MSXRequest().get(path: '$_etfNetWorth/$symbolId');
    // return result != null ? MSXEtfNetAsset.fromJson(result) : null;
    return Future.value(null);
  }

  /// 版本审核状态信息 1:审核中 2:审核通过 0:未查找到相关版本
  Future<int> versionStats({String client = 'ios', required int build}) async {
    final parameter = {'client': client, 'build': build};
    final result =
        await MSXRequest().get(path: _versionStats, queryParameters: parameter);
    return result;
  }

  /// 检查用户是否已经拥有了国家信息
  /// 如果字段为空，就说明没有设置过国家
  Future<bool> checkUserHaveCountry() async {
    final result = await MSXRequest().get(path: _checkUserHaveCountry);
    return result["countryId"] == null;
  }

  ///补全用户常驻国家信息
  Future<dynamic> completeUserCountry({int? countryId}) async {
    final result =
        await MSXRequest().post(
            path: '$_completeUserCountry/$countryId',
            routeTemplate: '$_completeUserCountry/:countryId');
    return result;
  }

  ///设置设置国家弹窗的弹窗展示时间
  void setSetCountryPopTime(int time)  {

    MSXMMKVUtil.setInt('set-country-time', time);
  }

  ///获取设置国家弹窗的弹窗展示时间
  int? getSetCountryPopTime()  {
    return MSXMMKVUtil.getInt('set-country-time');
  }

  ///判断是否需要展示设置国家弹窗
  bool isShowSetCountryPop(int time) {
    return DateTime.now().millisecondsSinceEpoch - time > 60 * 60 * 1000 * 24 ||
        time == 0;
  }

  ///上传设备信息和用户信息
  Future<dynamic> uploadDeviceMessage() async {
    final version = (await PackageInfo.fromPlatform()).version;
    final buildNumber = (await PackageInfo.fromPlatform()).buildNumber;

    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    String deviceName = "--";

    if (Platform.isAndroid) {
      AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
      deviceName = androidInfo.brand;
    } else if (Platform.isIOS) {
      IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
      deviceName =
          '${iosInfo.localizedModel}${iosInfo.systemName}${iosInfo.systemVersion}';
    }

    String lang = MSXAppInfoManager().appInfo?.lang ?? 'en';
    String userId = MSXUserInfoManager().getUserInfo()?.userId?.toString() ?? '';

    final parameter = {
      'userId': userId,
      'loginDevice': deviceName,
      'appVersion': version,
      'appBuild': buildNumber,
      'userLanguage': lang
    };
    final result =
        await MSXRequest().post(path: _appDeviceInfo, data: parameter);
    return result;
  }

  Future<MSXServerStatusModel?> serverStatus() async {
    final result = await MSXRequest().serverStatus(path: '/serverStatus');
    return result != null ? MSXServerStatusModel.fromJson(result) : null;
  }

  /// 获取用于 Intercom Messenger 身份验证的短期服务令牌。
  Future<String?> getIntercomServiceToken() async {
    final result = await MSXRequest().postJson(
      path: '/api/v1/auth/service/token',
    );
    if (result is String && result.isNotEmpty) return result;
    if (result is Map) {
      final token = result['token'];
      if (token is String && token.isNotEmpty) return token;
    }
    return null;
  }



  // Future registerFCM(String registerId) async {
  //   try {
  //     // final isNew = App.appPackageName == "com.msx.exapp" ? 1 : 0;//不用区分了
  //     final jsonData = {
  //       "channel": 2,
  //       "clientCode": MSXAppInfo().clientCode,
  //       "platformToken": registerId,
  //       "platformId": Platform.isAndroid ? '3' : '1',
  //       "isNew": 0
  //     };
  //     await MSXRequest().postDynamic(
  //       path: _appPushInfo,
  //       data:  jsonEncode(jsonData),
  //     );
  //   } catch (e) {
  //   }
  // }

  /// 设备上报（EngageLab registrationId 绑定与更新）
  /// - Parameters:
  ///   - registrationId: EngageLab registration_id（优先使用）
  ///   - pushCode: 旧平台令牌兼容字段
  ///   - language: 当前语言代码
  ///   - appVersion: App 版本号
  Future<void> pushCodeRegister({
    String pushCode = '',
    String? registrationId,
    String? language,
    String? appVersion,
  }) async {
    final resolvedRegId =
        (registrationId != null && registrationId.isNotEmpty)
            ? registrationId
            : pushCode;
    if (resolvedRegId.isEmpty) return;
    final version =
        appVersion ?? (await PackageInfo.fromPlatform()).version;
    final lang = language ?? MSXAppInfoManager().appInfo?.lang ?? 'en';
    final parameter = {
      "registrationId": resolvedRegId,
      "language": lang,
      "appVersion": version,
      "channel": 2,
      "clientCode": MSXAppInfoManager().appInfo?.clientCode,
      "platformToken": pushCode.isNotEmpty ? pushCode : resolvedRegId,
      "platformId": Platform.isAndroid ? 3 : 1,
      "isNew": false,
    };
    await MSXRequest().post(path: _appPushInfo, data: parameter);
  }

  /// 退出登录解绑推送设备
  Future<void> pushCodeUnregister({
    required String registrationId,
    Map<String, dynamic>? headers,
  }) async {
    if (registrationId.isEmpty) return;
    await MSXRequest().post(
      path: _appPushUnregister,
      data: {"registrationId": registrationId},
      headers: headers,
    );
  }

  ///获取设置国家弹窗的弹窗展示时间
  Future<MSXIpBannedModel?> getUserBeBanned() async {
    final result = await MSXRequest().get(path: _appUserBeBanned);
    return result != null ? MSXIpBannedModel.fromJson(result) : null;
  }

  //获取24小时kline
  Future<List<MSXKLineModel>?> getKline(String symbol,
      {String interval = '1h', int limit = 24}) async {
    final parameter = {'symbol': symbol, 'interval': interval, 'limit': limit};
    final result =
        await MSXRequest().get(path: _kline, queryParameters: parameter);
    return result != null
        ? (result as List).map((e) => MSXKLineModel.fromJson(e)).toList()
        : null;
  }

  /// 获取金融产品列表
}
