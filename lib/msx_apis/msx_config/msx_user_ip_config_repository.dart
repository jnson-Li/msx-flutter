import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_apis/msx_config/msx_current_user_api_city_code_repository.dart';
//获取城市code的工具根据登录态或非登录态选择code
class MSXUserIpConfigRepository {
  MSXUserIpConfigRepository._internal();

  static final MSXUserIpConfigRepository _singleton = MSXUserIpConfigRepository._internal();

  factory MSXUserIpConfigRepository() => _singleton;

  String? _cachedCityCode;
  bool _isLoading = false;
  Completer<String?>? _completer;

  /// 获取城市代码
  Future<String?> getCityCode() async {
    // 如果已经有缓存，直接返回
    if (_cachedCityCode != null) {
      return _cachedCityCode;
    }

    // 如果正在加载，等待同一个请求完成
    if (_isLoading && _completer != null) {
      return await _completer!.future;
    }

    _isLoading = true;
    _completer = Completer<String?>();

    try {
      // 先检查登录状态和本地信息
      if (MSXUserInfoManager().isLogin()) {
        // 已登录：判断是否kyc过
        final kycId = MSXUserInfoManager().getUserInfo()?.kycAuthCountryId;

        if (kycId != null) {
          _cachedCityCode = kycId.toString();
          _completer!.complete(_cachedCityCode);
          return _cachedCityCode;
        }

        // 如果没kyc过，就拿注册国家的code
        final countryCode = MSXUserInfoManager().getUserInfo()?.regCountryId;

        if (countryCode != null) {
          _cachedCityCode = countryCode.toString();
          _completer!.complete(_cachedCityCode);
          return _cachedCityCode;
        }else{
          // 获取失败了
          final result = await MSXCurrentUserApiCityCodeRepository().getCityCode();

          _cachedCityCode = result?.toString();
          _completer!.complete(_cachedCityCode);
          return _cachedCityCode;
        }
      }else{
        // 未登录或本地没有信息：请求接口获取
        final result = await MSXCurrentUserApiCityCodeRepository().getCityCode();

        _cachedCityCode = result?.toString();
        _completer!.complete(_cachedCityCode);
        return _cachedCityCode;
      }
    } catch (e) {
      _completer!.complete(null);
      return null;
    } finally {
      _isLoading = false;
      _completer = null;
    }
  }


  /// 清除缓存
  void clearCache() {
    _cachedCityCode = null;
  }

  /// 手动设置城市代码(登录成功了之后)
  void setCityCode() {
    final kycId = MSXUserInfoManager().getUserInfo()?.kycAuthCountryId;
    if(kycId != null){
      _cachedCityCode = kycId.toString();
    }else{
      final countryCode = MSXUserInfoManager().getUserInfo()?.regCountryId;
      if(countryCode!=null){
        _cachedCityCode = countryCode.toString();
      }
    }
  }
}