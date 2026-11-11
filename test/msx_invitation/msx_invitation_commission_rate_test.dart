import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';

void main() {
  group('MSXInvitationUtils.formatCommissionRate', () {
    test('接口比例 × 100 转百分比，不受 double 精度影响', () {
      // 0.58 * 100 在 double 下为 57.99999999999999，回归：不能被截断成 57.99%
      expect(MSXInvitationUtils.formatCommissionRate(0.58), '58%');
      expect(MSXInvitationUtils.formatCommissionRate(0.42), '42%');
      expect(MSXInvitationUtils.formatCommissionRate(0.29), '29%');
      expect(MSXInvitationUtils.formatCommissionRate(0.1), '10%');
    });

    test('保留两位小数并截断多余位', () {
      expect(MSXInvitationUtils.formatCommissionRate(0.2309), '23.09%');
      expect(MSXInvitationUtils.formatCommissionRate(0.126), '12.6%');
      expect(MSXInvitationUtils.formatCommissionRate(0.123456), '12.34%');
    });

    test('边界值：0、1 和空值', () {
      expect(MSXInvitationUtils.formatCommissionRate(0), '0%');
      expect(MSXInvitationUtils.formatCommissionRate(1), '100%');
      expect(MSXInvitationUtils.formatCommissionRate(null), '--');
    });

    test('NaN、Infinity 等非有限数返回占位符而不是抛异常', () {
      expect(MSXInvitationUtils.formatCommissionRate(double.nan), '--');
      expect(MSXInvitationUtils.formatCommissionRate(double.infinity), '--');
      expect(MSXInvitationUtils.formatCommissionRate(double.negativeInfinity),
          '--');
    });

    test('科学计数法表示的极小比例可正常解析', () {
      // 1e-7.toString() 为 "1e-7"，换算后为 0.00001%，截断两位小数后为 0%
      expect(MSXInvitationUtils.formatCommissionRate(1e-7), '0%');
    });
  });

  group('MSXInviteCodeListItemModel 返佣比例展示', () {
    test('我的/好友比例直接按接口比例 × 100 展示，不乘全局返佣系数', () {
      final item = MSXInviteCodeListItemModel.fromJson({
        'selfCommissionRate': 0.42,
        'inviteeCommissionRate': 0.58,
      });

      expect(item.getSelfRate(), '42%');
      expect(item.getFriendRate(), '58%');
    });

    test('接口未返回比例时按 0% 展示', () {
      final item = MSXInviteCodeListItemModel.fromJson({});

      expect(item.getSelfRate(), '0%');
      expect(item.getFriendRate(), '0%');
    });
  });

  group('MSXInvitationFriendItem 好友记录返佣比例展示', () {
    test('普通返佣比例按「我的/好友」展示，比例 × 100 且不乘全局返佣系数', () {
      final item = MSXInvitationFriendItem.fromJson({
        'selfCommissionRate': 0.42,
        'inviteeCommissionRate': 0.58,
      });

      expect(item.getRebateRateText(), '42%/58%');
    });

    test('合伙人现货、合约返佣比例分别展示且不受 double 精度影响', () {
      final item = MSXInvitationFriendItem.fromJson({
        'selfSpotCommissionRate': 0.58,
        'inviteeSpotCommissionRate': 0.29,
        'selfFuturesCommissionRate': 0.2309,
        'inviteeFuturesCommissionRate': 0.123456,
      });

      expect(item.getSpotRateText(), '58%/29%');
      expect(item.getFuturesRateText(), '23.09%/12.34%');
    });

    test('接口未返回比例时按 0% 展示', () {
      final item = MSXInvitationFriendItem.fromJson({});

      expect(item.getRebateRateText(), '0%/0%');
      expect(item.getSpotRateText(), '0%/0%');
      expect(item.getFuturesRateText(), '0%/0%');
    });
  });

  group('MSXInvitationUtils Decimal 份额工具', () {
    test('formatCommissionRateDecimal 与 num 版本规则一致', () {
      expect(MSXInvitationUtils.formatCommissionRateDecimal(Decimal.parse('0.58')), '58%');
      expect(MSXInvitationUtils.formatCommissionRateDecimal(Decimal.parse('0.211599')), '21.15%');
      expect(MSXInvitationUtils.formatCommissionRateDecimal(Decimal.one - Decimal.parse('0.2115')), '78.85%');
      expect(MSXInvitationUtils.formatCommissionRateDecimal(Decimal.zero), '0%');
      expect(MSXInvitationUtils.formatCommissionRateDecimal(null), '--');
    });

    test('toCommissionShare 在解析边界转 Decimal 并限制在 0～1', () {
      expect(MSXInvitationUtils.toCommissionShare(0.2115), Decimal.parse('0.2115'));
      expect(MSXInvitationUtils.toCommissionShare(1), Decimal.one);
      expect(MSXInvitationUtils.toCommissionShare(0), Decimal.zero);
      expect(MSXInvitationUtils.toCommissionShare(1.5), Decimal.one);
      expect(MSXInvitationUtils.toCommissionShare(-0.1), Decimal.zero);
      expect(MSXInvitationUtils.toCommissionShare(null), isNull);
      expect(MSXInvitationUtils.toCommissionShare(double.nan), isNull);
    });
  });

  group('MSXInvitationUtils 合伙人份额换算', () {
    test('partnerSelfRate = 总率 × 份额，精确且不超过总率', () {
      expect(MSXInvitationUtils.partnerSelfRate(Decimal.parse('0.45'), Decimal.parse('0.4')), Decimal.parse('0.18'));
      expect(MSXInvitationUtils.partnerSelfRate(Decimal.parse('0.3'), Decimal.one), Decimal.parse('0.3'));
      expect(MSXInvitationUtils.partnerSelfRate(Decimal.parse('0.3'), Decimal.zero), Decimal.zero);
      // 无限小数份额截断到 18 位，结果不超过总率
      final share = MSXInvitationUtils.partnerShare(Decimal.parse('0.3'), Decimal.parse('0.1'))!;
      final self = MSXInvitationUtils.partnerSelfRate(Decimal.parse('0.3'), share);
      expect(self <= Decimal.parse('0.1'), isTrue);
      expect(self.scale <= 18, isTrue);
    });

    test('partnerShare 由本人实际返佣率反推份额并钳位', () {
      expect(MSXInvitationUtils.partnerShare(Decimal.parse('0.4'), Decimal.parse('0.1')), Decimal.parse('0.25'));
      expect(MSXInvitationUtils.partnerShare(Decimal.parse('0.4'), Decimal.parse('0.5')), Decimal.one);
      expect(MSXInvitationUtils.partnerShare(Decimal.parse('0.4'), Decimal.zero), Decimal.zero);
      expect(MSXInvitationUtils.partnerShare(Decimal.zero, Decimal.parse('0.1')), isNull);
      expect(MSXInvitationUtils.partnerShare(null, Decimal.parse('0.1')), isNull);
      expect(MSXInvitationUtils.partnerShare(Decimal.parse('0.4'), null), isNull);
    });
  });

  group('MSXInvitationUtils.reachesTradeLimit 申请合伙人门槛', () {
    test('按 Decimal 精确比较，达到或超过门槛可申请', () {
      expect(MSXInvitationUtils.reachesTradeLimit('100000', '100000'), isTrue);
      expect(MSXInvitationUtils.reachesTradeLimit('100000.0001', '100000'), isTrue);
      expect(MSXInvitationUtils.reachesTradeLimit('99999.9999', '100000'), isFalse);
      // double 下 0.1 + 0.2 != 0.3，Decimal 字符串比较不受影响
      expect(MSXInvitationUtils.reachesTradeLimit('0.3', '0.30'), isTrue);
    });

    test('大额与超长小数不丢精度', () {
      expect(
          MSXInvitationUtils.reachesTradeLimit(
              '12345678901234567890.000000000000000001', '12345678901234567890'),
          isTrue);
      expect(
          MSXInvitationUtils.reachesTradeLimit(
              '12345678901234567889.999999999999999999', '12345678901234567890'),
          isFalse);
    });

    test('字段缺失按 0 处理，与原逻辑一致', () {
      expect(MSXInvitationUtils.reachesTradeLimit(null, null), isTrue);
      expect(MSXInvitationUtils.reachesTradeLimit(null, '100'), isFalse);
      expect(MSXInvitationUtils.reachesTradeLimit('100', null), isTrue);
    });

    test('非法数值不抛异常且不开放申请', () {
      expect(MSXInvitationUtils.reachesTradeLimit('abc', '100'), isFalse);
      expect(MSXInvitationUtils.reachesTradeLimit('100', ''), isFalse);
      expect(MSXInvitationUtils.reachesTradeLimit('1,000', '100'), isFalse);
    });
  });
}
