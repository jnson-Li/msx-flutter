# Flutter 图片资源混淆脚本使用说明

## 功能特性

1. **批量处理图片**：自动扫描 `assets` 目录下的所有图片文件
2. **微调处理**：通过微调亮度、对比度或添加肉眼不可见的噪点来改变文件 MD5/Hash
3. **保持视觉效果**：确保处理后图片视觉效果不变，但文件哈希值已改变
4. **多格式支持**：
   - 位图格式：PNG, JPG, JPEG, WEBP, GIF, BMP
   - 矢量图：SVG（通过添加不可见注释）
5. **自动备份**：处理前自动备份原始文件
6. **恢复功能**：支持从备份恢复文件

## 安装依赖

脚本需要 Python 3.6+ 和以下 Python 包：

```bash
pip3 install Pillow numpy
```

或者使用 requirements.txt：

```bash
pip3 install -r scripts/requirements.txt
```

## 使用方法

### 按当前资源刷新历史映射

当资源已经整理完成，只需要使四份 `image_path_mapping*.json` 的右侧目标与现有文件、`lib/generated/jc_assets.dart` 一致时，在项目根目录运行：

```bash
python3 scripts/refresh_resource_mappings.py
python3 scripts/refresh_resource_mappings.py --check
```

刷新工具不改动资源、业务源码或生成的资源常量文件。它按准确常量、实际路径和唯一内容 MD5 匹配目标；旧路径、旧常量名及 MD5 查找键保持原含义，不按名称相似度猜测替代资源。

找不到现存资源或存在多个候选的记录，从有效映射移入 `scripts/image_path_mapping.unresolved.json`，保留原查找键和待确认的 MSX 目标。后续补齐资源并重新生成常量后，再运行刷新工具即可重试这些记录。`--check` 仅检查是否需要刷新，不写文件。

本次刷新后的路径映射、常量映射、常量到路径映射各有 1,154 条有效记录，MD5 映射有 1,152 条；每份映射各保留 173 条未解析记录。`msx_icons_coin_default` 的目标已按现有常量从 `.webp` 修正为 `.svg`。

验证：`fvm flutter test test/tool/refresh_resource_mappings_test.dart --reporter expanded` 的 6 项测试通过；`fvm dart analyze test/tool/refresh_resource_mappings_test.dart` 无问题；`python3 scripts/refresh_resource_mappings.py --check` 通过。测试覆盖准确匹配、扩展名变化、唯一内容匹配、缺失项恢复、歧义隔离及重复执行。

### 基本使用

```bash
# 在项目根目录运行
python3 scripts/obfuscate_images.py
```

### 预览模式（不实际修改文件）

```bash
python3 scripts/obfuscate_images.py --dry-run
```

### 自定义参数

```bash
# 调整亮度范围（默认 0.01，范围 -0.01 到 0.01）
python3 scripts/obfuscate_images.py --brightness 0.005

# 调整对比度范围（默认 0.01）
python3 scripts/obfuscate_images.py --contrast 0.005

# 调整噪点强度（默认 1，范围 0-5）
python3 scripts/obfuscate_images.py --noise 2

# 只调整亮度，不调整对比度和噪点
python3 scripts/obfuscate_images.py --no-contrast --no-noise

# 只添加噪点，不调整亮度和对比度
python3 scripts/obfuscate_images.py --no-brightness --no-contrast
```

### 处理特定文件

```bash
# 只处理文件名包含 "icon" 的文件
python3 scripts/obfuscate_images.py --pattern icon
```

### 从备份恢复

```bash
python3 scripts/obfuscate_images.py --restore
```

## 参数说明

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `--dry-run` | 预览模式，不实际修改文件 | False |
| `--restore` | 从备份恢复文件 | False |
| `--pattern` | 只处理包含指定字符串的文件名 | None |
| `--brightness` | 亮度调整范围 | 0.01 |
| `--contrast` | 对比度调整范围 | 0.01 |
| `--noise` | 噪点强度 | 1 |
| `--no-brightness` | 不调整亮度 | False |
| `--no-contrast` | 不调整对比度 | False |
| `--no-noise` | 不添加噪点 | False |

