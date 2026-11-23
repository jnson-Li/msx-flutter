import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';

/// 合约、现货总返佣率均为 45%，档位即我占总返佣率的份额（0 ~ 100%）
MSXInviteCodeSplit _split({required int contract, required int spot}) =>
    MSXInviteCodeSplit(
      contract: MSXRebateShare('0.45', contract),
      spot: MSXRebateShare('0.45', spot),
    );

void main() {
  setUp(() => MSXConsoleMock.latency = Duration.zero);

  group('邀请码返佣分配（与 App 一致：份额 0 ~ 100%）', () {
    test('滑块固定 0 ~ 100 档，好友份额 = 100% − 我的份额，比例精确', () {
      final share = MSXRebateShare('0.45', 18);
      expect(share.steps, 100);
      expect(share.selfShare, Decimal.parse('0.18'));
      expect(share.friendShare, Decimal.parse('0.82'));
      expect(share.selfRate, '0.18');
      expect(share.friendRate, '0.82');
      // 提交：总返佣率取上限，本人实际返佣率 = 总率 × 份额
      expect(share.maxRate, '0.45');
      expect(share.selfCommissionRate, '0.081');
    });

    test('默认我的 0%、好友 100%；拖到最右我的 100%、好友 0%，提交本人返佣率等于总率', () {
      final zero = MSXRebateShare('0.45');
      expect(zero.selfRate, '0');
      expect(zero.friendRate, '1');
      expect(zero.selfCommissionRate, '0');

      final full = MSXRebateShare('0.45', 100);
      expect(full.selfRate, '1');
      expect(full.friendRate, '0');
      expect(full.selfCommissionRate, '0.45');
    });

    test('档位超出范围时截断到 0 ~ 100', () {
      expect(MSXRebateShare('0.45', 999).step, 100);
      expect(MSXRebateShare('0.45', -3).step, 0);
    });

    test('总率不是整数百分比时按份额相乘，不丢精度', () {
      final share = MSXRebateShare('0.455', 33);
      expect(share.selfCommissionRate, '0.15015');
      expect(MSXRebateShare('0.455', 100).selfCommissionRate, '0.455');
      // 18 位小数之后向下截断
      expect(
        MSXRebateShare('0.123456789012345678', 1).selfCommissionRate,
        '0.001234567890123456',
      );
    });

    test('总率缺失、非法或超出 (0, 1] 时视为没有可分配返佣', () {
      for (final raw in [null, '', 'abc', '0', '-0.1', '1.5']) {
        final share = MSXRebateShare(raw, 10);
        expect(share.available, isFalse, reason: '$raw');
        expect(share.steps, 0, reason: '$raw');
        expect(share.step, 0, reason: '$raw');
        expect(share.selfRate, '0', reason: '$raw');
        expect(share.friendRate, '0', reason: '$raw');
        expect(share.selfCommissionRate, '0', reason: '$raw');
      }
      expect(MSXRebateShare('1').available, isTrue);
      expect(MSXRebateShare('1', 100).selfCommissionRate, '1');
    });

    test('合约和现货总率相互独立', () {
      final split = MSXInviteCodeSplit(
        contract: MSXRebateShare('0.45', 18),
        spot: MSXRebateShare('0.3', 10),
      );
      expect(split.contract.friendRate, '0.82');
      expect(split.spot.friendRate, '0.9');
      expect(split.contract.selfCommissionRate, '0.081');
      expect(split.spot.selfCommissionRate, '0.03');
    });
  });

  group('输入规则', () {
    test('邀请码为 4–12 位字母或数字', () {
      expect(MSXPromotionRules.isValidCode('MSX2026'), isTrue);
      expect(MSXPromotionRules.isValidCode('abcd'), isTrue);
      expect(MSXPromotionRules.isValidCode('MS'), isFalse);
      expect(MSXPromotionRules.isValidCode('ABCDEFGHIJKLM'), isFalse);
      expect(MSXPromotionRules.isValidCode('MSX-26'), isFalse);
      expect(MSXPromotionRules.isValidCode('邀请码码'), isFalse);
    });

  });

  group('邀请码 Controller', () {
    test('加载列表和返佣比例，创建后重新拉取列表，新邀请码排在最前', () async {
      final controller = MSXConsoleInviteCodeController();
      await controller.load();
      expect(controller.status.value, MSXConsoleLoadStatus.content);
      expect(controller.allowance.value?.contract, '0.45');

      final result = await controller.createInviteCode(
        code: ' msx2026 ',
        remark: '活动推广',
        split: _split(contract: 30, spot: 20),
      );
      expect(result, MSXConsoleSubmitResult.success);
      expect(controller.codes.first.code, 'MSX2026');
      // 合约总率 45%、份额 30%：本人 13.5%，好友 31.5%
      expect(controller.codes.first.myRate, '0.135');
      expect(controller.codes.first.friendRate, '0.315');
      // 合约、现货拆分比例各按自己的上限和份额：现货总率 45%、份额 20% → 本人 9%，好友 36%
      expect(controller.codes.first.myFutureRate, '0.135');
      expect(controller.codes.first.friendFutureRate, '0.315');
      expect(controller.codes.first.mySpotRate, '0.09');
      expect(controller.codes.first.friendSpotRate, '0.36');
      expect(controller.codes.first.remark, '活动推广');
    });

    test('我的占比为 0 也可以创建；邀请码不合法或没有可分配上限时不发起创建', () async {
      final controller = MSXConsoleInviteCodeController();
      await controller.load();
      expect(
        await controller.createInviteCode(
          code: 'MSX2026',
          remark: '',
          split: _split(contract: 0, spot: 0),
        ),
        MSXConsoleSubmitResult.success,
      );
      expect(controller.codes.length, 2);

      for (final code in ['M-1', 'MS', 'ABCDEFGHIJKLM']) {
        expect(
          await controller.createInviteCode(
            code: code,
            remark: '',
            split: _split(contract: 30, spot: 30),
          ),
          MSXConsoleSubmitResult.ignored,
          reason: code,
        );
      }
      expect(
        await controller.createInviteCode(
          code: 'MSX2027',
          remark: '',
          split: MSXInviteCodeSplit(
            contract: MSXRebateShare(null),
            spot: MSXRebateShare('0.45', 10),
          ),
        ),
        MSXConsoleSubmitResult.ignored,
      );
      expect(controller.codes.length, 2);
    });

    test('修改备注后列表同步更新', () async {
      final controller = MSXConsoleInviteCodeController();
      await controller.load();
      await controller.saveRemark('1', '  渠道 A  ');
      expect(controller.codes.single.remark, '渠道 A');
    });

    test('写操作失败返回失败结果，提交中重复触发被忽略', () async {
      final failing = MSXConsoleInviteCodeController(
        dataSource: MSXConsolePromotionMockDataSource(
          scenario: MSXConsoleMockScenario.error,
        ),
      );
      expect(
        await failing.saveRemark('1', 'x'),
        MSXConsoleSubmitResult.failed,
      );

      final controller = MSXConsoleInviteCodeController();
      final first = controller.saveRemark('1', 'a');
      expect(
        await controller.saveRemark('1', 'b'),
        MSXConsoleSubmitResult.ignored,
      );
      expect(await first, MSXConsoleSubmitResult.success);
    });

    test('没有邀请码时为空状态，加载失败为错误状态', () async {
      final empty = MSXConsoleInviteCodeController(
        dataSource: MSXConsolePromotionMockDataSource(
          scenario: MSXConsoleMockScenario.empty,
        ),
      );
      await empty.load();
      expect(empty.status.value, MSXConsoleLoadStatus.empty);

      final failing = MSXConsoleInviteCodeController(
        dataSource: MSXConsolePromotionMockDataSource(
          scenario: MSXConsoleMockScenario.error,
        ),
      );
      await failing.load();
      expect(failing.status.value, MSXConsoleLoadStatus.error);
    });
  });

}
