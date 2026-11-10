import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

class _WebView extends MSXWebViewController {
  _WebView() : super.withoutPlatformView(sourceUrl: 'https://example.com');

  final loads = <String?>[];

  @override
  void loadUrl(String? uri, {bool ignoreBlack = false}) => loads.add(uri);
}

Future<void> _login(bool isLogin) async {
  eventBus.fire(MSXUserLoginStatusEvent(isLogin: isLogin));
  await Future<void>.delayed(Duration.zero);
}

void main() {
  test('隐藏期间登录后又退出，页面恢复时取消待重载', () async {
    final controller = _WebView()..onInit();
    addTearDown(controller.onClose);
    await _login(true);
    await _login(false);

    controller.isPageVisible = true;
    controller.reloadIfLoginPending();
    expect(controller.loads, isEmpty);

    await _login(true);
    controller.reloadIfLoginPending();
    expect(controller.loads, ['https://example.com']);
  });

  test('页面销毁后丢弃待重载并停止接收登录事件', () async {
    final controller = _WebView()..onInit();
    await _login(true);
    controller.onClose();

    controller.isPageVisible = true;
    controller.reloadIfLoginPending();
    await _login(true);
    expect(controller.loads, isEmpty);
  });
}
