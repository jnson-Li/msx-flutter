import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';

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
          'spotSelfCommissionRate': null,
          'futureSelfCommissionRate': null,
          'spotInviteeCommissionRate': null,
          'futureInviteeCommissionRate': null,
          'partnerSpotSelfCommissionRate': null,
          'partnerSpotInviteeCommissionRate': null,
          'partnerFutureSelfCommissionRate': null,
          'partnerFutureInviteeCommissionRate': null,
        },
        {
          'id': 2,
          'inviteCode': 'APOKG3',
          'inviteNum': null,
          'inviteeCommissionRate': null,
          'isDefault': null,
          'remark': 'TUPI',
          'selfCommissionRate': null,
          'spotSelfCommissionRate': null,
          'futureSelfCommissionRate': null,
          'spotInviteeCommissionRate': null,
          'futureInviteeCommissionRate': null,
          'partnerSpotSelfCommissionRate': null,
          'partnerSpotInviteeCommissionRate': null,
          'partnerFutureSelfCommissionRate': null,
          'partnerFutureInviteeCommissionRate': null,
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

    test('最高返佣比例以整数下发时可解析', () {
      expect(
          MSXCommissionLevelHigh.fromJson({'highCommissionRate': 1})
              .getStringRate(),
          '100%');
      expect(
          MSXCommissionLevelHigh.fromJson({'highCommissionRate': 0})
              .getStringRate(),
          '0%');
      expect(
          MSXProfileInfo.fromJson({'highCommissionRate': 1}).highCommissionRate,
          1);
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
        'spotSelfCommissionRate': 0.18,
        'futureSelfCommissionRate': 0.216,
        'spotInviteeCommissionRate': 0.82,
        'futureInviteeCommissionRate': 0.784,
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

  group('MSXInviteCodeListItemModel 双份额解析', () {
    test('解析现货/合约份额，整数 0、1 下发不抛类型异常', () {
      final item = MSXInviteCodeListItemModel.fromJson({
        'selfCommissionRate': 1,
        'inviteeCommissionRate': 0,
        'spotSelfCommissionRate': 1,
        'futureSelfCommissionRate': 0.216,
        'spotInviteeCommissionRate': 0,
        'futureInviteeCommissionRate': 0.784,
      });

      expect(item.templateSpotSelfRate, 1);
      expect(item.templateFutureSelfRate, 0.216);
      expect(item.toJson()['futureInviteeCommissionRate'], 0.784);
      expect(item.getSelfRate(), '100%');
    });

    test('未下发独立份额时新建默认值回退旧统一份额，0 不回退', () {
      final item = MSXInviteCodeListItemModel.fromJson({
        'selfCommissionRate': 0.3,
        'spotSelfCommissionRate': 0,
      });

      expect(item.templateSpotSelfRate, 0);
      expect(item.templateFutureSelfRate, 0.3);
    });
  });

  group('MSXInviteCodeListItemModel 方案列表合约/现货文案', () {
    test('按「合约/现货」拼接我的与好友比例', () {
      final item = MSXInviteCodeListItemModel.fromJson({
        'futureSelfCommissionRate': 0.5,
        'spotSelfCommissionRate': 0.3,
        'futureInviteeCommissionRate': 0.5,
        'spotInviteeCommissionRate': 0.7,
      });

      expect(item.getSelfFutureSpotRateText(), '50%/30%');
      expect(item.getFriendFutureSpotRateText(), '50%/70%');
    });

    test('整数 0、1 与精度边界正确展示', () {
      final item = MSXInviteCodeListItemModel.fromJson({
        'futureSelfCommissionRate': 1,
        'spotSelfCommissionRate': 0.58,
        'futureInviteeCommissionRate': 0,
        'spotInviteeCommissionRate': 0.42,
      });

      expect(item.getSelfFutureSpotRateText(), '100%/58%');
      expect(item.getFriendFutureSpotRateText(), '0%/42%');
    });

    test('缺少独立份额时回退旧统一份额，全部缺失显示 --', () {
      final legacy = MSXInviteCodeListItemModel.fromJson({
        'selfCommissionRate': 0.2,
        'inviteeCommissionRate': 0.8,
        'futureSelfCommissionRate': 0.6,
      });
      expect(legacy.getSelfFutureSpotRateText(), '60%/20%');
      expect(legacy.getFriendFutureSpotRateText(), '80%/80%');

      final empty = MSXInviteCodeListItemModel.fromJson({});
      expect(empty.getSelfFutureSpotRateText(), '--/--');
      expect(empty.getFriendFutureSpotRateText(), '--/--');
    });
  });

  group('MSXInviteCodeListItemModel 合伙人比例', () {
    final json = {
      'selfCommissionRate': 0.5,
      'inviteeCommissionRate': 0.5,
      'partnerFutureSelfCommissionRate': 0.25,
      'partnerSpotSelfCommissionRate': 1,
      'partnerFutureInviteeCommissionRate': 0.15,
      'partnerSpotInviteeCommissionRate': 0,
    };

    test('合伙人读取 partner* 实际返佣率，整数下发可解析', () {
      final item = MSXInviteCodeListItemModel.fromJson(json);

      expect(item.getSelfFutureSpotRateText(isPartner: true), '25%/100%');
      expect(item.getFriendFutureSpotRateText(isPartner: true), '15%/0%');
      expect(item.toJson()['partnerSpotSelfCommissionRate'], 1);
    });

    test('普通用户不读取 partner* 字段', () {
      final item = MSXInviteCodeListItemModel.fromJson(json);

      expect(item.getSelfFutureSpotRateText(), '50%/50%');
      expect(item.getFriendFutureSpotRateText(), '50%/50%');
    });

    test('合伙人缺少 partner* 字段时显示 --，不回退旧份额字段', () {
      final item = MSXInviteCodeListItemModel.fromJson({
        'selfCommissionRate': 0.5,
        'futureSelfCommissionRate': 0.4,
      });

      expect(item.getSelfFutureSpotRateText(isPartner: true), '--/--');
      expect(item.getFriendFutureSpotRateText(isPartner: true), '--/--');
    });
  });

  group('MSXInvitationFriendItem 被邀请人比例', () {
    test('普通用户按「合约/现货」展示我的与好友份额，整数 0、1 可解析', () {
      final item = MSXInvitationFriendItem.fromJson({
        'userId': 1001,
        'selfCommissionRate': 1,
        'inviteeCommissionRate': 0,
        'spotSelfCommissionRate': 1,
        'futureSelfCommissionRate': 0.216,
        'spotInviteeCommissionRate': 0,
        'futureInviteeCommissionRate': 0.784,
      });

      expect(item.getSelfFutureSpotRateText(), '21.6%/100%');
      expect(item.getFriendFutureSpotRateText(), '78.4%/0%');
      expect(item.toJson()['futureSelfCommissionRate'], 0.216);
    });

    test('普通用户缺少独立份额时回退旧统一份额，均缺失显示 --', () {
      final legacy = MSXInvitationFriendItem.fromJson({
        'selfCommissionRate': 0.3,
        'inviteeCommissionRate': 0.7,
        'futureSelfCommissionRate': 0.6,
      });
      expect(legacy.getSelfFutureSpotRateText(), '60%/30%');
      expect(legacy.getFriendFutureSpotRateText(), '70%/70%');

      final empty = MSXInvitationFriendItem.fromJson({});
      expect(empty.getSelfFutureSpotRateText(), '--/--');
      expect(empty.getFriendFutureSpotRateText(), '--/--');
    });

    test('合伙人读取 self*/invitee* 实际返佣率，整数下发可解析', () {
      final item = MSXInvitationFriendItem.fromJson({
        'selfCommissionRate': 0.5,
        'inviteeCommissionRate': 0.5,
        'selfFuturesCommissionRate': 0.45,
        'selfSpotCommissionRate': 0,
        'inviteeFuturesCommissionRate': 0.15,
        'inviteeSpotCommissionRate': 1,
      });

      expect(item.getSelfFutureSpotRateText(isPartner: true), '45%/0%');
      expect(item.getFriendFutureSpotRateText(isPartner: true), '15%/100%');
      // 同一数据按普通用户读取时不使用合伙人字段
      expect(item.getSelfFutureSpotRateText(), '50%/50%');
    });

    test('合伙人缺少实际返佣率时显示 --，不回退份额字段', () {
      final item = MSXInvitationFriendItem.fromJson({
        'selfCommissionRate': 0.5,
        'futureSelfCommissionRate': 0.4,
      });

      expect(item.getSelfFutureSpotRateText(isPartner: true), '--/--');
      expect(item.getFriendFutureSpotRateText(isPartner: true), '--/--');
    });
  });

  group('MSXCommissionLimit 可分配上限解析', () {
    test('字符串上限解析为精确 Decimal', () {
      final limit = MSXCommissionLimit.fromJson({
        'spotMaxCommissionRate': '0.30',
        'futureMaxCommissionRate': '0.4',
      });

      expect(limit.spotMaxRate, Decimal.parse('0.3'));
      expect(limit.futureMaxRate, Decimal.parse('0.4'));
      expect(limit.toJson()['spotMaxCommissionRate'], '0.30');
    });

    test('数值下发也按字符串保存，上限为 1 合法', () {
      final limit = MSXCommissionLimit.fromJson({
        'spotMaxCommissionRate': 1,
        'futureMaxCommissionRate': 0.45,
      });

      expect(limit.spotMaxRate, Decimal.one);
      expect(limit.futureMaxRate, Decimal.parse('0.45'));
    });

    test('缺失、非法、≤0 或 >1 时视为不可用', () {
      final limit = MSXCommissionLimit.fromJson({
        'spotMaxCommissionRate': 'abc',
        'futureMaxCommissionRate': '0',
      });
      expect(limit.spotMaxRate, isNull);
      expect(limit.futureMaxRate, isNull);

      expect(
          MSXCommissionLimit.fromJson({'spotMaxCommissionRate': '30'})
              .spotMaxRate,
          isNull);
      expect(
          MSXCommissionLimit.fromJson({'spotMaxCommissionRate': '-0.1'})
              .spotMaxRate,
          isNull);
      expect(MSXCommissionLimit.fromJson({}).futureMaxRate, isNull);
    });
  });

  group('MSXProfileInfo 邀请卡片返佣比例取值', () {
    String fmt(num? rate) => MSXInvitationUtils.formatCommissionRate(rate);

    test('普通用户按合约、现货独立份额展示', () {
      final info = MSXProfileInfo.fromJson({
        'isPartner': false,
        'selfCommissionRate': 0.2115,
        'inviteeCommissionRate': 0.7885,
        'spotSelfCommissionRate': 0.2115,
        'futureSelfCommissionRate': 0.216,
        'spotInviteeCommissionRate': 0.7885,
        'futureInviteeCommissionRate': 0.784,
      });

      expect(fmt(info.displayFutureSelfRate), '21.6%');
      expect(fmt(info.displayFutureInviteeRate), '78.4%');
      expect(fmt(info.displaySpotSelfRate), '21.15%');
      expect(fmt(info.displaySpotInviteeRate), '78.85%');
    });

    test('份额以整数 1/0 下发时可解析，且 0 不回退旧字段', () {
      final info = MSXProfileInfo.fromJson({
        'selfCommissionRate': 0.5,
        'inviteeCommissionRate': 0.5,
        'spotSelfCommissionRate': 1,
        'futureSelfCommissionRate': 1,
        'spotInviteeCommissionRate': 0,
        'futureInviteeCommissionRate': 0,
      });

      expect(fmt(info.displayFutureSelfRate), '100%');
      expect(fmt(info.displayFutureInviteeRate), '0%');
      expect(fmt(info.displaySpotSelfRate), '100%');
      expect(fmt(info.displaySpotInviteeRate), '0%');
    });

    test('普通用户未下发双份额字段时回退旧统一份额', () {
      final info = MSXProfileInfo.fromJson({
        'selfCommissionRate': 0.3,
        'inviteeCommissionRate': 0.7,
        'futureSelfCommissionRate': 0.4,
      });

      expect(fmt(info.displayFutureSelfRate), '40%');
      expect(fmt(info.displayFutureInviteeRate), '70%');
      expect(fmt(info.displaySpotSelfRate), '30%');
      expect(fmt(info.displaySpotInviteeRate), '70%');
    });

    test('合伙人使用角色实际返佣字段，不受普通份额影响', () {
      final info = MSXProfileInfo.fromJson({
        'isPartner': true,
        'spotSelfCommissionRate': 0.9,
        'futureSelfCommissionRate': 0.9,
        'partnerSpotSelfCommissionRate': 0.2,
        'partnerSpotInviteeCommissionRate': 0.1,
        'partnerFutureSelfCommissionRate': 0.25,
        'partnerFutureInviteeCommissionRate': 0.15,
      });

      expect(fmt(info.displayFutureSelfRate), '25%');
      expect(fmt(info.displayFutureInviteeRate), '15%');
      expect(fmt(info.displaySpotSelfRate), '20%');
      expect(fmt(info.displaySpotInviteeRate), '10%');
    });

    test('比例字段全部缺失时展示占位符', () {
      final info = MSXProfileInfo.fromJson({});

      expect(fmt(info.displayFutureSelfRate), '--');
      expect(fmt(info.displaySpotInviteeRate), '--');
    });
  });
}
