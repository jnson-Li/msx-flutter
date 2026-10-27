import 'dart:convert';
import 'dart:io';

// ========== 配置区域（开发者可修改这里） ==========
const targetDirectory = 'lib'; // 扫描目标目录（可配置）
// ==========================================

void main() async {
  // 第一步：解析资源类定义文件
  final jcAssetsFile = File('lib/generated/jc_assets.dart');
  if (!await jcAssetsFile.exists()) {
    print('Error: jc_assets.dart not found at ${jcAssetsFile.path}');
    return;
  }

  final assetData = parseJCAssets(await jcAssetsFile.readAsString());
  if (assetData.classMap.isEmpty) {
    print('No valid asset constants found');
    return;
  }

  // 第二步：配置校验
  final targetDir = Directory(targetDirectory);
  if (!await targetDir.exists()) {
    print('Error: Directory ${targetDir.path} not found');
    return;
  }

  // 第三步：遍历处理文件
  await for (final entity in targetDir.list(recursive: true)) {
    if (entity is File && entity.path.endsWith('.dart') && !entity.path.endsWith('jc_assets.dart')) {
      await processFile(entity, assetData);
    }
  }

  print('资源替换完成');
}

class AssetData {
  final Map<String, Map<String, String>> classMap; // <className, pathToName>

  AssetData(this.classMap);
}

AssetData parseJCAssets(String content) {
  final classRegex = RegExp(r'class\s+(\w+)\s+{');
  final constRegex = RegExp(
    r'''static\s+const\s+String\s+(\w+)\s*=\s*([\'"])(assets/[^\2]*?)\2\s*;''',
  );

  final classMap = <String, Map<String, String>>{};
  String? currentClass;

  final lines = const LineSplitter().convert(content);

  for (final line in lines) {
    // 识别类定义
    if (currentClass == null) {
      final classMatch = classRegex.firstMatch(line);
      if (classMatch != null) {
        currentClass = classMatch.group(1);
        classMap[currentClass!] = {};
      }
    }
    // 在类内识别常量
    else if (line.trim().startsWith('static const String')) {
      final constMatch = constRegex.firstMatch(line);
      if (constMatch != null) {
        final constName = constMatch.group(1)!;
        final path = constMatch.group(3)!;
        classMap[currentClass]![path] = constName;
      }
    }
    // 遇到类结束符
    else if (line.trim() == '}') {
      currentClass = null;
    }
  }

  return AssetData(classMap);
}

Future<void> processFile(File file, AssetData assetData) async {
  final content = await file.readAsString();
  bool hasChanges = false;

  String modifiedContent = content;

  // 多层替换逻辑
  assetData.classMap.forEach((className, pathMap) {
    modifiedContent = modifiedContent.replaceAllMapped(
      RegExp(r'''(['"])(assets/[^\1]*?)\1'''),
      (match) {
        final fullPath = match.group(2)!;
        final constName = pathMap[fullPath];
        return constName != null ? '$className.$constName' : match.group(0)!;
      },
    );
  });

  // 第二步：智能导入检测
  final importRegex = RegExp(
    r'''^import\s+['"]package:msx/generated/jc_assets\.dart['"]\s*;''',
    multiLine: true,
  );

  if (modifiedContent != content) {
    hasChanges = true;
    if (!importRegex.hasMatch(modifiedContent)) {
      final lastImportIndex = modifiedContent.split('\n').lastIndexWhere(
            (line) => line.startsWith('import '),
          );
      final lines = modifiedContent.split('\n');
      lines.insert(
        lastImportIndex != -1 ? lastImportIndex + 1 : 0,
        'import \'package:msx/generated/jc_assets.dart\';',
      );
      modifiedContent = lines.join('\n');
    }
  }

  if (hasChanges) {
    await file.writeAsString(modifiedContent);
    print('文件已更新：${file.path}');
  }
}
