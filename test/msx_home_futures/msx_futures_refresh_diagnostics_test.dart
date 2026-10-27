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
