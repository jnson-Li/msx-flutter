# iOS 项目混淆脚本使用说明

## 功能特性

1. **文件夹混淆**：为文件夹添加前缀，重命名文件夹
2. **类名混淆**：为类名添加前缀，重命名类文件
3. **代码替换**：自动替换代码中所有类名引用
4. **项目文件更新**：自动更新 `project.pbxproj` 中的文件路径和引用
5. **映射保存**：保存混淆映射到 JSON 文件，便于后续恢复或调试

## 使用方法

### 基本使用

```bash
# 在项目根目录运行
python3 scripts/obfuscate_ios.py
```

### 使用配置文件

```bash
# 使用自定义配置文件
python3 scripts/obfuscate_ios.py --config scripts/obfuscate_config.json
```

### 查看帮助

```bash
python3 scripts/obfuscate_ios.py --help
```

## 配置说明

### 默认配置

脚本内置了默认配置，可以直接使用：

- **文件夹前缀**：`OBF`
- **类前缀**：`OBF`
- **启用文件夹混淆**：是
- **启用类名混淆**：是

### 自定义配置

创建配置文件 `obfuscate_config.json`：

```json
{
  "folder_prefix": "OBF",
  "class_prefix": "OBF",
  "rename_folders": true,
  "rename_classes": true,
  "ignore_folders": ["DXRisk", "Lib", "Assets.xcassets"],
  "ignore_files": ["AppDelegate.swift", "Info.plist"],
  "ignore_extensions": [".png", ".jpg", ".json"]
}
```

### 配置项说明

- `folder_prefix`: 文件夹前缀（默认：`OBF`）
- `class_prefix`: 类名前缀（默认：`OBF`）
- `rename_folders`: 是否重命名文件夹（默认：`true`）
- `rename_classes`: 是否重命名类（默认：`true`）
- `ignore_folders`: 忽略的文件夹列表
- `ignore_files`: 忽略的文件列表
- `ignore_extensions`: 忽略的文件扩展名列表

## 默认忽略项

脚本默认会忽略以下内容：

### 文件夹
- `DXRisk`, `Lib`, `Assets.xcassets`
- 所有 `.lproj` 语言文件夹
- `.git`, `Pods`, `Frameworks` 等系统文件夹

### 文件
- `AppDelegate.swift`（入口文件）
- `Info.plist`（配置文件）
- `Runner-Bridging-Header.h`（桥接头文件）
- `GeneratedPluginRegistrant.*`（Flutter 生成文件）
- `GoogleService-Info.plist`（Firebase 配置）
- Storyboard 文件

### 扩展名
- 图片文件：`.png`, `.jpg`, `.jpeg`, `.gif`, `.webp`
- 配置文件：`.json`, `.plist`, `.strings`, `.xcconfig`
- Objective-C 文件：`.h`, `.m`, `.mm`（暂时不处理）
- 框架文件：`.framework`, `.bundle`, `.xcframework`

## 混淆映射

混淆完成后，脚本会在 `ios/obfuscation_mapping.json` 中保存映射关系：

```json
{
  "folder_mapping": {
    "Common": "OBFCommonA1B2C3",
    "JCCommon/Utils": "OBFJCCommonA1B2C3/OBFUtilsD4E5F6"
  },
  "class_mapping": {
    "AccountManager": "OBFAccountManagerG7H8I9",
    "UserInfo": "OBFUserInfoJ0K1L2"
  },
  "file_mapping": {
    "Common/AppInfo.swift": "OBFCommonA1B2C3/OBFAppInfoG7H8I9.swift"
  },
  "folder_prefix": "OBF",
  "class_prefix": "OBF"
}
```

## 使用步骤

1. **备份项目**
   ```bash
   git commit -a -m "备份：混淆前"
   # 或
   git stash
   ```

2. **运行混淆脚本**
   ```bash
   python3 scripts/obfuscate_ios.py
   ```

3. **在 Xcode 中操作**
   - 打开 Xcode 项目
   - 执行 `Product > Clean Build Folder` (Shift + Cmd + K)
   - 重新编译项目

4. **验证**
   - 检查项目是否能正常编译
   - 检查功能是否正常
   - 检查混淆映射文件是否正确生成

## 注意事项

⚠️ **重要提示**：

1. **执行前必须备份**：混淆操作不可逆，请确保已备份或提交到 Git
2. **测试编译**：混淆后务必在 Xcode 中测试编译
3. **检查映射文件**：混淆映射文件可用于调试和恢复
4. **不要重复运行**：同一项目不要重复运行混淆脚本
5. **忽略项配置**：根据项目需要调整忽略列表

## 故障排除

### 问题：编译错误

**解决方案**：
1. 检查 `ios/obfuscation_mapping.json` 查看映射关系
2. 检查是否有类名未正确替换
3. 在 Xcode 中检查文件引用是否正确

### 问题：文件找不到

**解决方案**：
1. 检查 `project.pbxproj` 中的文件路径是否正确
2. 检查文件夹重命名是否正确
3. 手动在 Xcode 中重新添加文件引用

### 问题：类名冲突

**解决方案**：
1. 检查是否有系统类被误混淆
2. 将系统类添加到忽略列表
3. 检查类名提取逻辑是否正确

## 示例

### 混淆前

```
MSX/
├── Common/
│   ├── AppInfo.swift (class AppInfo)
│   └── UserInfo.swift (class UserInfo)
└── JCCommon/
    └── Utils/
        └── GCDUtils.swift (class GCDUtils)
```

### 混淆后

```
MSX/
├── OBFCommonA1B2C3/
│   ├── OBFAppInfoG7H8I9.swift (class OBFAppInfoG7H8I9)
│   └── OBFUserInfoJ0K1L2.swift (class OBFUserInfoJ0K1L2)
└── OBFJCCommonD4E5F6/
    └── OBFUtilsM3N4O5/
        └── OBFGCDUtilsP6Q7R8.swift (class OBFGCDUtilsP6Q7R8)
```

## 技术支持

如有问题，请检查：
1. Python 版本（需要 Python 3.6+）
2. 文件权限
3. 项目结构是否符合预期

