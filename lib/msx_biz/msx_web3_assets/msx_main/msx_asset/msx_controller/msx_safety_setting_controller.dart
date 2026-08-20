import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_spot_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_saftey_wallet_manger.dart';

class MSXSafetySettingController extends MSXBaseController {
  //第一个按钮是否停用
  final RxBool startValut = true.obs;

  //第二个按钮是否解开绑定保险库
  final RxBool bindValut = true.obs;
  bool _isDisposed = false;
  late CancelToken _stopCancelToken;
  late CancelToken _startCancelToken;
  late CancelToken _unbindCancelToken;
  late CancelToken _bindCancelToken;
  final RxBool getResult = false.obs;

  @override
  void onInit() {
    super.onInit();
    _stopCancelToken = CancelToken();
    _startCancelToken = CancelToken();
    _unbindCancelToken = CancelToken();
    _bindCancelToken = CancelToken();
  }

  Future getSafetyStatus(BuildContext ctx) async {

    try{
        var networkResult = await _checkNetworkForIOS();
        if(!networkResult){
          XCMToast.error(ctx.l10n().network_error_and_retry);
          return ;
        }

      MSXLoading.show();
      final result = await MSXSafetyWalletManger.instance.getSafetyWalletInfo();

      if(result !=null){
        getResult.value = true;
        startValut.value = result.openStatus == 1;
        bindValut.value = result.bindStatus == 1;
      }

    }catch(e){
    }finally{
      MSXLoading.dismiss();
    }
  }

  Future<bool?> toStopSafety() async {

    if (_isDisposed) return null;
    try {

      if(Platform.isIOS){
        var networkResult = await _checkNetworkForIOS();
        if(!networkResult){
          return null;
        }
      }

      if (!_isDisposed) {
        MSXLoading.show();
      }
      if (!_stopCancelToken.isCancelled) {
        _stopCancelToken.cancel();
      }
      _stopCancelToken = CancelToken();
      var result = await MSXSafetyWalletSpotRepository().toStopSafety(cancelToken: _stopCancelToken);

      if (_isDisposed) return null;
      if (result != null) {
        startValut.value = result.openStatus == 2;

        return true;
      }

      return false;
    } catch (e) {

      return false;
    } finally {
      if (!_isDisposed) {
        MSXLoading.dismiss();
      }
    }
  }

  Future<bool?> toStartSafety() async {
    if (_isDisposed) return null;
    try {

      if(Platform.isIOS){
        var networkResult = await _checkNetworkForIOS();
        if(!networkResult){
          return null;
        }
      }

      if (!_isDisposed) {
        MSXLoading.show();
      }
      if (!_startCancelToken.isCancelled) {
        _startCancelToken.cancel();
      }
      _startCancelToken = CancelToken();
      var result = await MSXSafetyWalletSpotRepository().toStartSafety(cancelToken: _startCancelToken);

      if (_isDisposed) return null;
      if (result != null) {
        startValut.value = result.openStatus == 1;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    } finally {
      if (!_isDisposed) {
        MSXLoading.dismiss();
      }
    }
  }

  Future<bool?> bindSafety({required Map<String,String> parameters}) async {
    if (_isDisposed) return null;
    try {

      if(Platform.isIOS){
        var networkResult = await _checkNetworkForIOS();
        if(!networkResult){
          return null;
        }
      }

      if (!_isDisposed) {
        MSXLoading.show();
      }
      if (!_bindCancelToken.isCancelled) {
        _bindCancelToken.cancel();
      }
      _bindCancelToken = CancelToken();
      var result = await MSXSafetyWalletSpotRepository().toBindSafety(parameters:parameters,cancelToken: _bindCancelToken);

      if (_isDisposed) return null;
      if (result != null) {
        bindValut.value = result.bindStatus == 1;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    } finally {
      if (!_isDisposed) {
        MSXLoading.dismiss();
      }
    }
  }

  Future<bool?> unbindSafety() async {
    if (_isDisposed) return null;
    try {

      if(Platform.isIOS){
        var networkResult = await _checkNetworkForIOS();
        if(!networkResult){
          return null;
        }
      }

      if (!_isDisposed) {
        MSXLoading.show();
      }
      if (!_unbindCancelToken.isCancelled) {
        _unbindCancelToken.cancel();
      }
      _unbindCancelToken = CancelToken();
      var result = await MSXSafetyWalletSpotRepository().toUnbindSafety(cancelToken: _unbindCancelToken);
      if (_isDisposed) return null;
      if (result != null) {
        bindValut.value = result.bindStatus == 2;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    } finally {
      if (!_isDisposed) {
        MSXLoading.dismiss();
      }
    }
  }

  @override
  void onClose() {
    super.onClose();
    _isDisposed = true;
    _stopCancelToken.cancel();
    _startCancelToken.cancel();
    _unbindCancelToken.cancel();
    _bindCancelToken.cancel();
  }



  Future<bool> _checkNetworkForIOS() async {

    try {

      var connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult != ConnectivityResult.none) {
        return true;
      }

      //ios 貌似connectivityResult有延迟，而且没准，所以在lookup一个
      final result = await InternetAddress.lookup('example.com')
          .timeout(Duration(seconds: 3));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

}
