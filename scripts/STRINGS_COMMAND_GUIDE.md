# strings 命令使用指南

## 命令说明

`strings` 命令用于从二进制文件中提取所有可打印的字符串。这对于分析 IPA 包中的字符串非常有用。

## 基本用法

### 完整流程

```bash
# 步骤 1: 解压 IPA 文件
unzip YourApp.ipa -d /tmp/ipa_extract

# 步骤 2: 提取字符串
strings /tmp/ipa_extract/Payload/*/Frameworks/App.framework/App > all_strings.txt

# 步骤 3: 查看结果
cat all_strings.txt
```

## 详细步骤说明

### 步骤 1: 解压 IPA 文件

**IPA 文件结构：**
```
YourApp.ipa
└── Payload/
    └── YourApp.app/
        └── Frameworks/
            └── App.framework/
                └── App  ← 这是包含 Dart 代码的二进制文件
```

**解压命令：**
```bash
# 解压到临时目录
unzip YourApp.ipa -d /tmp/ipa_extract

# 或者解压到当前目录
unzip YourApp.ipa
```

**参数说明：**
- `-d /tmp/ipa_extract`：指定解压目录
- 如果不指定 `-d`，会解压到当前目录

### 步骤 2: 使用 strings 提取字符串

**基本命令：**
```bash
strings Payload/*/Frameworks/App.framework/App > all_strings.txt
```

**命令解析：**
- `strings`：提取字符串的命令
- `Payload/*/Frameworks/App.framework/App`：二进制文件路径
  - `Payload/*`：匹配 Payload 下的所有目录
  - `/Frameworks/App.framework/App`：Flutter 应用的二进制文件
- `> all_strings.txt`：将输出保存到文件

**完整路径示例：**
```bash
# 如果知道确切的路径
strings /tmp/ipa_extract/Payload/MSX.app/Frameworks/App.framework/App > all_strings.txt

# 使用通配符（推荐）
strings /tmp/ipa_extract/Payload/*/Frameworks/App.framework/App > all_strings.txt
```

### 步骤 3: 查看结果

```bash
# 查看完整内容
cat all_strings.txt

# 分页查看
less all_strings.txt

# 查看前100行
head -100 all_strings.txt

# 查看后100行
tail -100 all_strings.txt

# 搜索特定字符串
grep "api_key" all_strings.txt
grep -i "token" all_strings.txt  # 不区分大小写
```

## 使用便捷脚本（推荐）

我已经创建了一个便捷脚本，自动处理所有步骤：

```bash
# 使用脚本（最简单）
./scripts/extract_strings_from_ipa.sh build/ios/ipa/YourApp.ipa

# 指定输出文件
./scripts/extract_strings_from_ipa.sh YourApp.ipa my_strings.txt
```

**脚本功能：**
- ✅ 自动解压 IPA
- ✅ 自动查找二进制文件
- ✅ 提取字符串
- ✅ 统计结果
- ✅ 检查敏感字符串
- ✅ 自动清理临时文件

## 常见问题

### Q1: 找不到 strings 命令？

**macOS 解决方案：**
```bash
# 安装 Xcode Command Line Tools
xcode-select --install
```

**Linux 解决方案：**
```bash
# Debian/Ubuntu
sudo apt-get install binutils

# CentOS/RHEL
sudo yum install binutils
```

**验证安装：**
```bash
which strings
strings --version
```

### Q2: 找不到 App.framework/App 文件？

**可能的原因：**
1. IPA 文件格式不正确
2. Flutter 应用未正确编译
3. 路径不正确

**解决方法：**
```bash
# 1. 检查 IPA 文件结构
unzip -l YourApp.ipa | grep "App.framework"

# 2. 查找所有二进制文件
find /tmp/ipa_extract -name "App" -type f

# 3. 查找所有 .app 目录
find /tmp/ipa_extract -name "*.app" -type d
```

### Q3: 输出文件太大？

**原因：** 应用中有大量字符串

