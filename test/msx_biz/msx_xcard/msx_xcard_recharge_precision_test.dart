import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_recharge_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_recharge_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';

/// 可编程充卡仓储测试桩：支持模拟任意费率配置、并发慢请求、加载失败及异常提交响应
class RechargePrecisionFakeRepository extends MSXXCardRepository {
  RechargePrecisionFakeRepository()
      : super(
          getHandler: ({required String path, Map<String, dynamic>? queryParameters}) async {
            if (path == MSXXCard2FaService.getFaCheckItemPath) {
              return <String, dynamic>{
                'faCheckId': 'fa_check_mock_000000000000000002',
                'faType': 2,
                'faLastEnable': false,
                'faItems': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'validateItemType': 2,
                    'priority': 1,
                    'msgType': 'USER_2011',
                  },
                ],
              };
            }
            if (path == MSXXCard2FaService.checkSendCodePath) {
              return true;
            }
            if (path == MSXXCard2FaService.getFaResultV2Path) {
              return <String, dynamic>{
                'faResultId': 'fa_res_test_00000000000000123456',
              };
            }
            return null;
          },
        );
  Future<dynamic> Function(Map<String, dynamic> data)? onGetRechargeData;
  Future<dynamic> Function(Map<String, dynamic> data)? onRechargeSubmit;

  Map<String, dynamic>? lastRechargeSubmitParams;

  @override
  Future<dynamic> getRechargeData(Map<String, dynamic> data) async {
    if (onGetRechargeData != null) {
      return onGetRechargeData!(data);
    }
    return <String, dynamic>{
      'xcardBal': '6675.64',
      'cardNumber': '409636******1210',
      'minAmt': '10',
      'maxAmt': '500',
      'feeRate': '0.015',
      'fixedFee': '0.5',
    };
  }

  @override
  Future<dynamic> rechargeUserSubmit(Map<String, dynamic> data) async {
    lastRechargeSubmitParams = data;
    if (onRechargeSubmit != null) {
      return onRechargeSubmit!(data);
    }
    return super.rechargeUserSubmit(data);
  }
}

