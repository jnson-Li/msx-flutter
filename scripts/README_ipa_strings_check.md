# IPA 字符串检查工具使用说明

## 📋 工具说明

`check_ipa_strings.py` 用于检查 IPA 包中字符串的可见性，提取并分析所有字符串。

## 🚀 使用方法

### 基本用法

```bash
python3 scripts/check_ipa_strings.py <ipa_file_path>
```

### 示例

```bash
# 检查 IPA 文件
python3 scripts/check_ipa_strings.py build/ios/ipa/YourApp.ipa

# 指定输出目录
python3 scripts/check_ipa_strings.py YourApp.ipa ./output
```

## 📁 输出文件位置

### 默认位置

**输出文件会保存在 IPA 文件所在的目录下**

例如：
- 如果 IPA 文件是：`build/ios/ipa/YourApp.ipa`
- 那么输出文件是：`build/ios/ipa/ipa_strings_analysis.txt`

### 指定输出目录

如果提供了第二个参数（输出目录），文件会保存在指定目录：

```bash
python3 scripts/check_ipa_strings.py YourApp.ipa ./output
# 输出文件：./output/ipa_strings_analysis.txt
```

## 📄 输出文件内容

输出文件 `ipa_strings_analysis.txt` 包含以下内容：

1. **文件头信息**
   - IPA 文件路径
   - 分析时间
   - 总字符串数量

2. **敏感字符串列表**（如果发现）
   - 包含关键词如：api_key, token, secret, password 等的字符串

3. **所有提取的字符串**（前1000个）
   - 按字母顺序排序
   - 如果超过1000个，会提示使用 `strings` 命令获取完整列表

## 👀 如何查看结果

### 方法 1：使用 cat 命令（终端）

```bash
# 查看完整文件
cat build/ios/ipa/ipa_strings_analysis.txt

# 查看前100行
head -100 build/ios/ipa/ipa_strings_analysis.txt

# 查看敏感字符串部分
grep -A 1000 "敏感字符串" build/ios/ipa/ipa_strings_analysis.txt
```

### 方法 2：使用文本编辑器

```bash
# macOS
open build/ios/ipa/ipa_strings_analysis.txt

# 或使用你喜欢的编辑器
code build/ios/ipa/ipa_strings_analysis.txt
vim build/ios/ipa/ipa_strings_analysis.txt
```

### 方法 3：使用 less 命令（分页查看）

```bash
less build/ios/ipa/ipa_strings_analysis.txt
# 按空格键翻页，按 q 退出
```

## 📊 输出文件示例结构

```
IPA 字符串分析结果
================================================================================

IPA 文件路径: build/ios/ipa/YourApp.ipa
分析时间: 2024-01-15 10:30:45
总字符串数量: 15234

================================================================================
⚠️  敏感字符串列表
================================================================================
sk_live_1234567890abcdef
api_key_secret_xyz
firebase_token_abc123
...

================================================================================
所有提取的字符串（前1000个）
================================================================================
注意：如果字符串数量超过1000个，只显示前1000个
可以使用 'strings' 命令提取完整列表

/application_main
/early-warning
0
1
...
```

## 🔍 查找特定字符串

### 在输出文件中搜索

```bash
# 搜索包含 "api" 的字符串
grep -i "api" build/ios/ipa/ipa_strings_analysis.txt

# 搜索包含 "token" 的字符串
grep -i "token" build/ios/ipa/ipa_strings_analysis.txt

# 搜索包含 "secret" 的字符串
grep -i "secret" build/ios/ipa/ipa_strings_analysis.txt
```

### 获取完整字符串列表

如果输出文件只显示了前1000个字符串，可以使用以下命令获取完整列表：

```bash
# 1. 解压 IPA
unzip YourApp.ipa -d /tmp/ipa_extract

# 2. 提取所有字符串
strings /tmp/ipa_extract/Payload/*/Frameworks/App.framework/App > all_strings.txt

# 3. 查看完整列表
cat all_strings.txt | less
```

## ⚠️ 注意事项

1. **文件大小**：输出文件可能很大（几MB到几十MB），取决于应用中的字符串数量
2. **敏感信息**：输出文件包含从 IPA 中提取的所有字符串，可能包含敏感信息，请妥善保管
3. **完整列表**：如果字符串超过1000个，建议使用 `strings` 命令获取完整列表

## 🛠️ 故障排除

### 问题：找不到 strings 命令

**解决方案**：安装 Xcode Command Line Tools

```bash
xcode-select --install
```

### 问题：输出文件为空

**可能原因**：
1. IPA 文件格式不正确
2. Flutter 应用未正确编译
3. 二进制文件路径不正确

**解决方案**：检查 IPA 文件结构

```bash
unzip -l YourApp.ipa | grep "App.framework/App"
```

### 问题：权限错误

**解决方案**：确保有读取 IPA 文件的权限

```bash
chmod +r YourApp.ipa
```

## 📚 相关文档

- [字符串安全分析文档](./string_security_analysis.md)
- [字符串扫描工具](./string_work_flutter.py)

## 💡 快速参考

```bash
# 1. 检查 IPA
python3 scripts/check_ipa_strings.py build/ios/ipa/YourApp.ipa

# 2. 查看结果文件位置（脚本会显示）
# 输出：build/ios/ipa/ipa_strings_analysis.txt

# 3. 打开结果文件
open build/ios/ipa/ipa_strings_analysis.txt

# 4. 搜索敏感字符串
grep -i "token\|secret\|password" build/ios/ipa/ipa_strings_analysis.txt
```
