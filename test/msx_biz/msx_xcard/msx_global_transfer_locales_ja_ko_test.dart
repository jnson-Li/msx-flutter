import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_locales_ja_ko.dart';

final RegExp _placeholderRegExp = RegExp(r'\{[a-zA-Z0-9_]+\}');
final RegExp _cjkRegExp = RegExp(r'[\u4e00-\u9fff]');

Set<String> _extractPlaceholders(String text) =>
    _placeholderRegExp.allMatches(text).map((m) => m.group(0)!).toSet();

void main() {
  group('msxGlobalTransferLocalesJaKo 全球速汇多语言词典单元测试', () {
    test('日语 (ja) 与 韩语 (ko) 均完整覆盖 377 个键且占位符一致', () {
      final dict1 = msxGlobalTransferLocalesJaKo['ja'];
      final dict2 = msxGlobalTransferLocalesJaKo['ko'];
      expect(dict1, isNotNull);
      expect(dict2, isNotNull);
      expect(dict1!.length, 377);
      expect(dict2!.length, 377);
      expect(dict2.keys.toSet(), equals(dict1.keys.toSet()));

      // 逐键核对双语种非空、占位符对齐及字符集约束
      for (final key in dict1.keys) {
        final v1 = dict1[key]!;
        final v2 = dict2[key]!;
        expect(v1.trim().isNotEmpty, isTrue, reason: '[ja] $key 为空');
        expect(v2.trim().isNotEmpty, isTrue, reason: '[ko] $key 为空');
        expect(
          _extractPlaceholders(v2),
          equals(_extractPlaceholders(v1)),
          reason: '$key 在 ja/ko 间占位符不一致: $v1 vs $v2',
        );
        expect(_cjkRegExp.hasMatch(v2), isFalse, reason: '[ko] 词条 $key 不应残留汉字');
      }
    });
  });
}
