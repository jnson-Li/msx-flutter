import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_modal.dart';

void main() {
  group('币币合约开通状态只认 open 字段', () {
    test('open=false 且 rwaOpen=true：币币合约未开通，不受 RWA 字段影响', () {
      // 与抓包一致：账户对象有值、RWA 合约已开通，但币币合约未开通。
      final info = MSXContractAccountInfo.fromJson({
        'accountId': 337679026381,
        'rwaOpen': true,
        'rwaOpenState': 'OPENED',
        'allowTrade': true,
        'allowOpenPosition': true,
        'state': 0,
        'open': false,
      });
      expect(MSXContractAccountInfo.openStatusOf(info), isFalse);
    });

    test('open=true 为已开通，即使 rwaOpen=false', () {
      final info = MSXContractAccountInfo.fromJson({
        'accountId': 1,
        'rwaOpen': false,
        'open': true,
      });
      expect(MSXContractAccountInfo.openStatusOf(info), isTrue);
    });

    test('data 为 null 按未开通', () {
      expect(MSXContractAccountInfo.openStatusOf(null), isFalse);
    });

    test('open 缺失按未知，不因账户有值就当成已开通', () {
      final info = MSXContractAccountInfo.fromJson({
        'accountId': 1,
        'rwaOpen': true,
        'allowTrade': true,
      });
      expect(MSXContractAccountInfo.openStatusOf(info), isNull);
    });

    test('open 类型不是 bool（字符串、数字、null）按未知，不抛异常', () {
      for (final value in <Object?>['true', 1, null]) {
        final info = MSXContractAccountInfo.fromJson({'open': value});
        expect(MSXContractAccountInfo.openStatusOf(info), isNull,
            reason: 'open=$value');
      }
    });

    test('空对象按未知', () {
      expect(
        MSXContractAccountInfo.openStatusOf(
            MSXContractAccountInfo.fromJson(<String, dynamic>{})),
        isNull,
      );
    });
  });
}