**解决方法：**
```bash
# 只提取长度大于4的字符串（过滤短字符串）
strings -n 4 Payload/*/Frameworks/App.framework/App > all_strings.txt

# 只提取长度在10-100之间的字符串
strings Payload/*/Frameworks/App.framework/App | awk 'length($0) >= 10 && length($0) <= 100' > all_strings.txt

# 压缩输出文件
strings Payload/*/Frameworks/App.framework/App > all_strings.txt
gzip all_strings.txt  # 压缩为 all_strings.txt.gz
```

### Q4: 如何只提取特定类型的字符串？

```bash
# 只提取包含特定关键词的字符串
strings Payload/*/Frameworks/App.framework/App | grep "api" > api_strings.txt

# 提取 URL
strings Payload/*/Frameworks/App.framework/App | grep -E "https?://" > urls.txt

# 提取邮箱
strings Payload/*/Frameworks/App.framework/App | grep -E "[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}" > emails.txt
```

## strings 命令参数

### 常用参数

```bash
# -n <长度>：只显示长度大于等于指定值的字符串
strings -n 4 file.bin  # 只显示长度 >= 4 的字符串

# -a：扫描整个文件（默认行为）
strings -a file.bin

# -t <格式>：在每行前显示偏移量
strings -t x file.bin  # 十六进制偏移量
strings -t d file.bin  # 十进制偏移量
strings -t o file.bin  # 八进制偏移量

# -e <编码>：指定字符编码
strings -e s file.bin  # 7-bit
strings -e S file.bin  # 8-bit
strings -e b file.bin  # 16-bit big-endian
strings -e l file.bin  # 16-bit little-endian
```

### 实际示例

```bash
# 提取长度 >= 10 的字符串，显示偏移量
strings -n 10 -t x Payload/*/Frameworks/App.framework/App > strings_with_offset.txt

# 提取并排序去重
strings Payload/*/Frameworks/App.framework/App | sort -u > unique_strings.txt

# 提取并统计
strings Payload/*/Frameworks/App.framework/App | sort | uniq -c | sort -rn > strings_count.txt
```

## 完整示例

### 示例 1: 基本提取

```bash
# 1. 解压
unzip YourApp.ipa -d /tmp/ipa

# 2. 提取
strings /tmp/ipa/Payload/*/Frameworks/App.framework/App > all_strings.txt

# 3. 查看
head -50 all_strings.txt
```

### 示例 2: 提取并搜索敏感信息

```bash
# 1. 提取所有字符串
strings Payload/*/Frameworks/App.framework/App > all_strings.txt

# 2. 搜索敏感关键词
grep -iE "api_key|token|secret|password" all_strings.txt > sensitive_strings.txt

# 3. 查看结果
cat sensitive_strings.txt
```

### 示例 3: 提取并分析

```bash
# 1. 提取并去重
strings Payload/*/Frameworks/App.framework/App | sort -u > unique_strings.txt

# 2. 统计字符串长度分布
strings Payload/*/Frameworks/App.framework/App | awk '{print length($0)}' | sort -n | uniq -c > length_distribution.txt

# 3. 查找最长的字符串
strings Payload/*/Frameworks/App.framework/App | awk '{print length($0), $0}' | sort -rn | head -20
```

## 与 check_ipa_strings.py 的区别

| 工具 | 功能 | 输出 |
|------|------|------|
| `strings` 命令 | 提取所有字符串 | 纯文本文件 |
| `check_ipa_strings.py` | 提取 + 分析 + 敏感检查 | 结构化报告 |

**建议：**
- 快速提取：使用 `strings` 命令
- 详细分析：使用 `check_ipa_strings.py` 脚本

## 相关工具

1. **extract_strings_from_ipa.sh** - 便捷提取脚本
2. **check_ipa_strings.py** - 详细分析脚本
3. **string_work_flutter.py** - 代码扫描脚本

## 总结

**最简单的使用方法：**
```bash
# 使用便捷脚本（推荐）
./scripts/extract_strings_from_ipa.sh YourApp.ipa

# 或手动执行
unzip YourApp.ipa -d /tmp/ipa
strings /tmp/ipa/Payload/*/Frameworks/App.framework/App > all_strings.txt
cat all_strings.txt
```
