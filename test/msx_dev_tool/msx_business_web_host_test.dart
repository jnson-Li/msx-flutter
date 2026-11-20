import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_business_web_host.dart';

void main() {
  test('account cleanup recognizes current and legacy business web hosts', () {
    expect(isBusinessWebStorageHost('msx.tech'), isTrue);
    expect(isBusinessWebStorageHost('www.msx.tech'), isTrue);
    expect(isBusinessWebStorageHost('stg.msxzcun.click'), isTrue);
    expect(isBusinessWebStorageHost('notmsx.tech'), isFalse);
    expect(isBusinessWebStorageHost('example.com'), isFalse);
  });
}
