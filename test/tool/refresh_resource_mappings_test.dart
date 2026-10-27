import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

const _files = [
  'image_path_mapping.json',
  'image_path_mapping.constant_mapping.json',
  'image_path_mapping.constant_to_path.json',
  'image_path_mapping.md5.json',
];
const _report = 'image_path_mapping.unresolved.json';

void main() {
  final script = File('scripts/refresh_resource_mappings.py').absolute.path;
  late Directory root;
  late String movedHash;
  late String duplicateHash;

  Map<String, dynamic> read(String name) =>
      jsonDecode(File('${root.path}/scripts/$name').readAsStringSync())
          as Map<String, dynamic>;

  Future<ProcessResult> run({bool check = false}) => Process.run('python3', [
        script,
        '--root',
        root.path,
        if (check) '--check',
      ]);

  Future<void> refresh() async {
    final result = await run();
    expect(result.exitCode, 0, reason: result.stderr.toString());
  }

  setUp(() async {
    root = await Directory.systemTemp.createTemp('resource-mapping-test-');
    await Directory('${root.path}/scripts').create();
    await Directory('${root.path}/lib/generated').create(recursive: true);
    await Directory('${root.path}/assets/msxImage').create(recursive: true);
    final contents = {
      'msx_logo.svg': 'logo-content',
      'msx_icon.svg': 'icon-content',
      'msx_moved.svg': 'moved-content',
      'msx_duplicate_a.svg': 'duplicate-content',
      'msx_duplicate_b.svg': 'duplicate-content',
    };
    for (final entry in contents.entries) {
      await File('${root.path}/assets/msxImage/${entry.key}')
          .writeAsString(entry.value);
    }
    await File('${root.path}/lib/generated/jc_assets.dart').writeAsString('''
class MsximageAsset {
  static const String logo = 'assets/msxImage/msx_logo.svg';
  static const String icon = 'assets/msxImage/msx_icon.svg';
  static const String moved = 'assets/msxImage/msx_moved.svg';
  static const String duplicateA = 'assets/msxImage/msx_duplicate_a.svg';
  static const String duplicateB = 'assets/msxImage/msx_duplicate_b.svg';
}
''');
    movedHash = md5.convert(utf8.encode('moved-content')).toString();
    duplicateHash = md5.convert(utf8.encode('duplicate-content')).toString();
    final targets = {
      'logo': 'assets/mxcmImage/mxcm_logo.svg',
      'icon': 'assets/mxcmImage/mxcm_icon.webp',
      'missing': 'assets/mxcmImage/mxcm_missing.svg',
      'moved': 'assets/mxcmImage/mxcm_previous_name.svg',
      'ambiguous': 'assets/mxcmImage/mxcm_ambiguous.svg',
    };
    final maps = {
      _files[0]: {
        for (final entry in targets.entries)
          'assets/old/${entry.key}.svg': entry.value,
      },
      _files[1]: {
        for (final key in targets.keys)
          'OldAssets.$key':
              'MxcmimageAsset.${key == 'moved' ? 'previousName' : key}',
      },
      _files[2]: {
        for (final entry in targets.entries)
          'OldAssets.${entry.key}': entry.value,
      },
      _files[3]: {
        movedHash: targets['moved']!,
        duplicateHash: targets['ambiguous']!,
      },
    };
    for (final entry in maps.entries) {
      await File('${root.path}/scripts/${entry.key}')
          .writeAsString(jsonEncode(entry.value));
    }
  });

  tearDown(() => root.delete(recursive: true));

  // 测试在隔离资源树中执行实际生成命令，覆盖有效匹配、扩展名变化和不确定资源。
  test('updates confirmed targets and preserves historical lookup keys',
      () async {
    await refresh();
    expect(
        read(_files[0])['assets/old/logo.svg'], 'assets/msxImage/msx_logo.svg');
    expect(read(_files[1])['OldAssets.logo'], 'MsximageAsset.logo');
    expect(read(_files[2])['OldAssets.logo'], 'assets/msxImage/msx_logo.svg');
  });

  test('uses the generated constant to correct an outdated extension',
      () async {
    await refresh();
    expect(
        read(_files[0])['assets/old/icon.svg'], 'assets/msxImage/msx_icon.svg');
    expect(read(_files[1])['OldAssets.icon'], 'MsximageAsset.icon');
    expect(read(_files[2])['OldAssets.icon'], 'assets/msxImage/msx_icon.svg');
  });

  test('uses a unique content match and preserves the original MD5 lookup key',
      () async {
    await refresh();
    expect(read(_files[0])['assets/old/moved.svg'],
        'assets/msxImage/msx_moved.svg');
    expect(read(_files[1])['OldAssets.moved'], 'MsximageAsset.moved');
    expect(read(_files[3])[movedHash], 'assets/msxImage/msx_moved.svg');
  });

  test('keeps missing records in the unresolved report for later recovery',
      () async {
    await refresh();
    expect(read(_files[0]).containsKey('assets/old/missing.svg'), isFalse);
    final report = read(_report);
    expect(report['unresolvedMappings'][_files[0]]['assets/old/missing.svg'],
        'assets/msxImage/msx_missing.svg');
    expect(report['unresolvedMappings'][_files[1]]['OldAssets.missing'],
        'MsximageAsset.missing');
    await File('${root.path}/assets/msxImage/msx_missing.svg')
        .writeAsString('restored-resource');
    final constants = File('${root.path}/lib/generated/jc_assets.dart');
    await constants.writeAsString(constants.readAsStringSync().replaceFirst(
        'class MsximageAsset {',
        "class MsximageAsset {\n  static const String missing = 'assets/msxImage/msx_missing.svg';"));
    await refresh();
    expect(read(_files[0])['assets/old/missing.svg'],
        'assets/msxImage/msx_missing.svg');
    expect(read(_files[1])['OldAssets.missing'], 'MsximageAsset.missing');
  });

  test('does not guess when identical content has multiple target paths',
      () async {
    await refresh();
    expect(read(_files[0]).containsKey('assets/old/ambiguous.svg'), isFalse);
    expect(read(_files[3]).containsKey(duplicateHash), isFalse);
    expect(read(_report)['unresolvedMappings'][_files[3]][duplicateHash],
        'assets/msxImage/msx_ambiguous.svg');
  });

  test('check is read-only and refresh is repeatable', () async {
    final before = File('${root.path}/scripts/${_files[0]}').readAsStringSync();
    expect((await run(check: true)).exitCode, 1);
    expect(
        File('${root.path}/scripts/${_files[0]}').readAsStringSync(), before);
    await refresh();
    final snapshot = {
      for (final name in [..._files, _report])
        name: File('${root.path}/scripts/$name').readAsStringSync(),
    };
    await refresh();
    for (final entry in snapshot.entries) {
      expect(File('${root.path}/scripts/${entry.key}').readAsStringSync(),
          entry.value);
    }
    expect((await run(check: true)).exitCode, 0);
  });
}
