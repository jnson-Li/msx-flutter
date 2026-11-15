import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_models.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';

import 'web_game_test_support.dart';

String transferMessage({
  String type = 'deposit',
  String orderNo = 'n1',
  String amount = '10.50',
}) {
  return jsonEncode({
    'type': 'requestTransferAuth',
    'payload': {
      'type': type,
      'appId': 'app1',
      'openId': 'o1',
      'outOrderNo': orderNo,
      'amount': amount,
      'asset': 'USDT',
    },
  });
}

/// 由实际提交的划转请求生成结果，保证订单号、类型和金额与请求一致。
MSXTransferResult resultFor(
  MSXTransferRequest request,
  int status, {
  String? failReason,
}) {
  return MSXTransferResult(
    appId: request.appId,
    openId: request.openId,
    outOrderNo: request.outOrderNo,
    amount: request.amount,
    asset: request.asset,
    type: request.type,
    status: status,
    failReason: failReason,
  );
}

const _passPrecheck = MSXTransferPrecheck(
  coreBalance: '100',
  securityVerification: MSXSecurityVerification(),
  canConfirm: true,
);

void main() {
  late StubOpenPlatformRepository repository;
  late ScriptRecorder recorder;
  late DateTime now;
  late MSXWebGameTransferController controller;

  setUp(() {
    repository = StubOpenPlatformRepository();
    recorder = ScriptRecorder();
    now = DateTime(2026, 1, 1, 12);
    repository.onPrecheck = (request) async => _passPrecheck;
    repository.onConfirm = (request, code) async => resultFor(request, 1);
    controller = MSXWebGameTransferController(
      repository: repository,
      getSession: () => 'session-token',
      getAppInfo: () => sampleAppInfo(extraInfo: {'displayName': '量化'}),
      texts: const FakeWebGameTexts(),
      runScript: recorder.call,
      clock: () => now,
    );
  });

  test('充值：弹窗展示应用名与风险提示，预检通过后等待用户确认', () async {
    controller.handleBridgeMessage(transferMessage());
    expect(controller.modal.value.visible, isTrue);
    expect(controller.modal.value.precheckLoading, isTrue);
    await settleAsync();

    final state = controller.modal.value;
    expect(state.precheckLoading, isFalse);
    expect(state.displayInfo?.subtitle, '量化');
    expect(state.displayInfo?.confirmText, 'confirm-recharge');
    expect(
        state.displayInfo?.riskTips, ['deposit-risk-1:量化', 'deposit-risk-2']);
    expect(repository.confirmCalls, 0);
  });

  test('请求的 appId 与当前应用不一致：弹窗不展示当前应用名，改为展示请求的 appId', () async {
    controller.handleBridgeMessage(jsonEncode({
      'type': 'requestTransferAuth',
      'payload': {
        'type': 'deposit',
        'appId': 'other-app',
        'openId': 'o1',
        'outOrderNo': 'x1',
        'amount': '1',
        'asset': 'USDT',
      },
    }));

    final info = controller.modal.value.displayInfo;
    expect(info?.subtitle, 'other-app');
    expect(info?.riskTips.first, 'deposit-risk-1:other-app');
    expect(info?.subtitle, isNot('量化'));
  });

  test('确认充值：成功回调 H5，金额保持原始字符串，弹窗关闭', () async {
    controller.handleBridgeMessage(transferMessage());
    await settleAsync();
    await controller.onConfirm();

    expect(repository.confirmCalls, 1);
    expect(repository.lastSession, 'session-token');
    expect(controller.modal.value.visible, isFalse);
    expect(recorder.scripts.single, contains('onTransferSuccess'));
    expect(recorder.scripts.single, contains('"amount":"10.50"'));
    expect(recorder.scripts.single, contains('"outOrderNo":"n1"'));
    expect(recorder.scripts.single, contains('"type":"deposit"'));
  });

  test('H5 回调内容跟随实际请求：订单号、类型和金额不会串到别的订单', () async {
    controller.handleBridgeMessage(
        transferMessage(type: 'withdraw', orderNo: 'w9', amount: '3.25'));
    await settleAsync();
    await settleAsync();

    expect(recorder.scripts.single, contains('onTransferSuccess'));
    expect(recorder.scripts.single, contains('"outOrderNo":"w9"'));
    expect(recorder.scripts.single, contains('"type":"withdraw"'));
    expect(recorder.scripts.single, contains('"amount":"3.25"'));
  });

  test('旧请求的预检晚到：订单号相同的新弹窗不会被旧结果改写', () async {
    final late = Completer<MSXTransferPrecheck>();
    var calls = 0;
    repository.onPrecheck = (request) {
      calls++;
      return calls == 1 ? late.future : Future.value(_passPrecheck);
    };
    controller.handleBridgeMessage(transferMessage());
    controller.onCancel();
    controller.onDismissComplete();

    now = now.add(const Duration(seconds: 5));
    controller.handleBridgeMessage(transferMessage());
    await settleAsync();
    expect(controller.modal.value.precheckResult?.canConfirm, isTrue);

    late.complete(const MSXTransferPrecheck(
      coreBalance: '0',
      securityVerification: MSXSecurityVerification(),
      canConfirm: false,
      blockReason: 'stale',
    ));
    await settleAsync();
    expect(controller.modal.value.precheckResult?.canConfirm, isTrue);
    expect(controller.modal.value.visible, isTrue);
  });

  test('旧请求的预检失败晚到：不会关闭同订单号的新弹窗，也不回传旧错误', () async {
    final late = Completer<MSXTransferPrecheck>();
    var calls = 0;
    repository.onPrecheck = (request) {
      calls++;
      return calls == 1 ? late.future : Future.value(_passPrecheck);
    };
    controller.handleBridgeMessage(transferMessage());
    controller.onCancel();
    controller.onDismissComplete();
    recorder.scripts.clear();

    now = now.add(const Duration(seconds: 5));
    controller.handleBridgeMessage(transferMessage());
    await settleAsync();

    late.completeError(const MSXOpenPlatformError(500, 'stale failure'));
    await settleAsync();
    expect(controller.modal.value.visible, isTrue);
    expect(recorder.scripts, isEmpty);
  });

  test('划转已受理但回调 H5 失败：不进入重试路径，弹窗关闭且不会重复提交', () async {
    final failingController = MSXWebGameTransferController(
      repository: repository,
      getSession: () => 'session-token',
      getAppInfo: () => sampleAppInfo(),
      texts: const FakeWebGameTexts(),
      runScript: (_) async => throw StateError('webview gone'),
      clock: () => now,
    );
    failingController.handleBridgeMessage(transferMessage());
    await settleAsync();
    await failingController.onConfirm();

    expect(repository.confirmCalls, 1);
    expect(failingController.modal.value.errorMessage, isEmpty);
    expect(failingController.modal.value.visible, isFalse);

    // 弹窗已关闭，再次确认不会提交第二笔。
    await failingController.onConfirm();
    expect(repository.confirmCalls, 1);
  });

  test('提现失败后允许用户重新确认（弹层提供重试入口），重试成功回调 H5', () async {
    var attempt = 0;
    repository.onConfirm = (request, code) async {
      attempt++;
      if (attempt == 1) throw const MSXOpenPlatformError(400, '风控限制');
      return resultFor(request, 1);
    };
    controller.handleBridgeMessage(transferMessage(type: 'withdraw'));
    await settleAsync();
    await settleAsync();
    expect(controller.modal.value.errorMessage, '风控限制');
    expect(recorder.scripts, isEmpty);

    await controller.onConfirm();
    expect(repository.confirmCalls, 2);
    expect(recorder.scripts.single, contains('onTransferSuccess'));
    expect(controller.modal.value.visible, isFalse);
  });

  test('处理中（status 0）同样回调成功脚本，失败（status 2）留在弹窗内提示原因', () async {
    repository.onConfirm = (request, code) async => resultFor(request, 0);
    controller.handleBridgeMessage(transferMessage());
    await settleAsync();
    await controller.onConfirm();
    expect(recorder.scripts.single, contains('onTransferSuccess'));
    controller.onDismissComplete();

    now = now.add(const Duration(seconds: 5));
    recorder.scripts.clear();
    repository.onConfirm =
        (request, code) async => resultFor(request, 2, failReason: '余额不足');
    controller.handleBridgeMessage(transferMessage(orderNo: 'n2'));
    await settleAsync();
    await controller.onConfirm();

    expect(controller.modal.value.visible, isTrue);
    expect(controller.modal.value.loading, isFalse);
    expect(controller.modal.value.errorMessage, '余额不足');
    expect(recorder.scripts, isEmpty);
  });

  test('确认请求抛错：保留弹窗并展示服务端错误或通用重试文案', () async {
    controller.handleBridgeMessage(transferMessage());
    await settleAsync();

    repository.onConfirm =
        (request, code) async => throw const MSXOpenPlatformError(400, '金额超限');
    await controller.onConfirm();
    expect(controller.modal.value.errorMessage, '金额超限');
    expect(controller.modal.value.visible, isTrue);

    repository.onConfirm = (request, code) async => throw StateError('x');
    await controller.onConfirm();
    expect(controller.modal.value.errorMessage, 'transfer-failed-retry');
    expect(recorder.scripts, isEmpty);
  });

  test('取消：回调 cancel 并带订单号与原因，弹层关闭后才允许新请求', () async {
    controller.handleBridgeMessage(transferMessage());
    await settleAsync();
    controller.onCancel();

    expect(controller.modal.value.visible, isFalse);
    expect(recorder.scripts.single, contains('onTransferCancel'));
    expect(recorder.scripts.single, contains('"reason":"user_cancelled"'));
    expect(recorder.scripts.single, contains('"outOrderNo":"n1"'));

    // 弹层动画未结束时重复请求会被拒绝，结束后才恢复。
    now = now.add(const Duration(seconds: 5));
    controller.handleBridgeMessage(transferMessage(orderNo: 'n2'));
    expect(recorder.scripts.last, contains('"code":429'));
    controller.onDismissComplete();
    controller.handleBridgeMessage(transferMessage(orderNo: 'n3'));
    expect(controller.modal.value.visible, isTrue);
    expect(controller.modal.value.request?.outOrderNo, 'n3');
  });

  test('防重：弹窗进行中或 1 秒内相同请求回传 429，不重复预检', () async {
    controller.handleBridgeMessage(transferMessage());
    controller.handleBridgeMessage(transferMessage());
    expect(repository.precheckCalls, 1);
    expect(recorder.scripts.single, contains('"code":429'));
    expect(recorder.scripts.single, contains('duplicate'));
  });

  test('弹层关闭后：1 秒内的相同请求仍回传 429，超过 1 秒才重新弹窗', () async {
    controller.handleBridgeMessage(transferMessage());
    await settleAsync();
    controller.onCancel();
    controller.onDismissComplete();
    recorder.scripts.clear();

    // 弹层已完全关闭，但仍在防重窗口内。
    now = now.add(const Duration(milliseconds: 500));
    controller.handleBridgeMessage(transferMessage());
    expect(recorder.scripts.single, contains('"code":429'));
    expect(controller.modal.value.visible, isFalse);
    expect(repository.precheckCalls, 1);

    // 超过窗口后同一请求可重新发起。
    now = now.add(const Duration(milliseconds: 600));
    controller.handleBridgeMessage(transferMessage());
    expect(controller.modal.value.visible, isTrue);
    expect(repository.precheckCalls, 2);
  });

  test('预检被拦截：确认无效，不提交划转', () async {
    repository.onPrecheck = (request) async => const MSXTransferPrecheck(
          coreBalance: '0',
          securityVerification: MSXSecurityVerification(),
          canConfirm: false,
          blockReason: '2fa_not_enabled',
        );
    controller.handleBridgeMessage(transferMessage());
    await settleAsync();
    await controller.onConfirm();

    expect(repository.confirmCalls, 0);
    expect(controller.modal.value.visible, isTrue);
  });

  test('预检失败：关闭弹窗并回传服务端或通用错误', () async {
    repository.onPrecheck = (request) async =>
        throw const MSXOpenPlatformError(500, 'precheck down');
    controller.handleBridgeMessage(transferMessage());
    await settleAsync();
    expect(controller.modal.value.visible, isFalse);
    expect(recorder.scripts.single, contains('precheck down'));
    expect(recorder.scripts.single, contains('"code":0'));
    controller.onDismissComplete();

    now = now.add(const Duration(seconds: 5));
    repository.onPrecheck = (request) async => throw StateError('x');
    controller.handleBridgeMessage(transferMessage(orderNo: 'n2'));
    await settleAsync();
    expect(recorder.scripts.last, contains('precheck-failed'));
  });

  test('预检期间用户已取消：预检结果不会让弹窗复活', () async {
    final completer = Completer<MSXTransferPrecheck>();
    repository.onPrecheck = (request) => completer.future;
    controller.handleBridgeMessage(transferMessage());
    controller.onCancel();
    completer.complete(_passPrecheck);
    await settleAsync();

    expect(controller.modal.value.visible, isFalse);
    expect(controller.modal.value.precheckResult, isNull);
  });

  group('2FA', () {
    const precheck2fa = MSXTransferPrecheck(
      coreBalance: '100',
      securityVerification:
          MSXSecurityVerification(required: true, verificationType: 'totp_2fa'),
      canConfirm: true,
    );

    /// 构造注入了换票函数的控制器，并记录每次换票提交的 6 位验证码。
    MSXWebGameTransferController buildWith(
      Future<MSXXCard2FaExchangeResult> Function(String code) exchange,
    ) {
      return MSXWebGameTransferController(
        repository: repository,
        getSession: () => 'session-token',
        getAppInfo: () => sampleAppInfo(extraInfo: {'displayName': '量化'}),
        texts: const FakeWebGameTexts(),
        runScript: recorder.call,
        clock: () => now,
        exchangeGoogleCode: exchange,
      );
    }

    /// 打开充值弹窗并完成预检，使其处于"需要 Google 验证码"的状态。
    Future<void> openDeposit(MSXWebGameTransferController c) async {
      repository.onPrecheck = (request) async => precheck2fa;
      c.handleBridgeMessage(transferMessage());
      await settleAsync();
    }

    test('确认时先把 6 位验证码换成 faResultId，再以 verificationCode 提交', () async {
      final exchanged = <String>[];
      final c = buildWith((code) async {
        exchanged.add(code);
        return const MSXXCard2FaExchangeResult.success(
            faResultId: 'fa-result-1');
      });
      String? submittedCode;
      repository.onConfirm = (request, code) async {
        submittedCode = code;
        return resultFor(request, 1);
      };
      await openDeposit(c);

      c.onVerificationCodeChange('012345');
      expect(c.modal.value.verificationCode, '012345');
      await c.onConfirm();

      // 换票用的是原始 6 位验证码（保留前导 0），confirm 提交的是换到的凭证而不是验证码。
      expect(exchanged, ['012345']);
      expect(submittedCode, 'fa-result-1');
      expect(recorder.scripts.single, contains('onTransferSuccess'));
    });

    test('验证码错误：不调用 confirm，弹窗内提示并允许重新输入后重试', () async {
      var attempts = 0;
      final c = buildWith((code) async {
        attempts++;
        return attempts == 1
            ? const MSXXCard2FaExchangeResult.failure(isCodeInvalid: true)
            : const MSXXCard2FaExchangeResult.success(
                faResultId: 'fa-result-2');
      });
      String? submittedCode;
      repository.onConfirm = (request, code) async {
        submittedCode = code;
        return resultFor(request, 1);
      };
      await openDeposit(c);

      c.onVerificationCodeChange('111111');
      await c.onConfirm();
      expect(repository.confirmCalls, 0);
      expect(c.modal.value.visible, isTrue);
      expect(c.modal.value.loading, isFalse);
      expect(c.modal.value.errorMessage, 'code-invalid');
      expect(recorder.scripts, isEmpty);

      // 重新输入会清除错误提示；再次确认会重新换票（faResultId 一次性有效）。
      c.onVerificationCodeChange('222222');
      expect(c.modal.value.errorMessage, isEmpty);
      await c.onConfirm();
      expect(attempts, 2);
      expect(submittedCode, 'fa-result-2');
    });

    test('账号未绑定谷歌验证器：不调用 confirm，提示需要先开启 2FA', () async {
      final c = buildWith((code) async =>
          const MSXXCard2FaExchangeResult.failure(requiresBindGoogle: true));
      await openDeposit(c);

      c.onVerificationCodeChange('123456');
      await c.onConfirm();

      expect(repository.confirmCalls, 0);
      expect(c.modal.value.errorMessage, '2fa-not-bound');
    });

    test('换票服务异常：不调用 confirm，弹窗保留并可重试', () async {
      final c = buildWith((code) async =>
          const MSXXCard2FaExchangeResult.failure(errorCode: '500'));
      await openDeposit(c);

      c.onVerificationCodeChange('123456');
      await c.onConfirm();

      expect(repository.confirmCalls, 0);
      expect(c.modal.value.visible, isTrue);
      expect(c.modal.value.errorMessage, 'exchange-failed');
    });

    test('预检不要求验证码：不换票，confirm 不带 verificationCode', () async {
      var exchangeCalls = 0;
      final c = buildWith((code) async {
        exchangeCalls++;
        return const MSXXCard2FaExchangeResult.success(faResultId: 'x');
      });
      String? submittedCode = 'unset';
      repository.onConfirm = (request, code) async {
        submittedCode = code;
        return resultFor(request, 1);
      };
      c.handleBridgeMessage(transferMessage());
      await settleAsync();
      await c.onConfirm();

      expect(exchangeCalls, 0);
      expect(submittedCode, isNull);
    });

    test('换票期间用户取消：旧换票结果不会再提交 confirm', () async {
      final completer = Completer<MSXXCard2FaExchangeResult>();
      final c = buildWith((code) => completer.future);
      await openDeposit(c);

      c.onVerificationCodeChange('123456');
      final confirming = c.onConfirm();
      c.onCancel();
      completer.complete(
          const MSXXCard2FaExchangeResult.success(faResultId: 'late'));
      await confirming;

      expect(repository.confirmCalls, 0);
    });
  });

  group('提现', () {
    test('提现不走预检接口，自动提交一次，成功后回调 H5', () async {
      controller.handleBridgeMessage(transferMessage(type: 'withdraw'));
      await settleAsync();
      await settleAsync();

      expect(repository.precheckCalls, 0);
      expect(repository.confirmCalls, 1);
      expect(recorder.scripts.single, contains('onTransferSuccess'));
      expect(
          controller.modal.value.displayInfo?.confirmText, 'confirm-withdraw');
    });

    test('提现自动提交失败：留在弹窗内展示原因，不会重复自动提交', () async {
      repository.onConfirm = (request, code) async =>
          throw const MSXOpenPlatformError(400, '风控限制');
      controller.handleBridgeMessage(transferMessage(type: 'withdraw'));
      await settleAsync();
      await settleAsync();

      expect(repository.confirmCalls, 1);
      expect(controller.modal.value.errorMessage, '风控限制');
      expect(controller.modal.value.visible, isTrue);
    });
  });

  test('非划转消息被忽略', () async {
    controller
        .handleBridgeMessage('{"type":"requestOAuth","payload":{"appId":"a"}}');
    expect(controller.modal.value.visible, isFalse);
    expect(recorder.scripts, isEmpty);
  });
}
