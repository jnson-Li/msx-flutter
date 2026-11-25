import 'package:msx/msx_untils/msx_mmkv_util.dart';


class MSXWalletPrefs {
  /// 是否显示杠杆0资产
  static void setVisibleLeverNoAsset(bool assetStatus) async {

    await MSXMMKVUtil.setBoolAsync('isVisibleMarginNoAsset', assetStatus);
  }

  /// 是否显示总览0资产账户
  static void setVisibleOverViewNoAsset(bool assetStatus) async {

    await MSXMMKVUtil.setBoolAsync('isVisibleNoOverViewAsset', assetStatus);
  }

  /// 获取是否显示总览0资产账户
  static Future<bool?> getVisibleOverViewNoAsset() async {

    var sp = await MSXMMKVUtil.getBoolAsync('isVisibleNoOverViewAsset');
    return sp ?? true;
  }

  /// 是否显示隐藏金额
  static void setAssetIsEyes(bool assetStatus) async {

    await MSXMMKVUtil.setBoolAsync('asset_isEyes', assetStatus);
  }

  /// 获取是否显示隐藏金额
  static Future<bool?> getAssetIsEyes() async {

    var sp = await MSXMMKVUtil.getBoolAsync('asset_isEyes');
    return sp ?? true;
  }

  /// 是否显示现货0资产
  static void setVisibleSpotNoAsset(bool assetStatus) async {

    await MSXMMKVUtil.setBoolAsync('isVisibleNoSpotAsset', assetStatus);
  }

  /// 获取是否显示现货0资产
  static Future<bool?> getVisibleSpotNoAsset() async {

    var sp = await MSXMMKVUtil.getBoolAsync('isVisibleNoSpotAsset');
    return sp ?? true;
  }

  /// 获取是否显示杠杆0资产
  static Future<bool?> getVisibleLeverNoAsset() async {

    var sp = await MSXMMKVUtil.getBoolAsync('isVisibleMarginNoAsset');
    return sp ?? true;
  }

  /// 获取是否显示U合约0资产
  static Future<bool?> getVisibleFuturesUNoAsset() async {

    var sp = await MSXMMKVUtil.getBoolAsync('isVisibleFuturesUNoAsset');
    return sp ?? true;
  }

  /// 是否显示U合约0资产
  static Future setVisibleFuturesUNoAsset(bool assetStatus) async {

    return await MSXMMKVUtil.setBoolAsync('isVisibleFuturesUNoAsset', assetStatus);
  }

  /// 是否显示币合约0资产
  static Future setVisibleFuturesBNoAsset(bool assetStatus) async {

    return await MSXMMKVUtil.setBoolAsync('isVisibleFuturesBNoAsset', assetStatus);
  }

  /// 获取是否显示币合约0资产
  static Future<bool?> getVisibleFuturesBNoAsset() async {

    var sp = await MSXMMKVUtil.getBoolAsync('isVisibleFuturesBNoAsset');
    return sp ?? true;
  }

  /// 获取是否显示币合约0资产
  static Future<bool?> getVisibleFinancialNoAsset() async {

    var sp = await MSXMMKVUtil.getBoolAsync('isVisibleFinancialNoAsset');
    return sp ?? true;
  }

  /// 是否显示币合约0资产
  static void setVisibleFinancialNoAsset(bool assetStatus) async {

    await MSXMMKVUtil.setBoolAsync(
      'isVisibleFinancialNoAsset', assetStatus,
    );
  }


}
