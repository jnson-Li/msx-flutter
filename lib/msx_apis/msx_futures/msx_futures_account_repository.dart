import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_status.dart';

typedef MSXFuturesAccountRequest = Future<dynamic> Function(
    String method, String path, String topDomain, Map<String, dynamic>? params);

/// 普通实盘保留共用 U 账户、模拟盘保留模拟 U 账户，RWA 使用独立账户。
MSXKlineMarketType futuresAccountMarket(MSXKlineMarketType market) {
  if (market == MSXKlineMarketType.rwaFutures) return market;
  return market.isDemoFutures()
      ? MSXKlineMarketType.simUType
      : MSXKlineMarketType.uType;
}

/// 开户全链路共享市场和会话快照，退出/换账号后拒绝旧响应与后续提交。
class MSXFuturesAccountRepository {
  MSXFuturesAccountRepository(MSXKlineMarketType market,
      {String? Function()? account, MSXFuturesAccountRequest? request,
      MSXRequest? client})
      : market = futuresAccountMarket(market),
        _account = account ?? currentAccount,
        _request = request ?? ((method, path, domain, params) =>
            _send(method, path, domain, params, client: client)) {
    _identity = _account();
  }

  final MSXKlineMarketType market;
  final String? Function() _account;
  final MSXFuturesAccountRequest _request;
  late final String? _identity;

  static String? currentAccount() {
    final user = MSXUserInfoManager();
    // 凭据仅在内存比较会话，不写入日志、缓存或请求参数。
    return user.isLogin() ? user.getUserInfo()?.token : null;
  }

  bool get isCurrentSession => _identity != null && _identity == _account();

  Future<dynamic> _call(String method, String suffix,
      [Map<String, dynamic>? params]) async {
    if (!isCurrentSession) throw StateError('Futures account session changed');
    // Web 的地区判断和风险告知书复用普通合约；账户查询及开户保持 RWA 独立。
    final shared = suffix == 'account/region' ||
        suffix == 'notice/view-notice/INNOVATION_PLATE';
    final userPath = shared
        ? '/ex/${market.futuresTypeApi()}/user'
        : market.futuresApiPath('user');
    final result = await _request(method, '$userPath/$suffix',
        MSXFuturesRepository(type: market).getTopDomain(), params);
    if (!isCurrentSession) throw StateError('Futures account session changed');
    return result;
  }

  Future<bool?> isOpen() async {
    final result = await _call('GET', 'account/info');
    // 成功空对象返回未开户；非空响应缺少业务码或有效 open 返回未知。异常仍向上抛出。
    return futuresAccountOpenStatus(result);
  }

  Future<bool?> checkRegion() async {
    // 地区布尔值仅决定是否填写邀请码，不是开户权限：空响应按不要求邀请码处理。
    // RWA 的其他非法响应和请求异常保持既有降级；最终开户权限由 account/open 校验。
    // 退出/换账号仍中止旧流程，普通合约的请求异常继续向调用方报告。
    try {
      final result = await _call('GET', 'account/region');
      if (result == null) return false;
      if (result is! bool) throw StateError('Invalid futures account region');
      return result;
    } catch (error) {
      if (market != MSXKlineMarketType.rwaFutures || !isCurrentSession) rethrow;
      logger.w('RWA account region ignored: error=${error.runtimeType}');
      return false;
    }
  }

  Future<bool> open({String? recommendCode}) async =>
      await _call('POST', 'account/open',
          recommendCode == null ? null : {'recommendCode': recommendCode}) ==
      true;

  Future<bool> readRiskBook() async =>
      await _call('POST', 'notice/view-notice/INNOVATION_PLATE') == true;

  static Future<dynamic> _send(String method, String path, String topDomain,
      Map<String, dynamic>? params, {MSXRequest? client}) {
    final request = client ?? MSXRequest();
    return method == 'GET'
        ? request.get(
            path: path,
            topDomain: topDomain,
            queryParameters: params,
            responseDecoder: path.endsWith('/account/info')
                ? decodeFuturesAccountStatusResponse : null,
            apiErrorHandler: (_) => true)
        : request.post(
            path: path,
            topDomain: topDomain,
            queryParameters: params,
            apiErrorHandler: (_) => true);
  }
}
