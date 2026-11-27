import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';

class MSXWithdrawRepository {
  static final MSXWithdrawRepository _singleton =
      MSXWithdrawRepository._internal();

  factory MSXWithdrawRepository() {
    return _singleton;
  }

  /// 仅供测试注入请求客户端，不进入单例；生产调用方继续用 [MSXWithdrawRepository]。
  MSXWithdrawRepository.forTesting(MSXRequest request) : _request = request;

  MSXWithdrawRepository._internal() : _request = null;

  final MSXRequest? _request;

  MSXRequest get _client => _request ?? MSXRequest();

  static String walletUrl = '/ex/spot/wallet/';
  static String walletWithdrawUrl = "/ex/spot/wallet/withdraw/";
  static String userURL = "/ex/user/";

  //内部保存地址
  static String innerAddAddress = "${walletWithdrawUrl}inner-transfer/address";

  static String freezeTotalUrl = "/ex/risk/private/freezeTotal";
  static String editAddressUrl = '/ex/spot/wallet/withdraw/address/';
  static String hasWithdraw = '/ex/spot/wallet/withdraw/address/has-withdraw';

  /// 添加通用地址需求修改：请求参数新增【chainId】字段，和原【id(币种关联转账网络id)】二选一
  static String addWithdrawAddressUrl = "${walletWithdrawUrl}address";

  /// 通用地址需求修改接口：新增【chainId】字段，和原请求参数【currencyId】二选一
  static String matchAddressUrl = '${walletWithdrawUrl}address/match';

  static String getWalletsWithdrawAddressChainUrl =
      '${walletWithdrawUrl}address/chain';

  //提币限制
  static String riskLimitUrl = '/ex/risk/private/risk-limit';

  Future<List<MSXWalletsWithdrawFee>> getWithdrawFree(String currencyId) async {
    String url = '${walletWithdrawUrl}fee';
    final json = await _client
        .get(path: url, queryParameters: {'currencyId': currencyId});
    List<MSXWalletsWithdrawFee> list = [];
    if (json is List) {
      list = json.map((e) => MSXWalletsWithdrawFee.fromJson(e)).toList();
    }
    return list;
  }

  Future<List<MSXWalletsMatchAddressModel>> matchAddress(
      {required String address, String? currencyId, String? chainId}) async {
    final parameters = {
      'address': address,
      'currencyId': currencyId,
      'chainId': chainId
    };
    parameters.removeWhere((key, value) => value == null);
    final json =
        await _client.post(path: matchAddressUrl, queryParameters: parameters);
    List<MSXWalletsMatchAddressModel> list = [];
    if (json is List) {
      list = json.map((e) => MSXWalletsMatchAddressModel.fromJson(e)).toList();
    }
    return list;
  }

  Future<bool> isInnerAddress(String address, String currencyId) async {
    String url = '${walletWithdrawUrl}address/check-type';

    Map<String, dynamic> p = {'address': address, 'id': currencyId};

    final json = await _client.post(path: url, data: p);

    if (json['addrType'].toString() == '0') {
      return false;
    }
    return true;
  }

  Future<MSXWalletsAddressList> getWithdrawAddressList(
      String? chain,
      String? currency,
      String? address,
      int page,
      int size,
      MSXWalletsWithdrawType withdrawType) async {
    Map<String, dynamic> p = {"page": page.toString(), "size": size.toString()};

    if (chain != null) {
      p["chain"] = chain;
    }
    if (currency != null && withdrawType == MSXWalletsWithdrawType.outter) {
      p["currency"] = currency;
    }
    if (address != null) {
      p["address"] = address;
    }
    p['withdrawType'] =
        withdrawType == MSXWalletsWithdrawType.outter ? "0" : "1";
    String url = '${walletWithdrawUrl}addresses';

    final json = await _client.get(path: url, queryParameters: p);
    return MSXWalletsAddressList.fromJson(json);
  }

  Future<MSXWalletsWithdrawLimitModel> getWithdrawLimit(
      String currencyId) async {
    String url = '${walletWithdrawUrl}limit/$currencyId';
    final json = await _client.get(
      path: url,
      routeTemplate: '${walletWithdrawUrl}limit/:currencyId',
    );

    return MSXWalletsWithdrawLimitModel.fromJson(json);
  }

  Future<int> fastWithdrawStatus() async {
    String url = '${walletWithdrawUrl}fast-withdraw-status';
    final json = await _client.get(path: url);
    return json;
  }

  Future<dynamic> fastWithdrawChangeStatus(
      String status, String faResultId) async {
    String url = '${walletWithdrawUrl}fast-withdraw-status';
    final json = await _client.post(
        path: url,
        data: {'fastWithdrawStatus': status, 'faResultId': faResultId});
    return json;
  }

  //checkUserInfo(countryCode: String? ,name: String)
  Future<MSXUserInfoModel?> checkUserInfo(
      String? countryCode, String name, ApiErrorHandler handle) async {
    String url = '${userURL}user/check/checkUserInfo';
    Map<String, String> param = {};
    if (countryCode != null) {
      param['countryCode'] = countryCode;
    }
    param['name'] = name;

    final json = await _client.get(
        path: url, queryParameters: param, apiErrorHandler: handle);
    return MSXUserInfoModel.fromJson(json);
    // return json['userId'];
  }

