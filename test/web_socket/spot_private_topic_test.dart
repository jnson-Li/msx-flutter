import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';

void main() {
  test('退役的事件预测订单频道不再解析', () {
    expect(SpotPrivateTopic.fromString('fund_event_contract_out'), isNull);
  });

  test('现货余额、订单和成交频道仍能解析', () {
    for (final event in [
      SpotPrivateEvent.balance,
      SpotPrivateEvent.trigger,
      SpotPrivateEvent.order,
      SpotPrivateEvent.entrustOrder,
      SpotPrivateEvent.trade,
    ]) {
      final topic = SpotPrivateTopic.fromString(event.value);
      expect(topic?.event, event);
      expect(topic?.key, event.value);
    }
  });
}
