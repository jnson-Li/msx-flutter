#!/usr/bin/env python3
"""
扫描 lib 文件夹下所有 Dart 文件，提取类名和类中使用的字符串
输出格式：类名：类中应用的字符串
"""

import os
import re
import json
from pathlib import Path
from typing import Dict, List, Set, Tuple
from collections import defaultdict


class DartStringExtractor:
    """Dart 代码字符串提取器"""
    
    def __init__(self, lib_path: str):
        self.lib_path = Path(lib_path)
        self.class_strings: Dict[str, Set[str]] = defaultdict(set)
        
    def find_dart_files(self) -> List[Path]:
        """查找所有 .dart 文件"""
        dart_files = []
        for root, dirs, files in os.walk(self.lib_path):
            # 跳过生成的文件和测试文件
            if 'generated' in root or 'test' in root:
                continue
            for file in files:
                if file.endswith('.dart'):
                    dart_files.append(Path(root) / file)
        return dart_files
    
    def extract_strings_from_code(self, code: str) -> List[str]:
        """从代码中提取所有字符串字面量（使用状态机方法）"""
        strings = []
        i = 0
        n = len(code)
        
        while i < n:
            # 跳过空白字符和常见关键字
            if code[i].isspace():
                i += 1
                continue
            
            # 检查是否是字符串开始
            # 检查三引号字符串（优先级最高）
            if i < n - 2:
                if code[i:i+3] == "'''":
                    # 三单引号字符串
                    i += 3
                    start = i
                    while i < n - 2:
                        if code[i:i+3] == "'''":
                            content = code[start:i]
                            if content.strip():
                                strings.append(content)
                            i += 3
                            break
                        i += 1
                    continue
                elif code[i:i+3] == '"""':
                    # 三双引号字符串
                    i += 3
                    start = i
                    while i < n - 2:
                        if code[i:i+3] == '"""':
                            content = code[start:i]
                            if content.strip():
                                strings.append(content)
                            i += 3
                            break
                        i += 1
                    continue
            
            # 检查是否是原始字符串 r' 或 r"
            if i < n - 1 and code[i] == 'r' and (code[i+1] == "'" or code[i+1] == '"'):
                quote_char = code[i+1]
                i += 2  # 跳过 r 和引号
                start = i
                content = []
                
                while i < n:
                    if code[i] == quote_char:
                        # 检查是否是双引号（Dart 中 '' 或 "" 表示引号字符）
                        if i < n - 1 and code[i+1] == quote_char:
                            content.append(quote_char)
                            i += 2
                            continue
                        else:
                            # 字符串结束
                            string_content = ''.join(content)
                            if string_content.strip():
                                strings.append(string_content)
                            i += 1
                            break
                    else:
                        content.append(code[i])
                        i += 1
                continue
            
            # 检查普通字符串 ' 或 "
            if code[i] == "'" or code[i] == '"':
                quote_char = code[i]
                i += 1  # 跳过引号
                content = []
                escaped = False
                
                while i < n:
                    if escaped:
                        # 转义字符，直接添加
                        content.append(code[i])
                        escaped = False
                        i += 1
                        continue
                    
                    if code[i] == '\\':
                        # 转义字符开始
                        escaped = True
                        content.append(code[i])
                        i += 1
                        continue
                    
                    if code[i] == quote_char:
                        # 检查是否是双引号
                        if i < n - 1 and code[i+1] == quote_char:
                            content.append(quote_char)
                            i += 2
                            continue
                        else:
                            # 字符串结束
                            string_content = ''.join(content)
                            if string_content.strip():
                                strings.append(string_content)
                            i += 1
                            break
                    
                    content.append(code[i])
                    i += 1
                continue
            
            i += 1
        
        return strings
    
    def extract_classes_and_strings(self, file_path: Path) -> Dict[str, Set[str]]:
        """从文件中提取类名和类中的字符串"""
        try:
            with open(file_path, 'r', encoding='utf-8') as f:
                content = f.read()
        except Exception as e:
            print(f"读取文件失败 {file_path}: {e}")
            return {}
        
        class_strings_map = {}
        
        # 匹配类定义：class ClassName 或 class ClassName extends/implements
        class_pattern = r'class\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?:extends|implements|with|{)?'
        
        # 找到所有类定义及其位置
        class_matches = list(re.finditer(class_pattern, content))
        
        if not class_matches:
            return {}
        
        # 为每个类找到其代码块范围
        for i, class_match in enumerate(class_matches):
            class_name = class_match.group(1)
            class_start = class_match.start()
            
            # 找到类的结束位置（下一个类定义或文件结束）
            if i + 1 < len(class_matches):
                class_end = class_matches[i + 1].start()
            else:
                class_end = len(content)
            
            # 提取类的代码块
            class_code = content[class_start:class_end]
            
            # 找到类的实际代码块（大括号内的内容）
            # 查找类定义后的第一个左大括号
            brace_start = class_code.find('{')
            if brace_start == -1:
                continue
            
            # 找到匹配的右大括号
            brace_count = 0
            brace_end = -1
            for j in range(brace_start, len(class_code)):
                if class_code[j] == '{':
                    brace_count += 1
                elif class_code[j] == '}':
                    brace_count -= 1
                    if brace_count == 0:
                        brace_end = j
                        break
            
            if brace_end == -1:
                # 如果没有找到匹配的右大括号，使用到下一个类或文件结束
                class_body = class_code[brace_start:]
            else:
                class_body = class_code[brace_start:brace_end + 1]
            
            # 从类体中提取字符串
            strings = self.extract_strings_from_code(class_body)
            
            if strings:
                # 使用完整类名（包含文件路径信息以避免重名）
                full_class_name = f"{file_path.stem}.{class_name}"
                class_strings_map[full_class_name] = set(strings)
        
        return class_strings_map
    
    def scan_all_files(self):
        """扫描所有文件"""
        dart_files = self.find_dart_files()
        print(f"找到 {len(dart_files)} 个 Dart 文件")
        
        for file_path in dart_files:
            try:
                class_strings_map = self.extract_classes_and_strings(file_path)
                for class_name, strings in class_strings_map.items():
                    self.class_strings[class_name].update(strings)
            except Exception as e:
                print(f"处理文件失败 {file_path}: {e}")
    
    def output_results(self, output_file: str = None):
        """输出结果"""
        # 转换为可序列化的格式
        output_data = {}
        for class_name, strings in sorted(self.class_strings.items()):
            output_data[class_name] = sorted(list(strings))
        
        if output_file:
            # 保存为 JSON
            json_file = output_file
            with open(json_file, 'w', encoding='utf-8') as f:
                json.dump(output_data, f, ensure_ascii=False, indent=2)
            print(f"\nJSON 结果已保存到: {json_file}")
            
            # 保存为文本格式（类名：字符串列表）
            txt_file = output_file.replace('.json', '.txt')
            with open(txt_file, 'w', encoding='utf-8') as f:
                for class_name, strings in sorted(output_data.items()):
                    f.write(f"{class_name}：\n")
                    for s in strings:
                        # 转义特殊字符以便显示
                        escaped_str = s.replace('\n', '\\n').replace('\r', '\\r').replace('\t', '\\t')
                        f.write(f"  {escaped_str}\n")
                    f.write("\n")
            print(f"文本结果已保存到: {txt_file}")
        
        # 同时输出到控制台（只显示前10个类）
        print("\n" + "="*80)
        print("扫描结果预览（前10个类）：")
        print("="*80)
        
        for i, (class_name, strings) in enumerate(sorted(output_data.items())):
            if i >= 10:
                break
            print(f"\n类名: {class_name}")
            print(f"字符串数量: {len(strings)}")
            print("字符串列表（前10个）:")
            for s in strings[:10]:
                # 截断过长的字符串
                display_str = s[:100] + "..." if len(s) > 100 else s
                print(f"  - {display_str}")
            if len(strings) > 10:
                print(f"  ... 还有 {len(strings) - 10} 个字符串")
        
        print(f"\n总计: {len(output_data)} 个类")


def main():
    """主函数"""
    # 获取项目根目录
    script_dir = Path(__file__).parent
    project_root = script_dir.parent
    lib_path = project_root / 'lib'
    
    if not lib_path.exists():
        print(f"错误: lib 文件夹不存在: {lib_path}")
        return
    
    print(f"开始扫描 lib 文件夹: {lib_path}")
    
    extractor = DartStringExtractor(str(lib_path))
    extractor.scan_all_files()
    
    # 输出结果
    output_file = script_dir / 'flutter_strings_output.json'
    extractor.output_results(str(output_file))


if __name__ == '__main__':
    main()
