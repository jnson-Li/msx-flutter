# iOS 项目重命名说明

## 概述

此脚本将 iOS 工程从 `MXCM` 重命名为 `MSX`（Xcode 工程名 / target / 源码目录）。

**不会修改** Bundle Identifier（当前为 `com.dac.msx`）。如需改包名，请在 Xcode 中单独处理。

## 使用方法

### 1. 执行重命名脚本

在 `flutter_jc` 根目录运行：

```bash
python3 scripts/rename_ios_project_name.py
```

非交互执行（跳过确认）：

```bash
python3 scripts/rename_ios_project_name.py --yes
```

### 2. 重新安装 CocoaPods

```bash
cd ios
pod deintegrate
LANG=en_US.UTF-8 pod install
```

### 3. 在 Xcode 中打开项目

```bash
cd ios
open MSX.xcworkspace
```

若尚未 `pod install`，可先打开 `MSX.xcodeproj`。

### 4. 验证和清理

1. 在 Xcode 中检查项目设置：
   - Product Name: `MSX`
   - Bundle Identifier: 确认仍为原来的值
   - Code Signing: 检查证书和配置文件
2. 清理构建：`Product` → `Clean Build Folder` (Shift + Command + K)
3. 重新构建：`Product` → `Build` (Command + B)

## 脚本执行的操作

1. 重命名 `MXCM.xcodeproj` → `MSX.xcodeproj`
2. 重命名 `MXCM.xcworkspace` → `MSX.xcworkspace`（若存在）
3. 重命名 `MXCM/` 目录 → `MSX/`
4. 重命名 `MXCM.entitlements` → `MSX.entitlements`
5. 重命名 `MXCM-Bridging-Header.h` → `MSX-Bridging-Header.h`
6. 重命名 `MXCMTests/` → `MSXTests/`
7. 更新 `project.pbxproj`、`Podfile`、scheme 中的引用
8. 创建 `Runner.xcscheme`（指向 `MSX` target，兼容 Flutter）

## 注意事项

1. **备份项目**：执行前请提交更改或创建备份
2. **关闭 Xcode**：执行脚本前请关闭 Xcode
3. **Bundle Identifier**：脚本不修改 iOS `com.dac.msx` / Android 正式包 `com.msx.exapp`（测试包 `com.aiden`）
4. **Code Signing**：重命名后可能需要重新选择签名
5. **Flutter**：建议随后执行 `flutter clean` 与 `flutter pub get`

## 故障排除

清理缓存后重建：

```bash
flutter clean
cd ios
rm -rf build Pods
LANG=en_US.UTF-8 pod install
```

## 回滚

```bash
git checkout ios/
```
