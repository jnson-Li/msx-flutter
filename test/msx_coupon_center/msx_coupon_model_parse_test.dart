import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';

void main() {
  group('MSXCouponModel.fromJson 真实接口字段解析', () {
    test('完整字段按服务端类型解析', () {
      final model = MSXCouponModel.fromJson(const {
        'recordId': 'rec-1',
        'id': 'rec-1',
        'rewardId': 'reward-1',
        'cardType': 3,
        'status': 2,
        'faceValue': 100,
        'rewardUnit': 'USDT',
        'sourceType': 3,
        'sourceName': '活动奖励',
        'expireAt': 1750000000000,
        'activatedAt': 1740000000000,
        'acquiredAt': 1730000000000,
        'trialFundType': 1,
        'lossDeductRatio': 0.5,
        'displayTitleLangs': [
          {'langKey': 'en', 'content': 'Contract Trial Bonus'},
          {'langKey': 'zh_CN', 'content': '合约体验金'},
        ],
        'displayDetailLangs': [
          {'langKey': 'zh_CN', 'content': '规则一'},
        ],
        'displayDetail': '规则兜底',
        'applicableScenarios': '合约交易',
      });

      expect(model.recordId, 'rec-1');
      expect(model.rewardId, 'reward-1');
      expect(model.couponType, MSXCouponType.contractTrial);
      expect(model.status, MSXCouponStatus.toActivate);
      expect(model.faceValue, 100);
      expect(model.rewardUnit, 'USDT');
      expect(model.sourceType, 3);
      expect(model.sourceName, '活动奖励');
      expect(model.expireAt, 1750000000000);
      expect(model.activatedAt, 1740000000000);
      expect(model.acquiredAt, 1730000000000);
      expect(model.trialFundType, 1);
      expect(model.lossDeductRatio, 0.5);
      expect(model.displayTitleLangs, hasLength(2));
      expect(model.displayTitleLangs[1].content, '合约体验金');
      expect(model.displayDetailLangs.single.content, '规则一');
      expect(model.displayDetail, '规则兜底');
      expect(model.applicableScenarios, '合约交易');
    });

    test('字符串数值字段容错解析', () {
      final model = MSXCouponModel.fromJson(const {
        'recordId': 12,
        'cardType': '2',
        'status': '3',
        'faceValue': '8.5',
        'sourceType': '4',
        'trialFundType': '2',
        'lossDeductRatio': '0.25',
      });

      expect(model.recordId, '12');
      expect(model.couponType, MSXCouponType.contractFee);
      expect(model.status, MSXCouponStatus.usable);
      expect(model.faceValue, 8.5);
      expect(model.sourceType, 4);
      expect(model.trialFundType, 2);
      expect(model.lossDeductRatio, 0.25);
    });

    test('非法或缺失字段回落到安全默认值', () {
      final model = MSXCouponModel.fromJson(const {
        'cardType': 99,
        'status': 99,
      });

      expect(model.couponType, MSXCouponType.all);
      // 未知状态值回落为已过期，保证禁用态兜底
      expect(model.status, MSXCouponStatus.expired);
      expect(model.faceValue, isNull);
      expect(model.displayTitleLangs, isEmpty);
      expect(model.displayDetailLangs, isEmpty);
    });

    test('status 缺失时回落为 all，由 UI 层 default 分支兜底禁用样式', () {
      final model = MSXCouponModel.fromJson(const {'rewardId': 'r1'});

      expect(model.status, MSXCouponStatus.all);
      expect(model.rewardId, 'r1');
    });
  });

  group('MSXCouponPageResult.fromJson 分页解析', () {
    test('data 为对象时解析 list/total/hasMore', () {
      final result = MSXCouponPageResult.fromJson(const {
        'data': {
          'list': [
            {'rewardId': 'r1', 'cardType': 1, 'status': 3},
            {'rewardId': 'r2', 'cardType': 2, 'status': 2},
          ],
          'total': 12,
          'pageSize': 10,
          'hasMore': true,
        },
      });

      expect(result.list, hasLength(2));
      expect(result.list[0].rewardId, 'r1');
      expect(result.list[1].couponType, MSXCouponType.contractFee);
      expect(result.total, 12);
      expect(result.hasMore, isTrue);
    });

    test('data 为数组时按列表解析且无更多', () {
      final result = MSXCouponPageResult.fromJson(const {
        'data': [
          {'rewardId': 'r1', 'status': 4},
        ],
      });

      expect(result.list, hasLength(1));
      expect(result.list.single.status, MSXCouponStatus.expired);
      expect(result.hasMore, isFalse);
      expect(result.total, 0);
    });

    test('hasMore 缺省时按返回条数是否满页推断', () {
      final fullPage = MSXCouponPageResult.fromJson({
        'data': {
          'list': List.generate(10, (i) => {'rewardId': 'r$i'}),
          'pageSize': 10,
        },
      });
      final partialPage = MSXCouponPageResult.fromJson({
        'data': {
          'list': List.generate(3, (i) => {'rewardId': 'r$i'}),
          'pageSize': 10,
        },
      });

      expect(fullPage.hasMore, isTrue);
      expect(partialPage.hasMore, isFalse);
    });

    test('data 缺失或非法时返回空结果', () {
      expect(MSXCouponPageResult.fromJson(const {}).list, isEmpty);
      expect(
        MSXCouponPageResult.fromJson(const {'data': null}).hasMore,
        isFalse,
      );
    });
  });
}
