import 'dart:async';
import 'package:build/build.dart';

Builder generatorCleanupBuilder(BuilderOptions options) {
  return CleanupBuilder();
}

class CleanupBuilder extends Builder {
  @override
  FutureOr<void> build(BuildStep buildStep) {
    print("=====》CleanupBuilder ${buildStep.inputId}");
  }

  @override
  // TODO: implement buildExtensions
  Map<String, List<String>> get buildExtensions => throw UnimplementedError();
}
