import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_locales_asia.dart';

void main() {
  group('msxXCardOpenCardAsianLocales 亚洲四语种词条测试', () {
    test('包含 ja、ko、id、ms 四语种完整词条且键值集合一致', () {
      const langs = <String>['ja', 'ko', 'id', 'ms'];
      expect(msxXCardOpenCardAsianLocales.keys.toSet(), langs.toSet());

      final jaKeys = msxXCardOpenCardAsianLocales['ja']!.keys.toSet();
      expect(jaKeys.length, greaterThanOrEqualTo(115));

      for (final lang in langs) {
        final dict = msxXCardOpenCardAsianLocales[lang]!;
        expect(dict.keys.toSet(), jaKeys, reason: 'lang=$lang 词条键集合需与 ja 一致');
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
        msxXCardOpenCardAsianLocales['ja']!['error_mobile_format'],
        '有効な携帯電話番号を入力してください',
      );
      expect(
        msxXCardOpenCardAsianLocales['ko']!['error_mobile_format'],
        '유효한 휴대폰 번호를 입력해 주세요',
      );
      expect(
        msxXCardOpenCardAsianLocales['id']!['error_mobile_format'],
        'Silakan masukkan nomor ponsel yang valid',
      );
      expect(
        msxXCardOpenCardAsianLocales['ms']!['error_mobile_format'],
        'Sila masukkan nombor mudah alih yang sah',
      );
    });
  });
}
