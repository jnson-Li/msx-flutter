import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_balance_diagnostics.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

void main() {
  test('余额诊断区分缺失、null、空串和非法类型，禁止输出秘密与金额原文', () {
    final data = MSXFuturesBalanceDiagnostics.metadata({
      'coin': 'USDT',
      'availableBalance': '98765.43210987654321',
      'walletBalance': null,
      'isolatedMargin': '',
      'crossedMargin': 'fixture-secret',
      'openOrderMarginFrozen': <String>['fixture-secret'],
      'token': 'fixture-token',
      'listenKey': 'fixture-listen-key',
      'userId': 'fixture-user-id',
    });
    expect(data['coin'], 'usdt');
    expect(data['availableBalanceBaseStatus'], 'missing');
    expect(data['availableBalanceStatus'], 'valid');
    expect(data['walletBalanceStatus'], 'null');
    expect(data['isolatedMarginStatus'], 'empty');
    expect(data['crossedMarginStatus'], 'invalid');
    expect(data['openOrderMarginFrozenStatus'], 'invalid');
    final output = jsonEncode(data);
    for (final secret in [
      '98765.43210987654321',
      'fixture-secret',
      'fixture-token',
      'fixture-listen-key',
      'fixture-user-id',
    ]) {
      expect(output, isNot(contains(secret)));
    }
    expect(data['snapshotTag'], matches(r'^[a-f0-9]{24}$'));
    expect(data.containsKey('crossedMarginTag'), isFalse);
  });

  test('同进程内 WS/HTTP 的相同精确金额摘要一致，变更标志不依赖 double', () {
    final old = {
      'coin': 'USDT',
      'availableBalanceBase': '90.000000000000000001'
    };
    final same = MSXFuturesBalanceDiagnostics.metadata({
      'coin': 'usdt',
      'availableBalanceBase': '90.0000000000000000010',
    }, previous: old);
    final changed = MSXFuturesBalanceDiagnostics.metadata({
      'coin': 'usdt',
      'availableBalanceBase': '90.000000000000000002',
    }, previous: old);
    expect(same['comparable'], isTrue);
    expect(same['availableBalanceBaseChanged'], isFalse);
    expect(changed['availableBalanceBaseChanged'], isTrue);
    expect(same['availableBalanceBaseTag'],
        MSXFuturesBalanceDiagnostics.metadata(old)['availableBalanceBaseTag']);
    expect(changed['availableBalanceBaseTag'],
        isNot(same['availableBalanceBaseTag']));
    expect(changed['walletBalanceChanged'], isNull);
  });

  test('币种不同或币种包含任意文本不比较，不输出非法币种', () {
    final other = MSXFuturesBalanceDiagnostics.metadata({
      'coin': 'btc',
      'availableBalanceBase': '1',
    }, previous: {
      'coin': 'usdt',
      'availableBalanceBase': '1'
    });
    expect(other['comparable'], isFalse);
    expect(other.containsKey('availableBalanceBaseChanged'), isFalse);
    final invalid =
        MSXFuturesBalanceDiagnostics.metadata({'coin': 'secret\nvalue'});
    expect(invalid['coin'], isNull);
    expect(jsonEncode(invalid), isNot(contains('secret')));
  });

  test('本地余额 trace 不进入协议序列化', () {
    final balance = MSXFuturesBalance.fromJson({'coin': 'usdt'})
      ..diagnosticWsTraceId = 'balance-ws-fixture';
    expect(balance.diagnosticWsTraceId, 'balance-ws-fixture');
    expect(balance.toMap().containsKey('diagnosticWsTraceId'), isFalse);
  });
  test('RWA 入口诊断区分旧 key、未订阅和坏结构，不输出 key 或错误原文', () {
    Map<String, Object?> inspect(
            String event, Iterable<String> keys, Object? data) =>
        MSXFuturesBalanceDiagnostics.privateEnvelopeMetadata({
          'event': event,
          'data': data,
          'msg': 'fixture-secret-error',
        }, rwa: true, activeKeys: keys);
    final old =
        inspect('balance@fixture-old-secret', ['fixture-current-secret'], {});
    expect(old['eventKind'], 'balance');
    expect(old['keyMatches'], isFalse);
    expect(old['rwaFilterReason'], 'key-mismatch');
    expect(jsonEncode(old), isNot(contains('fixture')));
    expect(inspect('balance@fixture-current-secret', [], {})['rwaFilterReason'],
        'no-active-key');
    expect(
        inspect('balance@fixture-current-secret', ['fixture-current-secret'],
            null)['rwaFilterReason'],
        'invalid-data');
    expect(
        inspect('balance@fixture-current-secret', ['fixture-current-secret'],
            {})['rwaFilterReason'],
        'pass');
    expect(
        inspect('balance', ['fixture-current-secret'], {})['rwaFilterReason'],
        'pass');
  });

  test('普通合约记录精确事件名与 ACK，未知事件和请求标识不输出原文', () {
    final ordinary = MSXFuturesBalanceDiagnostics.privateEnvelopeMetadata(
        {'event': 'balance', 'data': {}},
        rwa: false,
        activeKeys: []);
    expect(ordinary['exactEventName'], isTrue);
    expect(ordinary['rwaFilterReason'], isNull);
    final suffixed = MSXFuturesBalanceDiagnostics.privateEnvelopeMetadata(
        {'event': 'balance@fixture-secret'},
        rwa: false,
        activeKeys: []);
    expect(suffixed['eventKind'], 'balance');
    expect(suffixed['exactEventName'], isFalse);
    expect(jsonEncode(suffixed), isNot(contains('fixture-secret')));
    final ack = MSXFuturesBalanceDiagnostics.privateEnvelopeMetadata(
        {'code': 1, 'id': 'fixture-secret-id', 'msg': 'fixture-secret-msg'},
        rwa: false,
        activeKeys: []);
    expect(ack['eventKind'], 'ack');
    expect(ack['ackCode'], 1);
    expect(ack['hasRequestId'], isTrue);
    expect(jsonEncode(ack), isNot(contains('fixture-secret')));
  });
  test('基础值已扣全仓保证金与未扣委托冻结能分别识别，差额核对全程精确', () {
    final before = {
      'coin': 'usdt',
      'walletBalance': '1000',
      'availableBalanceBase': '990',
      'crossedMargin': '10',
      'isolatedMargin': '0',
      'openOrderMarginFrozen': '20.20'
    };
    final after = {
      'coin': 'usdt',
      'walletBalance': '998.92',
      'availableBalanceBase': '970.77',
      'crossedMargin': '28.15',
      'isolatedMargin': '0',
      'openOrderMarginFrozen': '0'
    };
    final first = MSXFuturesBalanceDiagnostics.metadata(before);
    expect(first['baseEqualsWalletLessPositions'], isTrue);
    expect(first['baseEqualsWalletLessPositionsAndOrders'], isFalse);
    expect(first['baseEqualsWalletBeforeCrossDeduction'], isFalse);
    final second =
        MSXFuturesBalanceDiagnostics.metadata(after, previous: before);
    expect(second['baseEqualsWalletLessPositions'], isTrue);
    expect(second['availableBalanceBaseDirection'], 'down');
    expect(second['walletBalanceDirection'], 'down');
    expect(second['crossedMarginDirection'], 'up');
    expect(second['deltaBaseEqualsDeltaWalletLessPositions'], isTrue);
    expect(second['deltaBaseEqualsDeltaWalletLessPositionsAndOrders'], isFalse);
    expect(jsonEncode(second), isNot(contains('970.77')));
  });

  test('漏扣全仓占用、完整扣冻结、缺字段和高精度边界分别保留事实', () {
    final snapshot = {
      'coin': 'usdt',
      'walletBalance': '100000000000000000000.000000000000000003',
      'availableBalanceBase': '100000000000000000000.000000000000000003',
      'crossedMargin': '0.000000000000000001',
      'isolatedMargin': '0',
      'openOrderMarginFrozen': '0.000000000000000001'
    };
    final unreserved = MSXFuturesBalanceDiagnostics.metadata(snapshot);
    expect(unreserved['baseEqualsWalletBeforeCrossDeduction'], isTrue);
    expect(unreserved['baseEqualsWalletLessPositions'], isFalse);
    final reserved = MSXFuturesBalanceDiagnostics.metadata({
      ...snapshot,
      'availableBalanceBase': '100000000000000000000.000000000000000001'
    });
    expect(reserved['baseEqualsWalletLessPositionsAndOrders'], isTrue);
    expect(MSXFuturesBalanceDiagnostics.metadata({})['accountingInputsValid'],
        isFalse);
    expect(
        MSXFuturesBalanceDiagnostics.metadata(
            {...snapshot, 'walletBalance': 'invalid'})['accountingInputsValid'],
        isFalse);
  });
  test('诊断分行保留金额变化与对账关系，避免 iOS 长行截断且不输出原值', () {
    final lines = <String>[];
    final oldPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    try {
      final before = {
        'coin': 'usdt',
        'walletBalance': '1000',
        'availableBalanceBase': '990',
        'availableBalance': '990',
        'crossedMargin': '10',
        'isolatedMargin': '0',
        'openOrderMarginFrozen': '20.20'
      };
      MSXFuturesBalanceDiagnostics.log('balance.fixture',
          fieldsMap: {
            ...before,
            'availableBalanceBase': '970.77',
            'walletBalance': '998.92',
            'crossedMargin': '28.15'
          },
          previous: before,
          context: {
            'market': 'rwaFutures',
            'wsTrace': 'balance-ws-fixture',
            'revision': 5,
            'balanceWsCount': 2,
            'matchesSettlementCoin': true,
            'cacheMatchesIncoming': true
          });
      if (MSXFuturesRefreshDiagnostics.enabled) {
        expect(lines, hasLength(3));
        expect(lines[0], contains('availableBalanceBaseChanged=true'));
        expect(lines[1], contains('availableBalanceBaseTag='));
        expect(lines[2], contains('baseEqualsWalletLessPositions=true'));
        expect(lines[2], contains('availableBalanceBaseDirection=down'));
        for (final line in lines) {
          expect(line.length, lessThan(1024));
          expect(line, contains('wsTrace=balance-ws-fixture'));
          expect(line, isNot(contains('970.77')));
          expect(line, isNot(contains('998.92')));
        }
      }
    } finally {
      debugPrint = oldPrint;
    }
  });
}
