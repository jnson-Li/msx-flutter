import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_locales_global.dart';

void main() {
  group('msxXCardOpenCardGlobalLocales 四语种词条测试', () {
    test('包含 th、vi、es、tr 四语种完整词条且键值集合一致', () {
      const langs = <String>['th', 'vi', 'es', 'tr'];
      expect(msxXCardOpenCardGlobalLocales.keys.toSet(), langs.toSet());

      final thKeys = msxXCardOpenCardGlobalLocales['th']!.keys.toSet();
      expect(thKeys.length, greaterThanOrEqualTo(115));

      for (final lang in langs) {
        final dict = msxXCardOpenCardGlobalLocales[lang]!;
        expect(dict.keys.toSet(), thKeys, reason: 'lang=$lang 词条键集合需与 th 一致');
        for (final entry in dict.entries) {
          expect(
            entry.value.trim(),
            isNotEmpty,
            reason: 'lang=$lang key=${entry.key} 不得为空',
          );
        }
        expect(dict['hk_hkid'], 'HKID');
      }

      expect(
        msxXCardOpenCardGlobalLocales['th']!['error_mobile_format'],
        'โปรดกรอกหมายเลขโทรศัพท์ที่ถูกต้อง',
      );
      expect(
        msxXCardOpenCardGlobalLocales['vi']!['error_mobile_format'],
        'Vui lòng nhập số điện thoại hợp lệ',
      );
      expect(
        msxXCardOpenCardGlobalLocales['es']!['error_mobile_format'],
        'Introduzca un número de móvil válido',
      );
      expect(
        msxXCardOpenCardGlobalLocales['tr']!['error_mobile_format'],
        'Lütfen geçerli bir cep telefonu numarası girin',
      );
    });
  });
}
