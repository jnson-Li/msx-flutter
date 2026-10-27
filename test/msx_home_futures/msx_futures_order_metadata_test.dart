import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_order_metadata.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_request.dart';

void main() {
  for (final status in [
    'WSConnectStatus.init',
    'WSConnectStatus.connecting',
    'WSConnectStatus.connected',
    'WSConnectStatus.connectFailed',
    'WSConnectStatus.disconnected',
  ]) {
    test('可读取的 WS 状态保持原协议值：$status', () {
      final params = <String, dynamic>{'symbol': 'eth_usdt', 'origQty': '100'};
      addFuturesOrderWebSocketMetadata(
        params: params,
        readStatus: () => status,
        onUnavailable: (error, stack) => fail('可用状态不应触发异常回调'),
      );
      expect(params, {
        'symbol': 'eth_usdt',
        'origQty': '100',
        'futuresUserWSStatus': status,
      });
    });
  }

  test('wsService 未初始化时记录异常但不阻断后续下单', () {
    final params = <String, dynamic>{'symbol': 'eth_usdt', 'origQty': '100'};
    final socket = _UninitializedSocket();
    Object? reported;
    StackTrace? reportedStack;
    expect(
      () => addFuturesOrderWebSocketMetadata(
        params: params,
        readStatus: () => socket.status,
        onUnavailable: (error, stack) {
          reported = error;
          reportedStack = stack;
        },
      ),
      returnsNormally,
    );
    expect(reported, isA<Error>());
    expect(reportedStack, isNotNull);
    expect(params, {'symbol': 'eth_usdt', 'origQty': '100'});
    expect(params.containsKey('futuresUserWSStatus'), isFalse);
  });

  test('WS 单例初始化异常被记录，不伪造连接状态或阻断下单', () {
    final failure = StateError('WS initialization failed');
    final params = <String, dynamic>{'origQty': '100'};
    Object? reported;
    expect(
      () => addFuturesOrderWebSocketMetadata(
        params: params,
        readStatus: () => throw failure,
        onUnavailable: (error, _) => reported = error,
      ),
      returnsNormally,
    );
    expect(reported, same(failure));
    expect(params, {'origQty': '100'});
  });

  test('WS 读取异常时仍执行一次请求并关闭 loading', () async {
    var requests = 0;
    var dismissals = 0;
    final params = <String, dynamic>{'symbol': 'eth_usdt', 'origQty': '100'};
    Map<String, dynamic>? submitted;
    Object? reported;
    final failure = StateError('WS unavailable');
    // 请求边界使用内存替身，验证参数读取失败后仍可提交，不访问真实交易接口。
    final result = await runFuturesOrderRequest<bool>(
      showLoading: () {},
      dismissLoading: () => dismissals++,
      request: () async {
        addFuturesOrderWebSocketMetadata(
          params: params,
          readStatus: () => throw failure,
          onUnavailable: (error, _) => reported = error,
        );
        requests++;
        submitted = Map.of(params);
        return true;
      },
    );
    expect(result, isTrue);
    expect(reported, same(failure));
    expect(requests, 1);
    expect(dismissals, 1);
    expect(submitted, {'symbol': 'eth_usdt', 'origQty': '100'});
  });
}

/// 模拟 WebSocket 服务尚未完成初始化时的 late 字段读取。
class _UninitializedSocket {
  late String status;
}
