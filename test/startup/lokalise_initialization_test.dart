import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';

void main() {
  test('Lokalise 初始化未完成前，启动步骤不会结束', () async {
    final initialization = Completer<void>();
    var initialized = false;

    final startup = initializeLokalise(
      initializer: () async {
        await initialization.future;
        initialized = true;
      },
    );

    await Future<void>.delayed(Duration.zero);
    expect(initialized, isFalse);

    initialization.complete();
    await startup;

    expect(initialized, isTrue);
  });
}
