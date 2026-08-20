import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


class MSXHomeAdUtil {
  final kAdShowHistoryKey = 'AdShowHistoryList';
  final kAdShowHistoryKeyV2 = 'AdShowHistoryListV2';

  void saveLastOpenV2({int type = 0})  {
    var lastOpenConfig = '${DateTime.now().millisecondsSinceEpoch},$type';
    MSXMMKVUtil.setString(kAdShowHistoryKeyV2, lastOpenConfig);
  }

  Future<bool> getOverTimeTypeV2() async {

    final lastOpenConfig = MSXMMKVUtil.getString(kAdShowHistoryKeyV2);
    if (lastOpenConfig != null && lastOpenConfig.isNotEmpty) {
      final datas = lastOpenConfig.split(',');
      final overTimeType = datas.elementAtOrNull(1)?.toInt();
      return overTimeType == 1 ? true : false;
    }
    return false;
  }

  Future<List<MSXHomeAdModel?>> getAvailableAdV2({List<MSXHomeAdModel>? ads}) async {
    if (ads != null && ads.isNotEmpty) {

      final lastOpenConfig = MSXMMKVUtil.getString(kAdShowHistoryKeyV2);
      if (lastOpenConfig != null && lastOpenConfig.isNotEmpty) {
        final datas = lastOpenConfig.split(',');
        final lastOpenTime = datas.firstOrNull?.toInt();
        final overTimeType = datas.elementAtOrNull(1)?.toInt();
        if (lastOpenTime != null) {
          //默认12H内不再重复弹框
          if (overTimeType == 0) {
            final differenceTime = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastOpenTime));
            final difference = differenceTime.inHours;
            if (difference < 12) {
              return [];
            }
          }
          //勾选1天不弹框
          else {
            final lastOpenDate = DateTime.fromMillisecondsSinceEpoch(lastOpenTime);
            if (lastOpenDate.isToday) {
              return [];
            }
          }
        }
      }
      return ads;
    }
    return [];
  }

  Future<MSXHomeAdModel?> getAvailableAd({List<MSXHomeAdModel>? ads}) async {
    if (ads != null && ads.isNotEmpty) {

      final historyList = MSXMMKVUtil.getStringList(kAdShowHistoryKey);

      var showHistory = <String>[];
      var availableAds = <MSXHomeAdModel>[];
      for (var ad in ads) {
        bool isAvailable = true;
        for (var history in (historyList ?? <String>[])) {
          final datas = history.split(',');
          if (ad.code != null && ad.code == datas.firstOrNull) {
            // 上次展示时间
            final lastOpenTime = datas.elementAtOrNull(1)?.toInt();
            if (lastOpenTime != null) {
              final difference = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastOpenTime)).inDays;
              if (difference == 0) {
                showHistory.add(history);
                // 展示次数
                final times = datas.lastOrNull?.toInt() ?? 0;
                if (times >= (ad.dailyDisplayTimes ?? 0)) {
                  isAvailable = false;
                }
              }
            }
            break;
          }
        }
        if (isAvailable) {
          availableAds.add(ad);
        }
      }
      if (availableAds.isNotEmpty) {
        // 随机广告
        final showAd = availableAds[Random().nextInt(availableAds.length)];

        // 保存展示历史
        var saveList = <String>[];
        bool isContain = false;
        for (var history in showHistory) {
          final datas = history.split(',');
          if (showAd.code != null && showAd.code == datas.firstOrNull) {
            isContain = true;
            var lastOpenTime = datas.elementAtOrNull(1)?.toInt();
            var times = (datas.lastOrNull?.toInt() ?? 0) + 1;
            saveList.add('${showAd.code},$lastOpenTime,$times');
          } else {
            saveList.add(history);
          }
        }
        if (isContain == false) {
          saveList.add('${showAd.code},${DateTime.now().millisecondsSinceEpoch},1');
        }
        MSXMMKVUtil.setStringList(kAdShowHistoryKey, saveList);
        return showAd;
      } else {
        return null;
      }
    } else {
      return null;
    }
  }
}
