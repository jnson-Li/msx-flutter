import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';

void main() {
  test('提示状态只关联同一个异常，不会屏蔽后续请求错误', () {
    final handled = StateError('fixture');
    final next = StateError('fixture');
    expect(MSXErrorFeedback.wasHandled(handled), isFalse);
    MSXErrorFeedback.markHandled(handled);
    expect(MSXErrorFeedback.wasHandled(handled), isTrue);
    expect(MSXErrorFeedback.wasHandled(next), isFalse);
  });
  test('非异常值不会导致弱引用容器抛错', () {
    MSXErrorFeedback.markHandled('fixture');
    expect(MSXErrorFeedback.wasHandled('fixture'), isFalse);
  });
}
