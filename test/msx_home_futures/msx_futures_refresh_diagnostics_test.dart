import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';

void main() {
  test('metadata keeps numeric ordering fields without exposing private data',
      () {
    // 白名单只保留候选时序数字，不让整包或伪装成时间字段的秘密进入日志。
    final metadata = MSXFuturesRefreshDiagnostics.positionEnvelopeMetadata({
      'timestamp': 1000,
      'seq': '12345678901234567890',
      'token': 'fake-secret',
      'userId': 'fake-user',
      'version': 'fake-secret',
      'data': {
        'updateTime': '2000',
        'sequence': 3,
        'time': double.infinity,
        'ts': '1\nsecret',
        'userId': 'fake-user',
      },
    });
    expect(metadata, {
      'envelope.timestamp': 1000,
      'envelope.seq': '12345678901234567890',
      'data.updateTime': '2000',
      'data.sequence': 3,
    });
  });

  test('metadata accepts missing or invalid data envelope', () {
    expect(MSXFuturesRefreshDiagnostics.positionEnvelopeMetadata({}), isEmpty);
    expect(
      MSXFuturesRefreshDiagnostics.positionEnvelopeMetadata({'data': []}),
      isEmpty,
    );
  });

  test('invalid WS time reports error with identity, zero flag and trace without secrets', () {
    final errors = <String>[];
    for (final fields in [
      <String, Object?>{},
      {'updatedTime': null},
      {'updatedTime': 0},
      {'updatedTime': -1},
      {'updatedTime': 'secret-value'},
    ]) {
      MSXFuturesRefreshDiagnostics.reportInvalidPositionUpdatedTime({
        'symbol': 'btc_usdt', 'positionSide': 'LONG', 'positionSize': '0',
        'token': 'fake-secret-token', ...fields,
      }, socketType: 'futures-u', wsTrace: 'position-ws-test', writeError: errors.add);
    }
    expect(errors, hasLength(5));
    for (final line in errors) {
      expect(line, contains('[ERROR] position.websocket.invalid-updated-time'));
      expect(line, contains('wsTrace=position-ws-test'));
      expect(line, contains('symbol=btc_usdt positionSide=LONG positionSize=0 isZeroPosition=true'));
      expect(line, contains('updatedTimeValid=false'));
      expect(line, isNot(contains('secret')));
      expect(line, isNot(contains('token')));
    }
    expect(errors.first, contains('hasUpdatedTime=false'));
    expect(errors.last, contains('hasUpdatedTime=true'));
  });

  test('valid WS time does not report error for numeric or string timestamp', () {
    final errors = <String>[];
    for (final time in [1793419296874, '1793419296874']) {
      MSXFuturesRefreshDiagnostics.reportInvalidPositionUpdatedTime({
        'symbol': 'btc_usdt', 'positionSide': 'LONG', 'positionSize': '2',
        'updatedTime': time,
      }, socketType: 'futures-u', writeError: errors.add);
    }
    expect(errors, isEmpty);
  });

  test('diagnostic line has ordering, receive time and event context', () {
    final previous = debugPrint;
    final lines = <String>[];
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    addTearDown(() => debugPrint = previous);
    MSXFuturesRefreshDiagnostics.log('test.position', {'size': 0});
    if (MSXFuturesRefreshDiagnostics.enabled) {
      expect(
          lines.single,
          matches(
            r'^\[FuturesRefresh\]\[\d+\]\[.+\] test.position size=0$',
          ));
    } else {
      expect(lines, isEmpty);
    }
  });
}
