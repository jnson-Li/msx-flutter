
import 'dart:convert';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_keys.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

class MSXJCFuturesCacheManager {

  // 保存合约分区数据到缓存中
  void savePlateList({
    required bool isUBased,
    required List<MSXPlateConfig>? list,
  }) {
    if (list == null) {
      return;
    }
    final List<String> datas = [];
    for (var element in list) {
      final encode = element.toMap();
      final jsonString = jsonEncode(encode);
      datas.add(jsonString);
    }
    if (datas.isEmpty) {
      return;
    }
    //
    final plateListKey = isUBased ? kFuturesPlateListCacheUBased : kFuturesPlateListCacheCBased;
    //
    // LocalDataStore().setStringList(plateListKey, datas);
    MSXMMKVUtil.setStringList(
      plateListKey, datas,
    );
  }

  // 获取分区的缓存数据
  Future<List<MSXPlateConfig>?> getPlateList({
    required bool isUBased
  }) async {
    final plateListKey = isUBased ? kFuturesPlateListCacheUBased : kFuturesPlateListCacheCBased;

    final value = MSXMMKVUtil.getStringList(plateListKey);
    final List<MSXPlateConfig> datas = [];
    if (value is List<String>) {
      for (var element in value) {
        final json = jsonDecode(element);
        final config = MSXPlateConfig.fromJson(json);
        datas.add(config);
      }
    }
    return datas;
  }

}