#!/bin/sh
dart run pigeon \
  --input pigeon/AppHostApi.dart \
  --package_name msx \
  --dart_out lib/msx_apis/pigeon/AppHostApi.dart \
  --swift_out ios/MSX/XCXCXCMFlutter/AppHostApi.swift \
  --kotlin_out android/app/src/main/java/com/app/cv/flutter/AppHostApi.kt

sed -i ""  "s/Result</Swift.Result</g"  ios/MSX/XCXCXCMFlutter/AppHostApi.swift
