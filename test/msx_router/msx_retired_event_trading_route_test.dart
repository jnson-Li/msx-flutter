import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('事件预测历史页已从 App 的路由表移除', () {
    final paths = routers.routeConfiguration.routes
        .whereType<GoRoute>()
        .map((r) => r.path);

    expect(paths, isNot(contains('/event/transaction-history')));
  });
}
