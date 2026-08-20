# 这是一个非常实用的优化需求。既然脚本将放在 `Podfile` 同级目录（即工程根目录），我们可以利用 Python 的 `os` 模块**自动寻找** `.xcodeproj` 文件，而不需要你手动去改名字。

# 这样你把脚本复制到任何一个新的马甲包工程里，直接运行即可，无需修改配置。

# 以下是优化后的完整脚本：

# ### 优化亮点
# 1.  **自动锁定根目录**：使用 `os.path.abspath(__file__)` 定位脚本所在位置，不再依赖运行命令的相对路径。
# 2.  **自动搜寻工程文件**：自动遍历当前目录，找到 `.xcodeproj` 并定位到内部的 `project.pbxproj`。
# 3.  **安全检查**：如果没有找到工程文件，脚本会直接报错停止，防止误操作。

# ### 完整脚本 (直接复制保存为 `obfuscate.py`)

# ```python
import os
import re
import random
import string
import sys

# ================= 核心配置区域 (自动识别版) =================

# 1. 确定项目根目录 (脚本所在目录)
# 这样无论你在哪里执行 python 命令，都会以脚本文件所在的目录为准
PROJECT_ROOT = os.path.dirname(os.path.abspath(__file__))

def find_project_file(root_dir):
    """自动查找 .xcodeproj 文件"""
    candidates = [f for f in os.listdir(root_dir) if f.endswith('.xcodeproj')]
    
    if not candidates:
        print(f"❌ 错误: 在 {root_dir} 下未找到 .xcodeproj 文件！")
        print("请确保脚本放在和 Podfile 或 .xcodeproj 同级目录下。")
        sys.exit(1)
    
    #如果有多个，默认取第一个，通常工程里只有一个
    target_project = candidates[0]
    print(f"✅ 自动锁定工程文件: {target_project}")
    return os.path.join(root_dir, target_project, 'project.pbxproj')

# 2. 获取 project.pbxproj 绝对路径
XCODE_PROJECT_FILE = find_project_file(PROJECT_ROOT)

# 3. 需要忽略的目录或文件 (黑名单 - 已针对 Podfile 同级目录优化)
IGNORE_PATHS = [
    'DXRisk',
    'Lib',
    '.git',
    '.ds_store',
    'Pods',             # 必选：忽略 CocoaPods
    'Frameworks',
    'Products',
    'DerivedData',
    'fastlane',
    'Gemfile',
    'Podfile',
    'Podfile.lock',
    'Assets.xcassets',  # 建议：不改资源文件夹名，防止资源引用丢失
    'Info.plist',       # 必选：系统配置文件不改
    'main.m',
    'AppDelegate.swift',      # 建议：入口类不改，降低风险
    'SceneDelegate.swift',
    'obfuscate.py'
]

# 4. 需要忽略的文件后缀
IGNORE_EXTENSIONS = ['.png', '.jpg', '.jpeg', '.appiconset', '.json', '.lock', '.zip','.lproj','.plist']

# 5. 目标文件类型 (需要进行内容替换的文件)
# TARGET_EXTENSIONS = ['.h', '.m', '.mm', '.swift', '.xib', '.storyboard', '.pbxproj']
TARGET_EXTENSIONS = [ '.swift','.pbxproj']


# 6. 新的类名前缀 (建议每次运行前修改一下，保证唯一性)
NEW_CLASS_PREFIX = "CV" 

# 7. 是否混淆文件夹名称
RENAME_FOLDERS = True
NEW_FOLDER_PREFIX = "CV"

# ===========================================================

def generate_random_string(length=8):
    """生成随机字符串后缀"""
    return ''.join(random.choices(string.ascii_letters + string.digits, k=length))

def is_ignored(path):
    """检查路径是否在忽略列表中"""
    # 统一转换路径分隔符，防止 Windows/Mac 差异
    normalized_path = os.path.normpath(path)
    path_parts = normalized_path.split(os.sep)
    
    for ignore in IGNORE_PATHS:
        # 如果路径中的任何一部分包含在忽略列表中
        if ignore in path_parts:
            return True
        # 或者文件名包含忽略词
        if ignore in os.path.basename(path):
            return True
    return False

def get_files(root_dir):
    """递归获取所有需要处理的文件"""
    file_list = []
    for root, dirs, files in os.walk(root_dir):
        # 移除忽略的目录，防止递归进入
        dirs[:] = [d for d in dirs if not is_ignored(os.path.join(root, d)) and not d.startswith('.')]
        
        for file in files:
            file_path = os.path.join(root, file)
            if not is_ignored(file_path):
                _, ext = os.path.splitext(file)
                if ext in TARGET_EXTENSIONS:
                    file_list.append(file_path)
    return file_list

def scan_classes(files):
    """扫描所有文件，提取自定义的类名"""
    class_map = {}
    
    # 简单的正则匹配自定义类
    regex_objc = re.compile(r'@interface\s+([A-Z][a-zA-Z0-9_]+)\s*[:(]')
    regex_swift = re.compile(r'class\s+([A-Z][a-zA-Z0-9_]+)\s*[:{]')

    for file_path in files:
        if file_path.endswith('.pbxproj'): continue 

        try:
            with open(file_path, 'r', encoding='utf-8', errors='ignore') as f:
                content = f.read()
                
                matches_objc = regex_objc.findall(content)
                for cls in matches_objc:
                    if not is_ignored(cls) and "NS" not in cls and "UI" not in cls:
                        class_map[cls] = True
                
                matches_swift = regex_swift.findall(content)
                for cls in matches_swift:
                    if not is_ignored(cls) and "NS" not in cls and "UI" not in cls:
                        class_map[cls] = True
        except Exception as e:
            pass

    final_map = {}
    for cls in class_map.keys():
        new_name = f"{NEW_CLASS_PREFIX}{cls}_{generate_random_string(4)}"
        final_map[cls] = new_name
        
    return final_map