/// 构建带完整多语言代理的测试宿主应用
Widget _buildHostApp(Widget child) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  test('XCard 充值配置的字符串费率 0.58 精确用于费用和到账预览', () async {
    final repository = RechargePrecisionFakeRepository()
      ..onGetRechargeData = (_) async => <String, dynamic>{
            'xcardBal': '1000',
            'minAmt': '10',
            'maxAmt': '500',
            'feeRate': '0.58',
            'fixedFee': '0',
          };
    final controller = MSXXCardRechargeController(
      cardNo: 'fixture-card',
      repository: repository,
    );
    addTearDown(controller.onClose);
    await controller.fetchRechargeData();
    controller.setAmount('100');

    expect(controller.formattedFeeRatePercent, '58');
    expect(controller.fee, Decimal.parse('58'));
    expect(controller.expectedAmountReceived, Decimal.parse('42'));
    expect(controller.totalCost, Decimal.parse('158'));
  });

  group('MSXXCardRechargeController & Dialog - 纯 Decimal 精度、最大限额与异常竞态测试', () {
    test('纯 Decimal 向下截断无二进制浮点误差（0.29 不再丢失为 0.28）且费率公式与 Web 一致', () async {
      expect(
        MSXXCardRechargeController.floorTo2Decimals(Decimal.parse('0.29')),
        Decimal.parse('0.29'),
      );
      expect(
        MSXXCardRechargeController.floorTo2Decimals(Decimal.parse('0.07')),
        Decimal.parse('0.07'),
      );
      expect(
        MSXXCardRechargeController.floorTo2Decimals(
          Decimal.parse('99999999.299'),
        ),
        Decimal.parse('99999999.29'),
      );

      final repo = RechargePrecisionFakeRepository()
        ..onGetRechargeData = (_) async => <String, dynamic>{
              'xcardBal': '99999999.299',
              'cardNumber': '409636******1210',
              'minAmt': '10',
              'maxAmt': '500',
              'feeRate': '0.015',
              'fixedFee': '0.5',
            };

      final ctrl = MSXXCardRechargeController(
        cardNo: 'CARD_NO_1210',
        repository: repo,
      );
      await ctrl.fetchRechargeData();

      expect(ctrl.formattedBalance, '99999999.29');
      expect(ctrl.formattedFeeRatePercent, '1.5');

      // 低于阈值 minAmt * (1 + feeRate) = 10.15 时，预计到账不提前扣费
      ctrl.setAmount('10');
      expect(ctrl.fee, Decimal.parse('0.65'));
      expect(ctrl.expectedAmountReceived, Decimal.parse('10'));
      expect(ctrl.totalCost, Decimal.parse('10.65'));

      // 高于阈值 10.15 时：输入 100，fee = 100 * 0.015 + 0.5 = 2，预计到账 = 98，合计 = 102
      ctrl.setAmount('100');
      expect(ctrl.fee, Decimal.parse('2'));
      expect(ctrl.expectedAmountReceived, Decimal.parse('98'));
      expect(ctrl.totalCost, Decimal.parse('102'));
      expect(ctrl.canConfirm, isTrue);

      // 点击“全部”时受 maxAmt = 500 约束，填入 500
      ctrl.handleUseAll();
      expect(ctrl.amount.value, '500');
      expect(ctrl.canConfirm, isTrue);

      // 超出 maxAmt = 500 时（如输入 600，即使余额充足），必须提示最大限额且不显示“去划转”
      ctrl.setAmount('600');
      expect(ctrl.amountErrorType.value, MSXXCardRechargeErrorType.aboveMax);
      expect(ctrl.amountError.value, '充值金额不能大于最大充值金额 500 USDT');
      expect(ctrl.canConfirm, isFalse);

      ctrl.onClose();
    });

    test('fetchRechargeData 并发序号保护：慢响应返回不会覆盖最新成功配置', () async {
      final firstCompleter = Completer<Map<String, dynamic>>();
      final secondCompleter = Completer<Map<String, dynamic>>();
      int callIndex = 0;

      final repo = RechargePrecisionFakeRepository()
        ..onGetRechargeData = (_) {
          callIndex++;
          return callIndex == 1
              ? firstCompleter.future
              : secondCompleter.future;
        };

      final ctrl = MSXXCardRechargeController(
        cardNo: 'CARD_NO_1210',
        repository: repo,
      );

      final f1 = ctrl.fetchRechargeData();
      final f2 = ctrl.fetchRechargeData();

      // 第二个请求先返回最新余额 888.88
      secondCompleter.complete(<String, dynamic>{
        'xcardBal': '888.88',
        'minAmt': '10',
        'maxAmt': '1000',
        'feeRate': '0',
        'fixedFee': '0',
      });
      await f2;
      expect(ctrl.formattedBalance, '888.88');

      // 第一个旧请求随后返回旧余额 12.34，应被丢弃
      firstCompleter.complete(<String, dynamic>{
        'xcardBal': '12.34',
        'minAmt': '10',
        'maxAmt': '1000',
        'feeRate': '0',
        'fixedFee': '0',
      });
      await f1;
      expect(ctrl.formattedBalance, '888.88');
      ctrl.onClose();
    });

    testWidgets('充卡配置加载失败时展示 -- 与重试横幅，重试成功后恢复可用；提交异常响应不被误判成功', (tester) async {
      bool shouldFailLoad = true;
      bool rechargeSuccessCalled = false;

      final repo = RechargePrecisionFakeRepository()
        ..onGetRechargeData = (_) async {
          if (shouldFailLoad) {
            throw Exception('network timeout');
          }
          return <String, dynamic>{
            'xcardBal': '300.29',
            'cardNumber': '409636******1210',
            'minAmt': '10',
            'maxAmt': '500',
            'feeRate': '0',
            'fixedFee': '0',
          };
        }
        // 模拟异常空响应 null（未经 _postMutation 归一化），必须判定为失败而非成功
        ..onRechargeSubmit = (_) async => null;

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_recharge_btn'),
              onPressed: () => showXCardRechargeDialog(
                context,
                'CARD_NO_1210',
                repository: repo,
                onSuccess: () => rechargeSuccessCalled = true,
              ),
              child: const Text('打开充卡'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_recharge_btn')));
      await tester.pumpAndSettle();

      // 加载失败时展示“--”和重试提示，不展示伪造的 $0
      expect(find.text('--'), findsOneWidget);
      expect(find.text('数据加载失败，请点击重试'), findsOneWidget);
      expect(find.byKey(const Key('xcard_recharge_retry_btn')), findsOneWidget);

      final ctrl = Get.find<MSXXCardRechargeController>();
      expect(ctrl.canConfirm, isFalse);

      // 点击“重试”恢复正常数据加载
      shouldFailLoad = false;
      await tester.tap(find.byKey(const Key('xcard_recharge_retry_btn')));
      await tester.pumpAndSettle();

      expect(find.text('\$300.29'), findsOneWidget);
      expect(find.text('数据加载失败，请点击重试'), findsNothing);

      // 输入 50 并提交，由于 onRechargeSubmit 返回 null（无 code == 0），必须报错并保留验证弹窗
      await tester.enterText(
        find.byKey(const Key('xcard_recharge_amount_field')),
        '50',
      );
      await tester.pumpAndSettle();
      expect(ctrl.canConfirm, isTrue);

      await tester.tap(find.byKey(const Key('xcard_recharge_submit_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.enterText(
        find.byKey(const Key('xcard_verify_pinput')),
        '123456',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(rechargeSuccessCalled, isFalse);
      expect(find.byType(MSXXCardVerifyDialog), findsOneWidget);
      expect(find.text('充值失败，请重试'), findsOneWidget);
    });
  });
}
