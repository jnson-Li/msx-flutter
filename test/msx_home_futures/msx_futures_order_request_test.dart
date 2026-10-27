import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_request.dart';

void main() {
  test('成功后先关闭 loading，再交给调用方处理结果，只提交一次', () async {
    final events = <String>[];
    final result = await runFuturesOrderRequest(
      showLoading: () => events.add('show'),
      dismissLoading: () => events.add('dismiss'),
      request: () async {
        events.add('request');
        return true;
      },
    );
    events.add('result');
    expect(result, isTrue);
    expect(events, ['show', 'request', 'dismiss', 'result']);
  });

  test('方法调用前参数求值同步抛错，也关闭 loading 并保留原异常', () async {
    final events = <String>[];
    final failure = StateError('parameter evaluation failed');
    var submitted = false;
    bool readArgument() => throw failure;
    Future<bool> submit(bool argument) async {
      submitted = true;
      return argument;
    }

    await expectLater(
      runFuturesOrderRequest(
        showLoading: () => events.add('show'),
        dismissLoading: () => events.add('dismiss'),
        request: () => submit(readArgument()),
      ),
      throwsA(same(failure)),
    );
    expect(submitted, isFalse);
    expect(events, ['show', 'dismiss']);
  });

  test('异步请求失败关闭 loading、保留异常且不重试', () async {
    final failure = StateError('request failed');
    var requests = 0;
    var dismissals = 0;
    await expectLater(
      runFuturesOrderRequest<bool>(
        showLoading: () {},
        dismissLoading: () => dismissals++,
        request: () {
          requests++;
          return Future.error(failure);
        },
      ),
      throwsA(same(failure)),
    );
    expect(requests, 1);
    expect(dismissals, 1);
  });
}
