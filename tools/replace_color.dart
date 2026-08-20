import 'dart:io';

void main(List<String> args) async {
  final oldColor = args[0];
  final newColor = args[1];
  final directory = Directory.current; // 当前目录
  const allowedExtensions = ['.dart'];
  // 递归获取所有目标文件
  final targetFiles = directory
      .listSync(recursive: true)
      .where(
        (f) =>
            f is File &&
            allowedExtensions.any((ext) => f.path.toLowerCase().endsWith(ext)),
      )
      .cast<File>()
      .toList();
  if (targetFiles.isEmpty) {
    print('未找到任何.dart或.svg 文件');
    return;
  }
  int modifiedCount = 0;

  // 定义替换规则
  final replacements = {
    '0XFF$oldColor': '0xFF$newColor',
    '#$oldColor': "#$newColor",
    '$oldColor': '$newColor',
  };

  for (final file in targetFiles) {
    var content = await file.readAsString();
    bool changed = false;

    replacements.forEach((oldValue, newValue) {
      if (content.contains(oldValue)) {
        content = content.replaceAll(oldValue, newValue);
        changed = true;
      }
    });
    if (changed) {
      await file.writeAsString(content);
      print("已修改：${file.path}");
      modifiedCount++;
    }
  }
  print("全部完成：共修改${modifiedCount}个文件");
}
