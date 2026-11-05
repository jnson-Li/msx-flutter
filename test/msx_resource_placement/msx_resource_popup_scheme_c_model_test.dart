import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';

void main() {
  group('方案 C 弹窗列表模型解析与冷却状态字段测试', () {
    test(
        '解析 freqMinutes、兼容旧字段 freqHours（按 ×60 折算为分钟）、解析 coolingDown 与 nextAvailableTime 并过滤无效 freqMinutes<=0',
        () {
      final rawPayload = <String, dynamic>{
        'serverTime': 1710000000000,
        'globalConfig': <String, dynamic>{
          'configValue': 1,
          'status': 2,
          'coolingDown': true,
          'nextAvailableTime': 1710000060000,
        },
        'list': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 14,
            'page': 'home',
            'sort': 1,
            'contentMode': 2,
            'isDarkMode': 0,
            'isLogin': 2,
            'freqType': 2,
            'freqMinutes': 5,
            'isGlobalFreq': 1,
            'coolingDown': true,
            'nextAvailableTime': 1710000300000,
            'dayIcon': 'https://cdn.msx.com/popup_a.png',
            'link': 'msxpro://app.com/futures/trade',
          },
          // 兼容旧字段 freqHours=2：按 ×60 折算为 120 分钟
          <String, dynamic>{
            'id': 15,
            'page': 'home',
            'sort': 2,
            'contentMode': 2,
            'isDarkMode': 0,
            'isLogin': 2,
            'freqType': 2,
            'freqHours': 2,
            'dayIcon': 'https://cdn.msx.com/popup_b.png',
            'link': 'msxpro://app.com/spot/trade',
          },
          // freqType=2 但未提供有效间隔（freqMinutes<=0 且无 freqHours）的脏数据应被过滤
          <String, dynamic>{
            'id': 16,
            'page': 'home',
            'sort': 3,
            'contentMode': 2,
            'isDarkMode': 0,
            'isLogin': 2,
            'freqType': 2,
            'freqMinutes': 0,
            'dayIcon': 'https://cdn.msx.com/popup_invalid.png',
            'link': 'msxpro://app.com/spot/trade',
          },
        ],
      };

      expect(resolveResourceServerTimeMs(rawPayload), 1710000000000);
      expect(resolveGlobalFrequencyMinutes(rawPayload), 1);
      expect(resolveGlobalCoolingDown(rawPayload), isTrue);
      expect(resolveGlobalNextAvailableTimeMs(rawPayload), 1710000060000);

      final popups = normalizePopupList(rawPayload);
      expect(popups.length, 2);

      final popupA = popups[0];
      expect(popupA.id, '14');
      expect(popupA.frequencyType, MSXPopupFrequencyType.everyNMinutes);
      expect(popupA.frequencyMinutes, 5);
      expect(popupA.globalFrequency, isTrue);
      expect(popupA.coolingDown, isTrue);
      expect(popupA.nextAvailableTimeMs, 1710000300000);

      final popupB = popups[1];
      expect(popupB.id, '15');
      expect(popupB.frequencyType, MSXPopupFrequencyType.everyNMinutes);
      expect(popupB.frequencyMinutes, 120);
      expect(popupB.coolingDown, isFalse);
      expect(popupB.nextAvailableTimeMs, isNull);
    });

    test('当 globalConfig.status=1（关闭）时忽略服务端全局冷却标记与下次可用时间', () {
      final disabledPayload = <String, dynamic>{
        'server_time': '1710000000000',
        'global_config': <String, dynamic>{
          'config_value': 1,
          'status': 1,
          'cooling_down': true,
          'next_available_time': 1710000060000,
        },
      };

      expect(resolveResourceServerTimeMs(disabledPayload), 1710000000000);
      expect(resolveGlobalFrequencyMinutes(disabledPayload), 0);
      expect(resolveGlobalCoolingDown(disabledPayload), isFalse);
      expect(resolveGlobalNextAvailableTimeMs(disabledPayload), isNull);
    });
  });
}
