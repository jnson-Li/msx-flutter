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
}
