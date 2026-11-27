import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_deposit_model.dart';

class MSXWalletsReposity {
  /// [request] 仅供测试注入，默认使用全局 [MSXRequest]，生产调用方行为不变。
  MSXWalletsReposity({MSXRequest? request}) : _request = request;

  final MSXRequest? _request;

  MSXRequest get _client => _request ?? MSXRequest();

  static String balanceURL = '/ex/spot/balance/';
  static String walletUrl = '/ex/spot/wallet/';
  static String walletWithdrawUrl = "${walletUrl}withdraw/";

  Future<List<MSXWalletsChainInfoModel>> getCoinChain(String coinID) async {
    String path = '${balanceURL}public/currency/$coinID';
    final requestJSON = await _client.get(
      path: path,
      routeTemplate: '${balanceURL}public/currency/:currencyId',
    );
    List<MSXWalletsChainInfoModel> list = [];
    if (requestJSON is List) {
      list = requestJSON.map((e) => MSXWalletsChainInfoModel.fromJson(e)).toList();
    }
    return list;
  }

  ///moduleId: Int, coinId: Int, chainId: String
  Future<MSXWalletsCoinTipsModel> getCoinTips(
      String moduleId, String coinId, String chainId) async {
    final requestJson = await _client.get(
        path: '/ex/app/public/coin-tips-config',
        queryParameters: {
          'moduleId': moduleId,
          'coinId': coinId,
          'chainId': chainId
        });
    return MSXWalletsCoinTipsModel.fromJson(requestJson);
  }

  /// id:币种关联转账id
  Future<MSXWalletsCoinAddressModel> getAddress(
      String id, bool isNewAddress) async {
    String url = '${walletUrl}deposit/address';

    final request = await _client.get(
        path: url, queryParameters: {'id': id, 'isNewAddress': isNewAddress});
    return MSXWalletsCoinAddressModel.fromJson(request);
  }

  Future<Map<String, dynamic>> getRechargeAccount() async {
    String walletRechargeAccount = '${walletUrl}deposit/config/';
    final requestJson = await _client.get(path: walletRechargeAccount);
    return requestJson;
  }

// SPOT 或者 FUTURES
  Future<Map<String, dynamic>> putRechargeAccount(String accountType) async {
    String walletRechargeAccount = '${walletUrl}deposit/config';
    final requestJson = await _client.put(
        path: walletRechargeAccount, data: {'transferToAccount': accountType});
    return requestJson;
  }

  Future<MSXWalletsFuturesAccountModel?> getFuturesAccountOpen() async {
    String url = '/ex/future-c/user/account/info';
    final json = await _client.get(path: url);
    return MSXWalletsFuturesAccountModel.fromJson(json);
  }

  Future<List<String>> getCFuturesCoinList() async {
    String url = '/ex/future-c/user/public/compat/coins';
    final json = await _client.get(path: url);
    if (json is List) {
      return json.map((e) => e.toString()).toList();
    }
    return [];
  }

  /// 这个接口本次fio改动需求先由后端处理成无返回值，不进入fio域名注册页，
  /// 后续等业务方确定后进行删除或继续使用

  ///关联转账币种id
  Future<String?> checkFIOStatus(String id) async {
    String url = '${walletUrl}deposit/fio-status';
    final json = await _client.get(path: url, queryParameters: {'id': id});
    return json;
  }

  /// 这个接口后续等业务方确定后进行删除或继续使用
  Future<MSXWalletsCoinAddressModel> registerFIO(
      String id, String fioDomain) async {
    String url = '${walletUrl}deposit/fio-register';
    final json = await _client
        .get(path: url, queryParameters: {'id': id, 'fioDomain': fioDomain});
    return MSXWalletsCoinAddressModel.fromJson(json);
  }

  Future<dynamic> applyRechargeFast(
      String currencyId, String relationId, String txId, String address) async {
    String url = '${walletUrl}deposit-speed/apply';
    final json = await _client.post(
      path: url,
      data: {
        'currencyId': currencyId,
        'relationId': relationId,
        'txId': txId,
        'address': address
      },
      apiErrorHandler: (error) {
        return true;
      },
    );
    return json;
  }

  Future<MSXWalletsDepositConfig> depositConfig() async {
    String url = '${walletUrl}deposit/config';
    final json = await _client.get(path: url);
    return MSXWalletsDepositConfig.fromJson(json);
  }

  Future<List<MSXWalletsMoreAddressModel>> moreAddreessPage(
      int size, int chainId) async {
    String url = '${walletUrl}deposit/addresses';
    var params = {"page": '1', "size": size.toString(), "chainId": chainId};
    final json = await _client.get(path: url, queryParameters: params);
    final items = json['items'];
    if (items is List) {
      return items.map((e) => MSXWalletsMoreAddressModel.fromJson(e)).toList();
    }

    return [];
  }

  Future<void> editAddreessRemark(String id, String remark) async {
    String url = '${walletUrl}deposit/remark';
    var params = {"id": id, "remark": remark};

    await _client.put(path: url, data: params);
  }

  Future<void> defaultAddress(String id) async {
    String url = '${walletUrl}deposit/defaultAddress/$id';
    // var params = {"id": id};

    await _client.put(
      path: url,
      routeTemplate: '${walletUrl}deposit/defaultAddress/:id',
    );
  }
}
