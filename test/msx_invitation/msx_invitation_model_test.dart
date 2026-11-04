import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';

void main() {
  group('分页列表模型解析', () {
    test('MSXInviteCodeList 解析分页信息与邀请码条目，toJson 可还原', () {
      final json = {
        'totalCount': 2,
        'pageCount': 1,
        'items': [
          {'id': 1, 'inviteCode': 'URTLL9', 'isDefault': true, 'inviteNum': 3},
          {'id': 2, 'inviteCode': 'APOKG3', 'remark': 'TUPI'},
        ],
      };

      final list = MSXInviteCodeList.fromJson(json);

      expect(list.totalCount, 2);
      expect(list.items?.length, 2);
      expect(list.items?.first?.isDefault, isTrue);
      expect(list.items?.first?.inviteNum, 3);
      expect(list.items?.last?.remark, 'TUPI');
      expect(list.toJson()['items'], [
        {
          'id': 1,
          'inviteCode': 'URTLL9',
          'inviteNum': 3,
          'inviteeCommissionRate': null,
          'isDefault': true,
          'remark': null,
          'selfCommissionRate': null,
        },
        {
          'id': 2,
          'inviteCode': 'APOKG3',
          'inviteNum': null,
          'inviteeCommissionRate': null,
          'isDefault': null,
          'remark': 'TUPI',
          'selfCommissionRate': null,
        },
      ]);
    });

    test('列表字段缺失时 items 为 null，空数组时为空列表', () {
      expect(MSXInviteCodeList.fromJson({}).items, isNull);
      expect(MSXInvitees.fromJson({}).items, isNull);
      expect(MSXInvitationFriend.fromJson({}).items, isNull);
      expect(MSXInvitationFriend.fromJson({'items': []}).items, isEmpty);
    });

    test('MSXInvitees 解析翻页标记与好友条目', () {
      final invitees = MSXInvitees.fromJson({
        'hasNext': true,
        'hasPrev': false,
        'items': [
          {'id': 1, 'userId': 1001, 'regTime': 1700000000000}
        ],
      });

      expect(invitees.hasNext, isTrue);
      expect(invitees.hasPrev, isFalse);
      expect(invitees.items?.single?.id, 1);
      expect(invitees.items?.single?.regTime, 1700000000000);
    });

    test('MSXInvitationFriend 解析好友交易状态、封禁状态与合伙人返佣比例', () {
      final friend = MSXInvitationFriend.fromJson({
        'hasNext': false,
        'items': [
          {
            'userId': 1001,
            'regTime': 1700000000000,
            'isTrade': true,
            'isLoginLimit': false,
            'selfSpotCommissionRate': 0.3,
            'inviteeFuturesCommissionRate': 0.1,
          }
        ],
      }).items!.single!;

      expect(friend.isTrade, isTrue);
      expect(friend.isLoginLimit, isFalse);
      expect(friend.selfSpotCommissionRate, 0.3);
      expect(friend.inviteeFuturesCommissionRate, 0.1);
    });
  });

  group('合伙人模型解析', () {
    test('MSXPartnerLevelBean 解析等级、返佣比例与月交易门槛', () {
      final level = MSXPartnerLevelBean.fromJson({
        'level': 'LV2',
        'spotCommissionRate': 0.4,
        'futuresCommissionRate': 0.5,
        'monthTradeLimit': 50000,
      });

      expect(level.level, 'LV2');
      expect(level.futuresCommissionRate, 0.5);
      expect(level.toJson()['monthTradeLimit'], 50000);
    });

    test('MSXChannelApply 解析审核状态与拒绝原因', () {
      final apply = MSXChannelApply.fromJson({
        'auditStatus': 2,
        'id': 9,
        'rejectionReason': '资料不完整',
        'time': 1700000000000,
      });

      expect(apply.auditStatus, 2);
      expect(apply.rejectionReason, '资料不完整');
      expect(apply.toJson()['time'], 1700000000000);
    });
  });

  group('MSXCommissionLevelHigh 最高返佣比例文案', () {
    test('按比例 × 100 展示，不出现 double 精度误差和多余的 .0', () {
      // 回归：原实现 0.58 显示为 57.99999999999999%，0.3 显示为 30.0%
      expect(MSXCommissionLevelHigh(highCommissionRate: 0.58).getStringRate(),
          '58%');
      expect(MSXCommissionLevelHigh(highCommissionRate: 0.3).getStringRate(),
          '30%');
      expect(MSXCommissionLevelHigh(highCommissionRate: 0.125).getStringRate(),
          '12.5%');
    });

    test('接口未返回最高返佣时按 0% 展示', () {
      expect(MSXCommissionLevelHigh.fromJson({}).getStringRate(), '0%');
    });
  });

  group('MSXProfileInfo 返佣信息解析', () {
    test('解析我的/好友返佣比例、合伙人比例与账户状态，toJson 可还原', () {
      final json = {
        'highCommissionRate': 0.3,
        'inviteCode': 'URTLL9',
        'selfCommissionRate': 0.18,
        'inviteeCommissionRate': 0.12,
        'partnerSpotSelfCommissionRate': 0.2,
        'partnerSpotInviteeCommissionRate': 0.1,
        'partnerFutureSelfCommissionRate': 0.25,
        'partnerFutureInviteeCommissionRate': 0.2,
        'isPartner': true,
        'isLoginLimit': false,
        'isDirector': true,
        'bindBD': false,
        'spotCommissionRate': 0.3,
        'futureCommissionRate': 0.45,
      };

      final info = MSXProfileInfo.fromJson(json);

      expect(info.inviteCode, 'URTLL9');
      expect(info.partnerFutureSelfCommissionRate, 0.25);
      expect(info.isDirector, isTrue);
      expect(info.bindBD, isFalse);
      expect(info.toJson(), json);
    });
  });
}
