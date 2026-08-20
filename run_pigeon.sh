#!/bin/sh
dart run pigeon \
  --input pigeon/AppHostApi.dart \
  --dart_out lib/apis/pigeon/AppHostApi.dart \
  --swift_out ios/MSX/XCXCXCMFlutter/AppHostApi.swift \
  --kotlin_out android/app/src/main/java/com/app/jc/flutter/AppHostApi.kt \

sed -i ""  "s/Result</Swift.Result</g"  ios/MSX/XCXCXCMFlutter/AppHostApi.swift