  Future<dynamic> withdrawInnerCurrency(
      String adddress,
      String amount,
      String faResultId,
      String currencyId,
      String? countryCode,
      String flag,
      String accountType,
      ApiErrorHandler? handle) async {
    String withdrawAmount = amount;

    Map<String, String> params = {
      "address": adddress,
      "amount": withdrawAmount,
      "faResultId": faResultId,
      "type": "1",
      "currencyId": currencyId,
      "transactionType": "INTERNAL_TRANSFER",
      "flag": flag,
      "accountType": accountType
    };
    if (countryCode != null) {
      params['countryCode'] = countryCode;
    }
    String withdrawUrl = "${walletUrl}withdraw";

    final json = await _client.post(
        path: withdrawUrl, data: params, apiErrorHandler: handle);

    return json;
  }

  /// type = 1是内部转账, type = 0区块链转账
  Future<dynamic> withdrawChainCurrency(
      String adddress,
      String amount,
      String faResultId,
      String id,
      String type,
      String? memo,
      String flag,
      String? transactionType,
      ApiErrorHandler? handle) async {
    String withdrawAmount = amount;

    Map<String, String> params = {
      "address": adddress,
      "amount": withdrawAmount,
      "faResultId": faResultId,
      "type": type,
      "id": id,
      "flag": flag,
    };
    if (transactionType != null) {
      params['transactionType'] = transactionType;
    }
    if (memo != null) {
      params['memo'] = memo;
    }
    String withdrawUrl = "${walletUrl}withdraw";
    final json = await _client.post(
        path: withdrawUrl, data: params, apiErrorHandler: handle);

    return json;
  }

  Future<dynamic> withdrawSafetyWalletCurrency(
      String adddress,
      String amount,
      String faResultId,
      String id,
      String type,
      String? memo,
      String flag,
      ApiErrorHandler? handle) async {
    String withdrawAmount = amount;

    Map<String, String> params = {
      "address": adddress,
      "amount": withdrawAmount,
      "faResultId": faResultId,
      "type": type,
      "id": id,
      "flag": flag,
    };
    if (memo != null) {
      params['memo'] = memo;
    }
    String withdrawUrl = "/ex/spot/asset/safety-wallet/deposit";

    final json = await _client.post(
        path: withdrawUrl, data: params, apiErrorHandler: handle);

    return json;
  }

  Future<dynamic> countryInfos() async {
    String url = "${userURL}user/country/countryInfos";
    final json = await _client
        .get(path: url, queryParameters: {'userBehaviorEnum': "All"});
    return MSXCountry.fromJson(json);
  }

  Future<dynamic> editWithdrawAddress(
      String id, String faResultId, String isWhiteList, String name) async {
    String edit = "$editAddressUrl$id";
    Map<String, String> params = {
      'faResultId': faResultId,
      'isWhiteList': isWhiteList,
      // "name": name
    };
    if (name.isNotEmpty) {
      params['name'] = name;
    }
    final json = await _client.put(
      path: edit,
      routeTemplate: '$editAddressUrl:addressId',
      data: params,
    );
    return json;
  }

  Future<dynamic> deleteWithdrawAddress(String id) async {
    String edit = "$editAddressUrl$id";

    final json = await _client.delete(
      path: edit,
      routeTemplate: '$editAddressUrl:addressId',
      data: {'id': id},
    );
    return json;
  }

  Future<dynamic> addWithdrawAddress(
      String address,
      String faResultId,
      String? id,
      String name,
      String? memo,
      String isWhiteList,
      String? chainId) async {
    final param = {
      'address': address,
      'faResultId': faResultId,
      'id': id,
      'name': name,
      'isWhiteList': isWhiteList,
      'chainId': chainId,
      'memo': memo
    };
    param.removeWhere((key, value) => value == null);

    final json = await _client.post(path: addWithdrawAddressUrl, data: param);
    return json;
  }

  Future<dynamic> addInnerAddress(
      String accountType,
      String address,
      String? countryCode,
      String faResultId,
      String isWhiteList,
      String name) async {
    String url = innerAddAddress;

    Map<String, String> param = {
      'accountType': accountType,
      'faResultId': faResultId,
      'isWhiteList': isWhiteList,
      // 'name': name,
      'address': address,
    };
    if (name.isNotEmpty) {
      param['name'] = name;
    }

    if (countryCode != null) {
      param['countryCode'] = countryCode;
    }
    final json = await _client.post(path: url, data: param);
    return json;
  }

  Future<MSXRiskFreezeTotal> riskTotal() async {
    final json = await _client.get(path: freezeTotalUrl);
    return MSXRiskFreezeTotal.fromJson(json);
  }

  ///withdrawalWay 是1，为提现业务。目前固定死的
  Future<MSXRiskLimitModel?> riskLimit(int withdrawalWay) async {
    final json = await _client.get(
        path: riskLimitUrl, queryParameters: {'withdrawalWay': withdrawalWay});
    return json == null ? null : MSXRiskLimitModel.fromJson(json);
  }

  ///id 是链id
  Future<dynamic> addressHasWithdraw(
      String address, String id, String? memo) async {
    String url = hasWithdraw;

    Map<String, String> param = {
      'address': address,
      'id': id,
    };

    if (memo != null) {
      param['memo'] = memo;
    }
    final json = await _client.get(path: url, queryParameters: param);
    return json;
  }

  /// 添加提币地址选择网络（提现通用地址新增）
  Future<List<MSXWalletsChainInfoModel>> getWalletsWithdrawAddressChain(
      {String? currencyId, String? address}) async {
    final parameters = {
      'currencyId': currencyId,
      'address': address,
    };
    parameters.removeWhere((key, value) => value == null);
    final requestJSON = await _client.get(
        path: getWalletsWithdrawAddressChainUrl, queryParameters: parameters);
    List<MSXWalletsChainInfoModel> list = [];
    if (requestJSON is List) {
      list =
          requestJSON.map((e) => MSXWalletsChainInfoModel.fromJson(e)).toList();
    }
    return list;
  }
}
