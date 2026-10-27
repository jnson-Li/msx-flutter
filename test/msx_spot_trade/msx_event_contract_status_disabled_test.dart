import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_event_trade/msx_event_trade_repository.dart';

void main() {
  test('unsupported event contract status endpoint remains unknown', () async {
    final status = await MSXEventTradeRepository().checkEventStatus();

    expect(status, isNull);
  });
}