def replace_content_in_files(files, mapping):
    """在所有文件中替换类名文本"""
    print(f"🔄 正在处理 {len(files)} 个文件内容...")
    
    # 按长度倒序排序，防止 User 和 UserInfo 这种包含关系的误替换
    sorted_keys = sorted(mapping.keys(), key=len, reverse=True)

    for file_path in files:
        try:
            with open(file_path, 'r', encoding='utf-8', errors='ignore') as f:
                content = f.read()
            
            new_content = content
            for old_name in sorted_keys:
                new_name = mapping[old_name]
                
                # pbxproj 处理不需要边界，因为里面格式紧凑
                if file_path.endswith('.pbxproj'):
                    new_content = new_content.replace(old_name, new_name)
                else:
                    # 源码中使用单词边界，防止误伤
                    new_content = re.sub(r'\b' + re.escape(old_name) + r'\b', new_name, new_content)
            
            if new_content != content:
                with open(file_path, 'w', encoding='utf-8') as f:
                    f.write(new_content)
                
        except Exception as e:
            print(f"⚠️ 无法读取: {file_path}")

def rename_physical_files(root_dir, mapping):
    """重命名物理文件"""
    print("🔄 正在重命名物理文件...")
    for root, dirs, files in os.walk(root_dir):
        for file in files:
            name_no_ext, ext = os.path.splitext(file)
            if name_no_ext in mapping:
                old_path = os.path.join(root, file)
                new_name = mapping[name_no_ext] + ext
                new_path = os.path.join(root, new_name)
                try:
                    os.rename(old_path, new_path)
                    print(f"  [文件] {file} -> {new_name}")
                except OSError as e:
                    print(f"  ❌ 失败: {file}")

def process_folders(root_dir, pbxproj_path):
    """处理文件夹重命名并修复 pbxproj"""
    if not RENAME_FOLDERS:
        return

    print("🔄 正在重命名文件夹...")
    
    # 必须 topdown=False，先处理底层文件夹
    dirs_to_rename = []
    for root, dirs, files in os.walk(root_dir, topdown=False):
        for d in dirs:
            full_path = os.path.join(root, d)
            if not is_ignored(full_path) and not d.startswith('.'):
                 dirs_to_rename.append((root, d))
    
    with open(pbxproj_path, 'r', encoding='utf-8', errors='ignore') as f:
        pbx_content = f.read()

    for parent_dir, dir_name in dirs_to_rename:
        new_dir_name = f"{NEW_FOLDER_PREFIX}{dir_name}_{generate_random_string(3)}"
        
        old_path = os.path.join(parent_dir, dir_name)
        new_path = os.path.join(parent_dir, new_dir_name)
        
        try:
            os.rename(old_path, new_path)
            print(f"  [目录] {dir_name} -> {new_dir_name}")
            
            # 修复 pbxproj
            # 替换 path = OldDir; 为 path = NewDir;
            pbx_content = pbx_content.replace(f'path = {dir_name};', f'path = {new_dir_name};')
            # 替换注释 /* OldDir */
            pbx_content = pbx_content.replace(f'/* {dir_name} */', f'/* {new_dir_name} */')
            
        except Exception as e:
            print(f"  ❌ 目录重命名失败 {dir_name}: {e}")

    with open(pbxproj_path, 'w', encoding='utf-8') as f:
        f.write(pbx_content)

def main():
    print("\n" + "="*40)
    print("   iOS 马甲包自动化混淆脚本 (Pod同级版)")
    print("="*40 + "\n")
    
    # 1. 自动发现文件
    all_files = get_files(PROJECT_ROOT)
    
    # 2. 扫描类
    class_mapping = scan_classes(all_files)
    print(f"🔎 扫描到 {len(class_mapping)} 个自定义类，准备混淆。")
    
    # 3. 准备处理 pbxproj
    if os.path.exists(XCODE_PROJECT_FILE):
        all_files.append(XCODE_PROJECT_FILE)
    
    # 4. 执行替换
    if input("⚠️  警告: 请确认已备份工程！是否继续? (y/n): ").lower() != 'y':
        print("已取消操作。")
        return

    replace_content_in_files(all_files, class_mapping)
    rename_physical_files(PROJECT_ROOT, class_mapping)
    
    if os.path.exists(XCODE_PROJECT_FILE):
        process_folders(PROJECT_ROOT, XCODE_PROJECT_FILE)
    
    print("\n✅ 混淆完成！")
    print("👉 请执行: pod install (如果使用了CocoaPods)")
    print("👉 请打开 Xcode Clean Build Folder 后重新编译")

if __name__ == '__main__':
    main()
# ```

# ### 使用方法

# 1.  把上面的代码保存为 `obfuscate.py`。
# 2.  把它扔到和你的 `Podfile`、`YourApp.xcodeproj` 也就是工程根目录下。
# 3.  在终端 cd 到该目录，运行：
#     ```bash
#     python3 obfuscate.py
#     ```
# 4.  脚本会自动告诉你它找到了哪个 `.xcodeproj` 文件，并询问你是否确认继续。

# ### 注意事项
# *   脚本中添加了 `Podfile`、`Podfile.lock`、`Gemfile` 到忽略列表，确保不会把 Pods 环境搞乱。
# *   **安全提示**：在执行前，脚本会要求你输入 `y` 确认。虽然脚本很稳健，但文件操作总有风险，**务必先 Git Commit 或备份**。