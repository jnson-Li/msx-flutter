import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_status_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_web3_home_assets_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_withdraw_list_model.dart';

class MSXWeb3VaultWalletRepository {
  final String _hostDev = 'web3-wallet-test.junode.xyz';
  final String _host = 'web3-wallet.junode.xyz';

  final String publicPath = '/coffer';

  //保险库首页数据
  String get _getVaultWeb3HomeAssetsData => "$publicPath/app/asset/list";
  //保险库提现列表
  String get getVaultWithdrawList => "$publicPath/app/transaction/list";

  // 提现交易上报
  String get _transactionReport => "$publicPath/app/transaction/report";

  MSXRequest? _request;

  MSXRequest get request {
    var req = _request ??= MSXRequest.host(isTestEnv ? _hostDev : _host);
    if (MSXRequest().appInfo != null) {
      req.appInfo = MSXRequest().appInfo;
    }
    return req;
  }
}

extension MSXWeb3VaultWalletRequest on MSXWeb3VaultWalletRepository {
  ///保险库首页web3 接口数据
  Future<SafetyWeb3HomeAssetsModel?> getVaultHomeData(
      Map<String, dynamic> params) async {
    try {

      final result =
          await request.post(path: _getVaultWeb3HomeAssetsData, data: params);
      if (result is Map<String, dynamic>) {
        return SafetyWeb3HomeAssetsModel.fromJson(result);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  //返回单个币的数量
  Future<String> getVaultTotalAsset({
    required Map<String, dynamic> params,
    required String contract,
  }) async {
    try {
      final result =
          await request.post(path: _getVaultWeb3HomeAssetsData, data: params);
      if (result is Map<String, dynamic>) {
        var data = SafetyWeb3HomeAssetsModel.fromJson(result);
        if(data.list != null && data.list!.isNotEmpty){

          var filteredList = data.list!.where((a) => a.contract_address == contract);

          if (filteredList.isNotEmpty) {

            return MSXNumberUtils.commonAmountFormatNumber(
                input: filteredList.first.amount,
                decimalDigits: filteredList.first.token_decimal?? 8);

          }
        }
      }
      return "--";
    } catch (e) {
      return "--";
    }
  }

  Future<SafetyWithdrawListModel?> getVaultWithdrawListData(
      Map<String, dynamic> params) async {
    try {
      final result =
      await request.postJson(path: getVaultWithdrawList, data: params);

      if (result is Map<String, dynamic>) {
        return SafetyWithdrawListModel.fromJson(result);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// 交易上报
  Future<String?> Web3WithdrawTransactionReport (Map<String,dynamic> params) async{
    try{

      final result = await request.postJson(path: _transactionReport,data: params);
      if(result is String){
        return result;
      }
      return null;
    }catch(e){
      return null;
    }finally{
      MSXLoading.dismiss();
    }
  }
}
