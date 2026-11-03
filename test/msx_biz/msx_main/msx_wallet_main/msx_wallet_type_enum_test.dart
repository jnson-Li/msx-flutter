import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';

void main() {
  group('账单详情类型', () {
    test('按服务端字符串解析充值、提现和分发', () {
      expect(MSXBillDetailEnum.fromString('1'), MSXBillDetailEnum.deposite);
      expect(MSXBillDetailEnum.fromString('2'), MSXBillDetailEnum.withdrawl);
      expect(MSXBillDetailEnum.fromString('3'), MSXBillDetailEnum.distribute);
    });

    test('缺失、未知值或数字类型都解析不到，由详情页按充值兜底', () {
      expect(MSXBillDetailEnum.fromString(null), isNull);
      expect(MSXBillDetailEnum.fromString('9'), isNull);
      expect(MSXBillDetailEnum.fromString(1), isNull);
    });
  });

  group('充值状态码', () {
    test('2 进行中、3 成功、4 失败', () {
      expect(MSXDepositStatusExtension.value(2), MSXDepositStatus.pending);
      expect(MSXDepositStatusExtension.value(3), MSXDepositStatus.success);
      expect(MSXDepositStatusExtension.value(4), MSXDepositStatus.failure);
    });
  });

  group('提现状态码', () {
    test('每个状态码对应各自的提现状态', () {
      const expected = {
        -1: MSXWithdrawStatus.submit,
        0: MSXWithdrawStatus.audit,
        1: MSXWithdrawStatus.hasAudit,
        2: MSXWithdrawStatus.transferCoin,
        3: MSXWithdrawStatus.success,
        4: MSXWithdrawStatus.failure,
        5: MSXWithdrawStatus.cancel,
        6: MSXWithdrawStatus.review,
      };
      expected.forEach((code, status) {
        expect(MSXWithdrawStatusExtension.value(code), status,
            reason: 'status code $code');
      });
    });
  });

  group('状态文案', () {
    setUp(() async {
      await Lokalise.initMock();
    });

    Future<BuildContext> mount(WidgetTester tester) async {
      late BuildContext captured;
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Builder(builder: (context) {
          captured = context;
          return const SizedBox();
        }),
      ));
      await tester.pumpAndSettle();
      return captured;
    }

    testWidgets('已审核和打币中都显示打币中，审核中和复审中文案不同', (tester) async {
      final context = await mount(tester);
      final l10n = Lt.of(context);
      final expected = {
        MSXWithdrawStatus.submit: l10n.withdraw_apply,
        MSXWithdrawStatus.audit: l10n.wallet_withdraw_status_review,
        MSXWithdrawStatus.review: l10n.withdraw_review,
        MSXWithdrawStatus.hasAudit: l10n.withdraw_coining,
        MSXWithdrawStatus.transferCoin: l10n.withdraw_coining,
        MSXWithdrawStatus.success: l10n.withdraw_success,
        MSXWithdrawStatus.failure: l10n.wallet_deposit_failure,
        MSXWithdrawStatus.cancel: l10n.wallet_deposit_cancel,
      };
      expect(expected.keys, containsAll(MSXWithdrawStatus.values));
      expected.forEach((status, text) {
        expect(status.text(context), text, reason: status.name);
      });
    });

    testWidgets('充值三种状态各有对应文案', (tester) async {
      final context = await mount(tester);
      final l10n = Lt.of(context);
      expect(
          MSXDepositStatus.pending.text(context), l10n.wallet_deposit_pending);
      expect(MSXDepositStatus.success.text(context), l10n.withdraw_success);
      expect(
          MSXDepositStatus.failure.text(context), l10n.wallet_deposit_failure);
    });
  });
}
