import 'package:dio/dio.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_model/saftey_wallet_spot_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/auto_deposit_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_bind_status_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_deposit_record_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_single_switch_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_status_model.dart';

///保险箱-现货部分接口
class MSXSafetyWalletSpotRepository {

  //充币记录列表
  final String depositRecordList = "/ex/spot/asset/safety-wallet/deposit/history";

  //获取保险库钱包币种
  final String safetyWalletCurrencyList = "/ex/spot/asset/public/safety-wallet/currency/options";

  //获取保险库钱包信息/状态
  final String safetyWalletInfo = "/ex/spot/asset/safety-wallet";

  //生成签名消息
  final String getWalletSignMessage = "/ex/spot/asset/safety-wallet/sign-message";

  //绑定保险库
  final String bindSafety = "/ex/spot/asset/safety-wallet/bind";

  //解绑保险库
  final String unbindSafety = '/ex/spot/asset/safety-wallet/unbind';

  //停用保险库
  final String stopSafety = "/ex/spot/asset/safety-wallet/disable";

  //启用保险库
  final String startSafety = "/ex/spot/asset/safety-wallet/enable";

  //开通自动转存
  final String openAutoDeposit = '/ex/spot/asset/safety-wallet/deposit/auto/enable';

  //自动转存的列表
  final String autoDepositList = "/ex/spot/asset/safety-wallet/deposit/auto/currency/list";

  //币种的开关
  final String coinSwitchPath = "/ex/spot/asset/safety-wallet/deposit/auto/currency/switch";

  //单币种输入提交
  final String coinInputPath = "/ex/spot/asset/safety-wallet/deposit/auto/currency/config";

  //获取保险库钱包信息/状态
  Future<SafetyWalletInfo?> getSafetyWalletInfo() async {
    // try {
    //   final result = await MSXRequest().get(path: safetyWalletInfo);
    //
    //   if (result is Map<String, dynamic>) {
    //     return SafetyWalletInfo.fromJson(result);
    //   }
    //   return null;
    // } catch (e, stackTrace) {
    //   return null;
    // }
    return null;
  }

  //获取保险库钱包币种
  Future<List<SafetyWalletCurrency>?> getSafetyWalletCurrency() async {
    // try {
    //   final result = await MSXRequest().get(path: safetyWalletCurrencyList);
    //   if (result is List) {
    //     List<SafetyWalletCurrency> values =
    //       result.map((e) => SafetyWalletCurrency.fromJson(e)).toList();
    //   return values;
    //   }
    //   return [];
    // } catch (e, stackTrace) {
    //   return [];
    // }
    return [];
  }

  //充币记录列表
  Future<SafetyDepositRecordModel?> getDepositRecordData(Map<String,dynamic> params) async{
    try {
      final result = await MSXRequest().get(path: depositRecordList,queryParameters:params);

      if(result is Map<String, dynamic>){
        return SafetyDepositRecordModel.fromJson(result);
      }
      return null;
    } catch (e, stackTrace) {
      return null;
    }
  }
  // 获取绑定签名消息
  Future<String?> getSignMessage(String walletAddress) async{

    try {
      final result = await MSXRequest().post(
          path: getWalletSignMessage + '?address=$walletAddress',
      );
      return result;
    } catch (e, stackTrace) {
      return null;
    }
  }

  //绑定保险库
 Future<SafetyBindStatusModel?> toBindSafety({required Map<String,String> parameters,CancelToken? cancelToken}) async{
    try{
      MSXLoading.show();
      final result = await MSXRequest().postJson(
        path: bindSafety,
        data: parameters,
      );
      if(result is Map<String, dynamic>){
        return SafetyBindStatusModel.fromJson(result);
      }
      return null;
    }catch(e){
      return null;
    }finally{
      MSXLoading.dismiss();
    }

 }

 //解绑保险库
 Future<SafetyStatusModel?> toUnbindSafety({CancelToken? cancelToken}) async{
   try{
     MSXLoading.show();
     final result = await MSXRequest().post(path: unbindSafety);

     if(result is Map<String, dynamic>){
       return SafetyStatusModel.fromJson(result);
     }
     return null;
   }catch(e){
     return null;
   }finally{
     MSXLoading.dismiss();
   }
 }

  //停用保险库
  Future<SafetyStatusModel?> toStopSafety({CancelToken? cancelToken}) async{
    try{
      MSXLoading.show();
      final result = await MSXRequest().post(path: stopSafety,
          cancelToken: cancelToken
      );
      if(result is Map<String, dynamic>){
        return SafetyStatusModel.fromJson(result);
      }
      return null;
    }catch(e){
      return null;
    }finally{
      MSXLoading.dismiss();
    }
  }

  //启用保险库
  Future<SafetyStatusModel?> toStartSafety({CancelToken? cancelToken}) async{
    try{
      MSXLoading.show();
      final result = await MSXRequest().post(path: startSafety,cancelToken: cancelToken);
      if(result is Map<String, dynamic>){
        return SafetyStatusModel.fromJson(result);
      }
      return null;
    }catch(e){
      return null;
    }finally{
      MSXLoading.dismiss();
    }
  }

  //开通自动转存功能
  Future<bool> openAutoDepositState({
    required Map<String, dynamic> params,
  }) async {
    try {
      final res =
      await MSXRequest().post(path: openAutoDeposit, data: params);

       bool isSuccess = false;
      if (res is Map<String, dynamic>) {
        isSuccess = res["result"];
      }
      return isSuccess;
    } catch (e) {
      return false;
    }
  }


  //自动存入功能-币种配置列表
  Future<AutoDepositModel?> getAutoDepositList({required Map<String,dynamic> params,CancelToken? cancelToken}) async{
    try{
      MSXLoading.show();
      final result = await MSXRequest().get(path: autoDepositList,
          queryParameters: params,
          cancelToken: cancelToken);

      if(result is Map<String, dynamic>){
        return AutoDepositModel.fromJson(result);
      }
      return null;
    }catch(e){
      return null;
    }finally{
      MSXLoading.dismiss();
    }
  }

  //自动转存开关
  Future<SafetySingleSwitchModel?> setCoinSwitch({ //0开启了 1 关闭了 2 接口失败
    required Map<String, dynamic> params,
  }) async {
    try {
      final res =
      await MSXRequest().post(path: coinSwitchPath, data: params);
      if (res is Map<String, dynamic>) {
        return SafetySingleSwitchModel.fromJson(res);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  //单币种输入内容提交
  Future<bool> setCoinInput({
    required Map<String, dynamic> params,
  }) async {
    try {
      final res = await MSXRequest().post(path: coinInputPath, data: params);

      bool isSuccess = false;
      if (res is Map<String, dynamic>) {
        isSuccess = res["result"];

      }
      return isSuccess;
    } catch (e) {
      return false;
    }
  }
}
