import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('startup keeps store and build gates before mounting tools', () {
    final source = File('lib/main.dart').readAsStringSync();
    expect(source, contains('&& !kIsStorePackage'));
    expect(source, contains('setDevOpenForCurrentRun(false)'));
    expect(source, contains('MSXLineConfigConsole.shouldEnable('));
    expect(source, contains('runApp(const MSXDevToolHost('));
  });
}
