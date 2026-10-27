# Android 工程结构

| 路径 | 说明 |
| --- | --- |
| `android/app` | Android 应用模块、Manifest、资源和原生入口 |
| `android/build.gradle` 或 `android/build.gradle.kts` | Android 工程级插件和构建配置，以实际文件为准 |
| `android/gradle` | Gradle Wrapper 和构建辅助文件 |
| `android/gradle.properties` | Gradle/JVM 及 Android 构建参数 |
| `android/settings.gradle` 或 `settings.gradle.kts` | 模块、插件和仓库配置 |
| `android/app/src/main` | 主 Manifest、资源和 Kotlin/Java 源码 |
| `android/app/src/debug` | Debug 专用配置 |
| `android/app/src/release` | Release 专用配置 |

## 原生边界

Flutter 页面和业务代码主要位于 `lib/`；Android 原生能力通常通过 Flutter Plugin、MethodChannel、Pigeon 或已有 Manager 暴露给 Dart。修改原生能力时，需要同时检查 Dart 调用方、协议生成文件和 Android 实现。

## 构建检查

```bash
cd android
./gradlew app:assembleDebug
cd ..
```

如果 Gradle 构建失败，先记录 JDK、Gradle、Android Gradle Plugin 和 compileSdk 版本，再判断是环境问题还是依赖兼容问题。
