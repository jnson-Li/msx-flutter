# 字符串匹配率分析指南

## 功能说明

`analyze_string_match.py` 脚本用于分析：
1. 从 IPA 包中提取的字符串（`my_strings.txt`）
2. 项目代码中扫描出的字符串（`flutter_strings_output.json`）

计算两者之间的匹配率，帮助识别：
- ✅ 哪些字符串确实被打包进了 IPA
- ⚠️ 哪些字符串只在 IPA 中（可能是第三方库、系统库）
- ⚠️ 哪些字符串只在项目中（可能被优化掉了）

## 使用方法

### 步骤 1: 准备数据文件

#### 1.1 提取 IPA 中的字符串

```bash
# 方法 1: 使用便捷脚本（推荐）
./scripts/extract_strings_from_ipa.sh YourApp.ipa my_strings.txt

# 方法 2: 手动提取
unzip YourApp.ipa -d /tmp/ipa
strings /tmp/ipa/Payload/*/Frameworks/App.framework/App > my_strings.txt
```

#### 1.2 扫描项目中的字符串

```bash
# 运行扫描脚本
python3 scripts/string_work_flutter.py

# 这会生成：scripts/flutter_strings_output.json
```

### 步骤 2: 运行分析脚本

```bash
# 基本用法
python3 scripts/analyze_string_match.py my_strings.txt scripts/flutter_strings_output.json

# 指定输出报告文件
python3 scripts/analyze_string_match.py my_strings.txt scripts/flutter_strings_output.json match_report.json
```

## 输出说明

### 控制台输出

脚本会在控制台显示：

1. **统计结果**
   - IPA 中的字符串总数
   - 项目中的字符串总数
   - 匹配的字符串数量
   - 匹配率（百分比）

2. **只在 IPA 中的字符串**（前50个）
   - 可能是编译生成的字符串
   - 第三方库的字符串
   - Flutter 框架的字符串

3. **只在项目中的字符串**（前50个）
   - 可能被编译器优化掉了
   - 条件编译未包含的代码

4. **匹配的字符串分析**（按类）
   - 显示匹配字符串最多的类

5. **敏感字符串检查**
   - 检查是否包含敏感关键词

### JSON 报告文件

如果指定了输出文件，会生成详细的 JSON 报告：

```json
{
  "summary": {
    "ipa_strings_count": 15234,
    "project_strings_count": 12345,
    "matched_count": 8500,
    "only_in_ipa_count": 6734,
    "only_in_project_count": 3845,
    "match_rate": 55.78
  },
  "matched_strings": [...],
  "only_in_ipa": [...],
  "only_in_project": [...],
  "class_match_stats": {...},
  "sensitive_strings": {...}
}
```

## 匹配率解读

### 正常情况

- **匹配率 50-70%**：✅ 正常
  - 说明大部分项目字符串被打包了
  - 差异主要来自第三方库和系统库

### 需要注意的情况

- **匹配率 < 30%**：⚠️ 可能有问题
  - 检查 IPA 文件是否正确
  - 检查项目字符串扫描是否完整

- **匹配率 > 90%**：⚠️ 可能有问题
  - 检查是否包含了太多第三方库的字符串
  - 检查字符串提取是否完整

## 实际示例

### 示例 1: 基本分析

```bash
# 1. 提取 IPA 字符串
./scripts/extract_strings_from_ipa.sh build/ios/ipa/YourApp.ipa my_strings.txt

# 2. 扫描项目字符串（如果还没做）
python3 scripts/string_work_flutter.py

# 3. 运行分析
python3 scripts/analyze_string_match.py my_strings.txt scripts/flutter_strings_output.json
```

**输出示例：**
```
==========================================
统计结果
==========================================
IPA 中的字符串总数: 15,234
项目中的字符串总数: 12,345
匹配的字符串数量: 8,500
只在 IPA 中的字符串: 6,734
只在项目中的字符串: 3,845

📊 匹配率: 55.78%
```

### 示例 2: 生成详细报告

```bash
python3 scripts/analyze_string_match.py \
  my_strings.txt \
  scripts/flutter_strings_output.json \
  string_match_report.json

# 查看报告
cat string_match_report.json | python3 -m json.tool | less
```

## 分析结果的应用

### 1. 安全分析

**检查敏感字符串：**
```bash
# 查看报告中标记的敏感字符串
cat string_match_report.json | grep -A 10 "sensitive_strings"
```

**重点关注：**
- 只在 IPA 中出现的敏感字符串（可能来自第三方库）
- 匹配的敏感字符串（确认是否应该存在）

### 2. 代码优化

**识别未使用的字符串：**
- 只在项目中出现的字符串可能未被使用
- 可以考虑移除以减少包体积

### 3. 依赖分析

**识别第三方库字符串：**
- 只在 IPA 中的字符串可能来自第三方库
- 帮助了解应用依赖

## 常见问题

### Q1: 匹配率很低怎么办？

**可能原因：**
1. IPA 文件不正确或损坏
2. 项目字符串扫描不完整
3. 字符串标准化问题

**解决方法：**
```bash
# 1. 验证 IPA 文件
unzip -t YourApp.ipa

# 2. 重新扫描项目字符串
python3 scripts/string_work_flutter.py

# 3. 检查文件编码
file my_strings.txt
file scripts/flutter_strings_output.json
```

### Q2: 如何查看详细报告？

```bash
# 方法 1: 使用 Python 格式化
cat string_match_report.json | python3 -m json.tool | less

# 方法 2: 使用 jq（如果已安装）
cat string_match_report.json | jq '.' | less

# 方法 3: 提取特定部分
cat string_match_report.json | python3 -c "import sys, json; data=json.load(sys.stdin); print(json.dumps(data['summary'], indent=2))"
```

### Q3: 如何只分析特定类型的字符串？

可以修改脚本，添加过滤条件：

```python
# 在 analyze_strings 函数中添加过滤
def filter_strings(strings, min_length=3, max_length=1000):
    return {s for s in strings if min_length <= len(s) <= max_length}
```

## 完整工作流

```bash
# 1. 构建混淆 IPA
./scripts/build_ipa_obfuscated.sh 1.0.0 100

# 2. 提取 IPA 字符串
./scripts/extract_strings_from_ipa.sh build/ios/ipa/*.ipa my_strings.txt

# 3. 扫描项目字符串
python3 scripts/string_work_flutter.py

# 4. 分析匹配率
python3 scripts/analyze_string_match.py \
  my_strings.txt \
  scripts/flutter_strings_output.json \
  match_report.json

# 5. 查看报告
cat match_report.json | python3 -m json.tool | less
```

## 相关脚本

- `extract_strings_from_ipa.sh` - 提取 IPA 字符串
- `string_work_flutter.py` - 扫描项目字符串
- `check_ipa_strings.py` - 检查 IPA 字符串
- `analyze_string_match.py` - 分析匹配率（本脚本）

## 总结

使用 `analyze_string_match.py` 可以：
1. ✅ 了解代码字符串有多少被打包进 IPA
2. ✅ 识别可能的安全风险
3. ✅ 发现未使用的字符串
4. ✅ 分析应用依赖

**推荐流程：**
```bash
# 一键分析
./scripts/extract_strings_from_ipa.sh YourApp.ipa my_strings.txt && \
python3 scripts/string_work_flutter.py && \
python3 scripts/analyze_string_match.py my_strings.txt scripts/flutter_strings_output.json
```