## 工作原理

### 位图处理（PNG, JPG, WEBP 等）

1. **亮度微调**：在原始像素值基础上添加非常小的随机偏移（-0.01 到 0.01）
2. **对比度微调**：轻微调整对比度因子（±0.01）
3. **添加噪点**：添加极小的随机噪点（标准差为 1 的高斯噪声）

这些调整都是肉眼几乎不可见的，但足以改变文件的二进制内容，从而改变 MD5 值。

### SVG 处理

SVG 是文本格式，通过在 `<svg>` 标签后添加不可见的注释来改变文件内容：

```xml
<svg ...>
  <!-- 123456 -->
  ...
</svg>
```

## 文件结构

处理后的文件结构：

```
项目根目录/
├── assets/              # 原始资源目录（处理后文件）
├── assets_backup/       # 备份目录（自动创建）
└── scripts/
    ├── obfuscate_images.py
    └── image_obfuscate_mapping.json  # 映射文件（记录处理信息）
```

## 注意事项

1. **首次运行**：脚本会自动备份所有处理的文件到 `assets_backup` 目录
2. **重复运行**：已处理的文件不会重复备份，但会重新处理（可能进一步改变 MD5）
3. **SVG 文件**：SVG 文件通过添加注释改变，不影响渲染效果
4. **透明图片**：PNG 透明图片会保持透明度通道不变
5. **文件质量**：处理后的图片质量几乎不变（JPEG 质量 95，PNG 不压缩）
6. **MD5 验证**：脚本会显示每个文件处理前后的 MD5 值，确保已改变

## 示例输出

```
📁 扫描目录: /path/to/project/assets
⚙️  配置: 亮度调整=True, 对比度调整=True, 添加噪点=True

📊 找到 150 个图片文件

[1/150] 处理: icons/icon_home.svg
  ✅ MD5 已改变: a1b2c3d4... → e5f6g7h8...

[2/150] 处理: home/banner.png
  ✅ MD5 已改变: 12345678... → 87654321...

...

============================================================
📊 处理完成统计:
  总文件数: 150
  成功处理: 150
  处理失败: 0
  MD5 已改变: 150
  MD5 未改变: 0
============================================================
```

## 故障排除

### 问题：提示需要安装 Pillow 和 numpy

**解决**：
```bash
pip3 install Pillow numpy
```

### 问题：某些图片处理后 MD5 未改变

**原因**：可能是参数设置太小，或者图片本身特性导致

**解决**：
1. 增加亮度/对比度调整范围：`--brightness 0.02 --contrast 0.02`
2. 增加噪点强度：`--noise 2`
3. 确保启用了所有处理选项

### 问题：处理后图片视觉效果有变化

**原因**：参数设置过大

**解决**：
1. 减小参数值：`--brightness 0.005 --contrast 0.005 --noise 0.5`
2. 使用预览模式先测试：`--dry-run`

### 问题：需要恢复文件

**解决**：
```bash
python3 scripts/obfuscate_images.py --restore
```

## 最佳实践

1. **首次使用**：先用 `--dry-run` 预览要处理的文件
2. **小范围测试**：使用 `--pattern` 参数先处理少量文件测试效果
3. **参数调整**：根据实际效果调整参数，确保 MD5 改变但视觉效果不变
4. **版本控制**：建议在 Git 中忽略 `assets_backup` 目录和映射文件
5. **定期备份**：重要资源建议额外备份

## 技术细节

- **亮度调整**：`pixel_new = pixel_old + (brightness_delta * 255)`，然后裁剪到 [0, 255]
- **对比度调整**：`pixel_new = (pixel_old - mean) * contrast_factor + mean`
- **噪点添加**：使用 `numpy.random.normal(0, noise_strength)` 生成高斯噪声
- **MD5 计算**：使用 `hashlib.md5()` 计算文件哈希值

## 许可证

本脚本为项目内部工具，遵循项目许可证。
