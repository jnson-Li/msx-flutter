import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_security_center/msx_passkeys/msx_passkey_operation.dart';

void main() {
  String options(bool registration) => jsonEncode({
        'challenge': 'fixture',
        if (registration)
          'rp': {'id': 'test.msxzcun.click'}
        else
          'rpId': 'demo.msxzcun.click',
      });
  String credential(bool registration) => jsonEncode({
        'id': 'fixture',
        'response': {
          'clientDataJSON': 'fixture',
          if (registration)
            'attestationObject': 'fixture'
          else ...{'authenticatorData': 'fixture', 'signature': 'fixture'}
        }
      });

  // 回归 iOS Pigeon 包装的 1004 错误：向页面抛出一次、关闭 loading，且不提交绑定。
  test('registration surfaces wrapped iOS error and permits retry', () async {
    final logs = <String>[];
    final loading = <bool>[];
    final flow = MSXPasskeyOperation(write: logs.add);
    var begins = 0;
    var finishes = 0;
    Future<int?> run({required bool failNative}) => flow.run<int>(
          registration: true,
          onLoading: loading.add,
          begin: () async {
            begins++;
            return MSXPasskeyChallenge('request-$begins', options(true));
          },
          native: (_) async {
            if (failNative) {
              throw PlatformException(
                  code: 'Error Domain=PASSKEY_FAILED Code=1004',
                  message: 'NSError',
                  details: 'fixture-secret-native-details');
            }
            return credential(true);
          },
          finish: (id, _) async {
            expect(id, 'request-2');
            finishes++;
            return 1;
          },
        );
    await expectLater(run(failNative: true), throwsA(isA<PlatformException>()));
    expect(finishes, 0);
    expect(loading.last, isFalse);
    expect(flow.busy, isFalse);
    expect(logs.join(), isNot(contains('fixture-secret-native-details')));
    expect(await run(failNative: false), 1);
    expect(finishes, 1);
  });

  test('registration cancellation from iOS remains silent', () async {
    final flow = MSXPasskeyOperation(write: (_) {});
    final loading = <bool>[];
    final result = await flow.run<int>(
      registration: true,
      onLoading: loading.add,
      begin: () async => MSXPasskeyChallenge('request', options(true)),
      native: (_) async => throw PlatformException(
          code: 'Error Domain=PASSKEY_CANCELLED Code=1', message: 'NSError'),
      finish: (_, __) async => fail('Cancellation must not submit binding'),
    );
    expect(result, isNull);
    expect(flow.busy, isFalse);
    expect(loading.last, isFalse);
  });

  // 覆盖注册和登录的串行契约：原样传递 JSON 字符串且只提交本次 requestId。
  for (final registration in [true, false]) {
    test('passkey successful round trip registration=$registration', () async {
      final logs = <String>[];
      final flow = MSXPasskeyOperation(write: logs.add);
      final stages = <Object>[];
      final result = await flow.run<String>(
          registration: registration,
          onLoading: stages.add,
          begin: () async {
            stages.add('begin');
            return MSXPasskeyChallenge('request', options(registration));
          },
          native: (value) async {
            expect(value, options(registration));
            stages.add('native');
            return credential(registration);
          },
          finish: (id, value) async {
            expect(id, 'request');
            expect(value, credential(registration));
            stages.add('finish');
            return 'result';
          });
      expect(result, 'result');
      expect(stages, [true, 'begin', false, 'native', true, 'finish', false]);
      expect(flow.busy, isFalse);
      // 分段日志必须可还原执行顺序，同时不能泄漏认证参数和凭证。
      final entries = logs
          .map((line) =>
              jsonDecode(line.substring('[Auth passkey] '.length)) as Map)
          .toList();
      expect(entries.map((entry) => entry['stage']), [
        'begin.request',
        'begin.response',
        'options.valid',
        'native.request',
        'native.response',
        'finish.request',
        'finish.response',
        'completed',
        'released'
      ]);
      expect(entries.map((entry) => entry['operationId']).toSet().length, 1);
      expect(logs.join(), isNot(contains('fixture')));
      expect(logs.join(), isNot(contains('msxzcun.click')));
      expect(logs.join(), isNot(contains('"requestId"')));
    });
  }

  for (final failure in [
    'begin',
    'options',
    'native',
    'cancel',
    'credential',
    'finish',
    'empty'
  ]) {
    test('failure clears loading and permits fresh challenge: $failure',
        () async {
      final logs = <String>[];
      final flow = MSXPasskeyOperation(write: logs.add);
      final loading = <bool>[];
      var finishes = 0;
      final pending = flow.run<String>(
          registration: false,
          onLoading: loading.add,
          begin: () async {
            if (failure == 'begin') throw StateError('fixture');
            return MSXPasskeyChallenge(
                'request', failure == 'options' ? '{}' : options(false));
          },
          native: (_) async {
            if (failure == 'cancel') {
              throw PlatformException(code: 'PASSKEY_CANCELLED');
            }
            if (failure == 'native') {
              throw PlatformException(code: 'PASSKEY_FAILED');
            }
            return failure == 'credential' ? '{}' : credential(false);
          },
          finish: (_, __) async {
            finishes++;
            if (failure == 'finish') throw StateError('fixture');
            return failure == 'empty' ? '' : 'result';
          });
      if (failure == 'cancel') {
        expect(await pending, isNull);
      } else {
        await expectLater(
            pending, throwsA(anyOf(isA<Exception>(), isA<Error>())));
      }
      expect(flow.busy, isFalse);
      expect(loading.last, isFalse);
      expect(finishes, ['finish', 'empty'].contains(failure) ? 1 : 0);
      final failed = logs
          .map((line) =>
              jsonDecode(line.substring('[Auth passkey] '.length)) as Map)
          .singleWhere((entry) =>
              entry['stage'] == (failure == 'cancel' ? 'cancelled' : 'error'));
      expect(
          failed['waitingAt'],
          {
            'begin': 'begin',
            'options': 'options.validate',
            'native': 'native',
            'cancel': 'native',
            'credential': 'credential.validate',
            'finish': 'finish',
            'empty': 'finish'
          }[failure]);
      expect(logs.join(), isNot(contains('fixture')));
      expect(
          await flow.run<String>(
              registration: false,
              begin: () async =>
                  MSXPasskeyChallenge('new-request', options(false)),
              native: (_) async => credential(false),
              finish: (id, _) async {
                expect(id, 'new-request');
                return 'retry';
              }),
          'retry');
    });
  }

  test('duplicate submission and disposed native result never finish',
      () async {
    final flow = MSXPasskeyOperation();
    final native = Completer<String>();
    var finishes = 0;
    Future<String?> run() => flow.run<String>(
        registration: false,
        begin: () async => MSXPasskeyChallenge('request', options(false)),
        native: (_) => native.future,
        finish: (_, __) async {
          finishes++;
          return 'result';
        });
    final first = run();
    expect(await run(), isNull);
    await Future<void>.delayed(Duration.zero);
    flow.dispose();
    native.complete(credential(false));
    expect(await first, isNull);
    expect(finishes, 0);
    expect(await run(), isNull);
  });

  test('native timeout rejects without submitting finish', () async {
    final flow = MSXPasskeyOperation(timeout: const Duration(milliseconds: 5));
    await expectLater(
        flow.run<String>(
            registration: false,
            begin: () async => MSXPasskeyChallenge('request', options(false)),
            native: (_) => Completer<String>().future,
            finish: (_, __) async {
              fail('Timed-out native result must not finish');
            }),
        throwsA(isA<TimeoutException>()));
    expect(flow.busy, isFalse);
  });

  // 验证新增预发环境 pre.msxzcun.click 的通行密钥 RP 校验及 iOS 关联域名配置。
  test('supports pre.msxzcun.click passkey domain and iOS configuration',
      () async {
    for (final registration in [true, false]) {
      final logs = <String>[];
      final flow = MSXPasskeyOperation(write: logs.add);
      final preOptions = jsonEncode({
        'challenge': 'fixture',
        if (registration)
          'rp': {'id': 'pre.msxzcun.click'}
        else
          'rpId': 'pre.msxzcun.click',
      });
      final result = await flow.run<String>(
        registration: registration,
        begin: () async => MSXPasskeyChallenge('pre-req', preOptions),
        native: (value) async {
          expect(value, preOptions);
          return credential(registration);
        },
        finish: (id, _) async {
          expect(id, 'pre-req');
          return 'ok';
        },
      );
      expect(result, 'ok');
      expect(logs.join(), isNot(contains('pre.msxzcun.click')));
    }
  });
}
